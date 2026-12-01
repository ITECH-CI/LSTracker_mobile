import 'package:flutter_test/flutter_test.dart';
import 'package:lstracker/data/db/app_database.dart';
import 'package:lstracker/data/db/sample_dao.dart';
import 'package:lstracker/data/models/sample.dart';
import 'package:lstracker/features/samples/sample_types_screen.dart';

import 'helpers/test_db.dart';

int _n = 0;

Future<void> _insert({
  required String status,
  String? type = 'CV',
  int? siteId,
  String? siteName,
  int? labId,
}) async {
  final db = await AppDatabase.instance.database;
  _n++;
  await db.insert('sample', {
    'uuid': 'u$_n',
    'sample_identifier': 'S$_n',
    'sample_status': status,
    'sample_type': type,
    'from_site_id': siteId,
    'from_site_name': siteName,
    'destination_lab_id': labId,
    'created_at': '2026-11-20 10:00',
    'lastupdated_at': '2026-11-20 10:00',
    'dirty': 0,
  });
}

int _total(Map<String, Object?> r) => (r['total'] as num).toInt();

int _sum(List<Map<String, Object?>> rows) =>
    rows.fold(0, (a, r) => a + _total(r));

const _supported = [
  'BI', 'BS', 'CV', 'EID', 'PrEP', 'IVSA', 'TB', 'HPV', 'Autre', //
];

void main() {
  late SampleDao dao;

  setUp(() async {
    await setUpTestDb();
    dao = SampleDao();
    _n = 0;
  });
  tearDown(tearDownTestDb);

  group('Résultats récupérés au laboratoire : carte, sites, listes', () {
    setUp(() async {
      final db = await AppDatabase.instance.database;
      await db.insert('site', {'id': 2, 'name': 'Site B', 'dhis_code': 'DH2'});
      const st = SampleStatus.resultCollected;
      await _insert(status: st, siteId: 1, siteName: 'Site A');
      await _insert(status: st, siteId: 1);
      await _insert(status: st, siteId: 2); // nom pris dans le référentiel
      await _insert(status: st, siteName: 'Site C');
      await _insert(status: st);
      await _insert(status: st, siteName: '   ');
      await _insert(status: SampleStatus.analysisDone, siteId: 1);
    });

    test('la somme des sites égale la carte', () async {
      final card = (await dao.dashboardCounters())['resultCollected'];
      final rows = await dao.countsCollectedBySite();
      expect(card, 6);
      expect(_sum(rows), card);
    });

    test(
      'nom repris du référentiel et ligne « non renseigné » en dernier',
      () async {
        final rows = await dao.countsCollectedBySite();
        final byKey = {for (final r in rows) r['site_key']: r};
        expect(_total(byKey['id:1']!), 2);
        expect(byKey['id:1']!['site_name'], 'Site A');
        expect(byKey['id:2']!['site_name'], 'Site B');
        expect(byKey['id:2']!['site_code'], 'DH2');
        expect(_total(byKey['name:Site C']!), 1);
        expect(rows.last['site_key'], '');
        expect(_total(rows.last), 2);
      },
    );

    test('chaque ligne ouvre une liste de même taille', () async {
      for (final r in await dao.countsCollectedBySite()) {
        final list = await dao.listCollectedBySite(
          siteKey: r['site_key'] as String,
        );
        expect(list.length, _total(r), reason: '${r['site_key']}');
      }
    });
  });

  group('Résultats prêts : carte, labos, types, listes', () {
    setUp(() async {
      const st = SampleStatus.analysisDone;
      await _insert(status: st, labId: 10, type: 'CV');
      await _insert(status: st, labId: 10, type: null);
      await _insert(status: st, labId: 10, type: '');
      await _insert(status: st, labId: 10, type: 'Autre');
      await _insert(status: st, labId: null, type: 'CV');
      await _insert(status: st, labId: null, type: 'HBV');
      await _insert(status: SampleStatus.resultCollected, labId: 10);
    });

    test('la somme des labos égale la carte, labo absent en dernier', () async {
      final card = (await dao.dashboardCounters())['resultReady'];
      final labs = await dao.countsReadyByLab();
      expect(card, 6);
      expect(_sum(labs), card);
      expect(labs.last['lab_id'], isNull);
      expect(_total(labs.last), 2);
    });

    test(
      'types puis listes concordent pour chaque labo, y compris absent',
      () async {
        for (final lab in await dao.countsReadyByLab()) {
          final labId = lab['lab_id'] as int?;
          final types = await dao.countsReadyByTypeForLab(labId);
          expect(_sum(types), _total(lab), reason: 'labo $labId');
          for (final t in types) {
            final list = await dao.listReadyByLabAndType(
              labId: labId,
              type: t['sample_type'] as String,
            );
            expect(
              list.length,
              _total(t),
              reason: 'labo $labId / ${t['sample_type']}',
            );
          }
        }
      },
    );

    test('type vide compté dans « Autre »', () async {
      final types = await dao.countsReadyByTypeForLab(10);
      final autre = types.firstWhere((t) => t['sample_type'] == 'Autre');
      expect(_total(autre), 3);
    });
  });

  group('Cartes par statut : types puis listes', () {
    const delivered = [
      SampleStatus.receivedAtDistrictLab,
      SampleStatus.receivedAtHub,
      SampleStatus.receivedAtReferenceLab,
      SampleStatus.receivedAtTbLab,
    ];
    const accepted = [
      SampleStatus.acceptedAtDistrictLab,
      SampleStatus.acceptedAtHub,
      SampleStatus.acceptedAtReferenceLab,
      SampleStatus.acceptedAtTbLab,
    ];
    final cards = <String, List<String>>{
      'collected': [SampleStatus.onTransit],
      'delivered': delivered,
      'received': accepted,
      'resultDeposited': [SampleStatus.resultOnSite],
      'rejected': [SampleStatus.nonConform],
      'analysisFailed': [SampleStatus.analysisFailed],
    };

    setUp(() async {
      final all = cards.values.expand((e) => e).toList();
      final types = ['CV', null, '', 'HBV', 'TB', 'cv'];
      for (var i = 0; i < all.length; i++) {
        for (var j = 0; j <= i % types.length; j++) {
          await _insert(status: all[i], type: types[(i + j) % types.length]);
        }
      }
    });

    for (final e in cards.entries) {
      test('carte ${e.key}', () async {
        final card = (await dao.dashboardCounters())[e.key]!;
        expect(card, greaterThan(0));
        final counts = {
          for (final r in await dao.countsByType(statuses: e.value))
            r['sample_type'] as String: _total(r),
        };
        final rows = typeRows(_supported, counts);
        expect(_sum(rows), card, reason: 'somme des types');
        for (final r in rows) {
          final list = await dao.listByTypeAndStatus(
            type: r['sample_type'] as String,
            statuses: e.value,
          );
          expect(
            list.length,
            _total(r),
            reason: '${e.key} / ${r['sample_type']}',
          );
        }
      });
    }
  });

  test('typeRows garde les types usuels et ajoute les autres', () {
    final rows = typeRows(['CV', 'Autre'], {'CV': 2, 'HBV': 1});
    expect(rows.map((r) => r['sample_type']), ['CV', 'Autre', 'HBV']);
    expect(rows.map((r) => r['total']), [2, 0, 1]);
  });
}
