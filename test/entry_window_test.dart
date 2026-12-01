import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:lstracker/data/db/metadata_dao.dart';
import 'package:lstracker/utils/custom_date_utils.dart';
import 'package:lstracker/utils/entry_window.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/test_db.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('EntryWindow.parse', () {
    test('valeur reçue du serveur', () {
      expect(EntryWindow.parse(45), 45);
      expect(EntryWindow.parse('45'), 45);
      expect(EntryWindow.parse(0), 0);
    });

    test('30 si absente ou invalide', () {
      expect(EntryWindow.parse(null), 30);
      expect(EntryWindow.parse('abc'), 30);
      expect(EntryWindow.parse(-3), 30);
    });
  });

  group('bornes du sélecteur', () {
    final now = DateTime(2026, 12, 1, 15, 42);

    test('du début du jour J−N à aujourd’hui', () {
      expect(EntryWindow.firstDate(now: now, days: 30), DateTime(2026, 11, 1));
      expect(EntryWindow.lastDate(now: now), DateTime(2026, 12, 1));
    });

    test('jamais avant le 1er janvier 2024', () {
      expect(
        EntryWindow.firstDate(now: DateTime(2024, 1, 10), days: 30),
        DateTime(2024, 1, 1),
      );
    });

    test('date initiale ramenée dans la fenêtre', () {
      expect(
        EntryWindow.clampInitial(DateTime(2026, 9, 1), now: now, days: 30),
        DateTime(2026, 11, 1),
      );
      expect(
        EntryWindow.clampInitial(DateTime(2027, 1, 1), now: now, days: 30),
        DateTime(2026, 12, 1),
      );
      expect(
        EntryWindow.clampInitial(DateTime(2026, 11, 20, 9), now: now, days: 30),
        DateTime(2026, 11, 20),
      );
      expect(
        EntryWindow.clampInitial(null, now: now, days: 30),
        DateTime(2026, 12, 1),
      );
    });
  });

  group('lecture depuis meta/full', () {
    setUp(setUpTestDb);
    tearDown(tearDownTestDb);

    test('entryWindowDays enregistré puis relu', () async {
      await MetadataDao().replaceAllFromServerPayload({
        'version': 'v-1',
        'entryWindowDays': 45,
      });
      expect(EntryWindow.days, 45);
      final sp = await SharedPreferences.getInstance();
      expect(sp.getInt('meta.entry_window_days'), 45);
    });

    test('30 jours si le serveur ne l’envoie pas', () async {
      await MetadataDao().replaceAllFromServerPayload({'version': 'v-1'});
      expect(EntryWindow.days, 30);
    });
  });

  group('une date ancienne reste valide hors du sélecteur', () {
    String fmt(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

    test('saisie il y a plus de N jours : acceptée', () {
      final old = DateTime.now().subtract(const Duration(days: 120));
      expect(CustomDateUtils.validateCollectionDate(fmt(old)), isNull);
      expect(CustomDateUtils.checkStepDate(old), isNull);
    });

    test('avant le 1er janvier 2024 : refusée', () {
      expect(CustomDateUtils.validateCollectionDate('2023-12-31'), isNotNull);
    });

    test('dans le futur : refusée', () {
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      expect(CustomDateUtils.validateCollectionDate(fmt(tomorrow)), isNotNull);
    });
  });
}
