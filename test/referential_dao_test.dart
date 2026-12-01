import 'package:flutter_test/flutter_test.dart';
import 'package:lstracker/data/db/metadata_dao.dart';
import 'package:lstracker/data/db/referential_dao.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/test_db.dart';

Map<String, dynamic> _item(
  int id,
  String code,
  String label, {
  bool active = true,
  int? order,
}) => {
  'id': id,
  'code': code,
  'label': label,
  'active': active,
  'order': order,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ReferentialDao dao;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await setUpTestDb();
    dao = ReferentialDao();
  });
  tearDown(tearDownTestDb);

  Future<void> importMeta(Map<String, dynamic> extra) =>
      MetadataDao().replaceAllFromServerPayload({'version': 'v-1', ...extra});

  group('référentiels reçus de meta/full', () {
    setUp(
      () => importMeta({
        'sampleTypes': [
          _item(3, 'CV', 'Charge Virale', order: 3),
          _item(1, 'BI', 'Bilan Initial', order: 1),
          _item(7, 'TB', 'Tuberculose', active: false, order: 7),
        ],
        'sampleNatures': [
          _item(1, 'DBS', 'DBS', order: 1),
          _item(9, 'AUTRE', 'Autre', order: 9),
        ],
      }),
    );

    test('triés par ordre, désactivés compris', () async {
      final all = await dao.all(RefKind.sampleType);
      expect(all.map((i) => i.code), ['BI', 'CV', 'TB']);
      expect(all.last.active, isFalse);
    });

    test('à la saisie, seuls les actifs sont proposés', () async {
      final o = await dao.options(RefKind.sampleType);
      expect(o.items.map((i) => i.code), ['BI', 'CV']);
      expect(o.value, isNull);
      expect(o.items[1].display, 'Charge Virale (CV)');
    });

    test('valeur désactivée d’un échantillon existant : affichée', () async {
      final o = await dao.options(RefKind.sampleType, current: 'TB');
      expect(o.items.map((i) => i.code), ['BI', 'CV', 'TB']);
      expect(o.value, 'TB');
      expect(o.items.last.display, 'Tuberculose (TB) (désactivé)');
    });

    test('valeur inconnue du référentiel : affichée telle quelle', () async {
      final o = await dao.options(RefKind.sampleType, current: 'XYZ');
      expect(o.items.last.code, 'XYZ');
      expect(o.value, 'XYZ');
    });

    test('correspondance sans tenir compte de la casse', () async {
      final o = await dao.options(RefKind.sampleNature, current: ' Autre ');
      expect(o.value, 'AUTRE');
      expect(o.items.map((i) => i.code), ['DBS', 'AUTRE']);
    });

    test('un nouvel import remplace le précédent', () async {
      await importMeta({
        'sampleTypes': [_item(3, 'CV', 'Charge Virale')],
      });
      expect((await dao.all(RefKind.sampleType)).map((i) => i.code), ['CV']);
      // Natures absentes de ce second envoi : repli sur la liste locale.
      expect(
        (await dao.all(RefKind.sampleNature)).map((i) => i.code),
        ReferentialDao.fallback[RefKind.sampleNature],
      );
    });
  });

  group('repli si le serveur ne les envoie pas', () {
    test('absents : listes historiques du mobile', () async {
      await importMeta({});
      final types = await dao.options(RefKind.sampleType);
      final natures = await dao.options(RefKind.sampleNature);
      expect(types.items.map((i) => i.code), [
        'BI',
        'BS',
        'CV',
        'EID',
        'PrEP',
        'IVSA',
        'TB',
        'HPV',
        'Autre',
      ]);
      expect(natures.items.map((i) => i.code), [
        'DBS', 'SANG TOTAL', 'PLASMA', 'PSC', 'CRACHAT', 'LCR', 'SELLES', //
        'PV', 'Autre',
      ]);
      expect(types.items.first.display, 'BI');
    });

    test('tableau vide : même repli', () async {
      await importMeta({'sampleTypes': []});
      expect((await dao.all(RefKind.sampleType)).length, 9);
    });

    test('avant tout import (hors-ligne) : même repli', () async {
      expect((await dao.all(RefKind.sampleNature)).length, 9);
    });
  });
}
