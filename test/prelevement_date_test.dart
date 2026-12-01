import 'package:flutter_test/flutter_test.dart';
import 'package:lstracker/utils/custom_date_utils.dart';
import 'package:lstracker/utils/entry_window.dart';

void main() {
  final collecte = DateTime(2026, 11, 20, 10, 0);

  group('date de prélèvement', () {
    test('antérieure au 1er janvier 2024 : refusée', () {
      expect(
        CustomDateUtils.checkPrelevementDate(
          DateTime(2023, 12, 31, 23, 59),
          collecte: collecte,
        ),
        'Date de prélèvement antérieure au 01/01/2024.',
      );
    });

    test('postérieure à la collecte : refusée', () {
      final err = CustomDateUtils.checkPrelevementDate(
        DateTime(2026, 11, 20, 10, 30),
        collecte: collecte,
      );
      expect(err, startsWith('Date de prélèvement postérieure à la collecte'));
    });

    test(
      'plus de 60 jours avant la collecte : acceptée avec avertissement',
      () {
        final old = DateTime(2026, 9, 1, 8, 0);
        expect(
          CustomDateUtils.checkPrelevementDate(old, collecte: collecte),
          isNull,
        );
        expect(
          CustomDateUtils.prelevementWarning(old, collecte: collecte),
          'Prélèvement ancien, vérifiez la date.',
        );
      },
    );

    test(
      'égale à la collecte ou 60 jours avant : ni erreur ni avertissement',
      () {
        for (final d in [
          collecte,
          collecte.subtract(const Duration(days: 60)),
        ]) {
          expect(
            CustomDateUtils.checkPrelevementDate(d, collecte: collecte),
            isNull,
          );
          expect(
            CustomDateUtils.prelevementWarning(d, collecte: collecte),
            isNull,
          );
        }
      },
    );

    test('hors de la fenêtre de saisie mais après 2024 : acceptée', () {
      final d = DateTime(2025, 3, 1);
      expect(
        CustomDateUtils.checkPrelevementDate(d, collecte: collecte),
        isNull,
      );
    });
  });

  group('bornes du sélecteur de prélèvement', () {
    final now = DateTime(2026, 12, 1, 15, 0);

    test('jusqu’au jour de la collecte', () {
      expect(
        EntryWindow.prelevementLastDate(collecte: collecte, now: now),
        DateTime(2026, 11, 20),
      );
    });

    test('jusqu’à aujourd’hui sans collecte ou collecte future', () {
      expect(EntryWindow.prelevementLastDate(now: now), DateTime(2026, 12, 1));
      expect(
        EntryWindow.prelevementLastDate(
          collecte: DateTime(2027, 1, 5),
          now: now,
        ),
        DateTime(2026, 12, 1),
      );
    });
  });
}
