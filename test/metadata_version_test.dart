import 'package:flutter_test/flutter_test.dart';
import 'package:lstracker/data/db/app_database.dart';
import 'package:lstracker/data/db/metadata_dao.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'helpers/test_db.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('version des métadonnées : chaîne opaque', () {
    setUp(setUpTestDb);
    tearDown(tearDownTestDb);

    test('gardée telle quelle', () async {
      final dao = MetadataDao();
      expect(await dao.currentVersion(), '');
      await dao.replaceAllFromServerPayload({'version': 'v-4-12-87-6-87-18'});
      expect(await dao.currentVersion(), 'v-4-12-87-6-87-18');
      await dao.replaceAllFromServerPayload({'version': '0012'});
      expect(await dao.currentVersion(), '0012');
    });

    test('absente : chaîne vide, sans erreur', () async {
      final dao = MetadataDao();
      await dao.replaceAllFromServerPayload({});
      expect(await dao.currentVersion(), '');
    });
  });

  test('montée v6 → v7 : version en texte, référentiels et refus', () async {
    sqfliteFfiInit();
    final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await db.execute('''
      CREATE TABLE metadata_version (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        version INTEGER NOT NULL,
        updated_at TEXT NOT NULL)''');
    await db.insert('metadata_version', {
      'id': 1,
      'version': 12,
      'updated_at': '2026-11-01',
    });
    await db.execute(
      'CREATE TABLE sample (id INTEGER PRIMARY KEY, uuid TEXT, dirty INTEGER)',
    );

    await AppDatabase.instance.upgradeForTesting(db, 6, 7);

    final cols = await db.rawQuery('PRAGMA table_info(metadata_version)');
    expect(cols.firstWhere((c) => c['name'] == 'version')['type'], 'TEXT');
    final row = (await db.query('metadata_version')).single;
    expect(row['version'], '12');
    await db.update('metadata_version', {'version': '0012'});
    expect((await db.query('metadata_version')).single['version'], '0012');
    expect(
      await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE name = 'referential_item'",
      ),
      hasLength(1),
    );
    final sampleCols = {
      for (final c in await db.rawQuery('PRAGMA table_info(sample)')) c['name'],
    };
    expect(
      sampleCols,
      containsAll([
        'sync_refusal_code',
        'sync_refusal_message',
        'sync_refused_at',
      ]),
    );
    await db.close();
  });
}
