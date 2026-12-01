import 'package:flutter_test/flutter_test.dart';
import 'package:lstracker/data/db/app_database.dart';
import 'package:lstracker/data/db/sample_dao.dart';

import 'helpers/test_db.dart';

const me = 7;
int _n = 0;

Future<void> _insert(Map<String, Object?> fields) async {
  final db = await AppDatabase.instance.database;
  _n++;
  await db.insert('sample', {
    'uuid': 'k$_n',
    'sample_status': 'ON_TRANSIT',
    'dirty': 0,
    ...fields,
  });
}

void main() {
  late SampleDao dao;

  setUp(() async {
    await setUpTestDb();
    dao = SampleDao();
    _n = 0;
  });
  tearDown(tearDownTestDb);

  test('aucun relevé attribuable : pas de référence', () async {
    expect(await dao.lastKnownMileage(me), isNull);
    await _insert({
      'sample_conveyor': 99,
      'end_mileage': 5000,
      'delivered_date': '2026-11-01 12:00',
    });
    expect(await dao.lastKnownMileage(me), isNull);
    expect(await dao.lastKnownMileage(0), isNull);
  });

  test('relevé non daté ignoré', () async {
    await _insert({'sample_conveyor': me, 'end_mileage': 1200});
    expect(await dao.lastKnownMileage(me), isNull);
  });

  test('en général le dernier dépôt au laboratoire', () async {
    await _insert({
      'sample_conveyor': me,
      'start_mileage': 1000,
      'pickup_date': '2026-11-01 08:00',
      'end_mileage': 1050,
      'delivered_date': '2026-11-01T12:00:00.000',
    });
    expect(await dao.lastKnownMileage(me), 1050);
  });

  test(
    'relevés d’un autre convoyeur ou d’un autre collecteur ignorés',
    () async {
      await _insert({
        'sample_conveyor': me,
        'end_mileage': 1050,
        'delivered_date': '2026-11-01 12:00',
      });
      await _insert({
        'sample_conveyor': 99,
        'end_mileage': 9000,
        'delivered_date': '2026-11-03 12:00',
      });
      await _insert({
        'sample_conveyor': me,
        'result_collector': 99,
        'result_start_mileage': 8000,
        'result_collection_date': '2026-11-03 15:00',
      });
      expect(await dao.lastKnownMileage(me), 1050);
    },
  );

  test(
    'récupération des résultats non attribuée, sur ses échantillons',
    () async {
      await _insert({
        'sample_conveyor': me,
        'end_mileage': 1050,
        'delivered_date': '2026-11-01 12:00',
        'result_start_mileage': 1100,
        'result_collection_date': '2026-11-02T09:00:00.000',
      });
      expect(await dao.lastKnownMileage(me), 1100);
    },
  );

  test('dates aux formats mélangés comparées dans l’ordre', () async {
    await _insert({
      'sample_conveyor': me,
      'end_mileage': 1300,
      'delivered_date': '2026-11-02 10:00',
    });
    await _insert({
      'sample_conveyor': me,
      'result_collector': me,
      'result_start_mileage': 1250,
      'result_collection_date': '2026-11-02T09:00:00.000',
    });
    expect(await dao.lastKnownMileage(me), 1300);
  });
}
