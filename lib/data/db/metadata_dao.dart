import 'package:lstracker/utils/entry_window.dart';
import 'package:sqflite/sqflite.dart';

import 'app_database.dart';
import 'referential_dao.dart';

class MetadataDao {
  final Future<Database> _dbFuture = AppDatabase.instance.database;

  Future<void> replaceAllFromServerPayload(Map<String, dynamic> payload) async {
    final db = await _dbFuture;

    final labs = (payload['labs'] as List?) ?? const [];
    // Absent sur un serveur antérieur : tous les labos reçus restent alors
    // sélectionnables (comportement historique).
    final allLabs = (payload['allLabs'] as List?) ?? const [];
    final circuits = (payload['circuits'] as List?) ?? const [];
    final sites = (payload['sites'] as List?) ?? const [];
    final rejectionTypes = (payload['rejectionTypes'] as List?) ?? const [];
    final circuitSites = (payload['circuitSites'] as List?) ?? const [];

    await db.transaction((txn) async {
      await txn.execute('PRAGMA foreign_keys = OFF');
      await txn.delete('circuit_site');
      await txn.delete('site');
      await txn.delete('circuit');
      await txn.delete('lab');
      await txn.delete('rejection_type');

      final batch = txn.batch();

      // Circuits
      for (final e in circuits) {
        if (e is Map) {
          batch.insert('circuit', {
            'id': (e['id'] as num?)?.toInt(),
            'name': (e['name'] ?? '').toString(),
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }

      // Labs : référentiel complet (noms/types pour l'affichage), puis ceux
      // que l'utilisateur peut choisir, qui écrasent avec selectable = 1.
      for (final e in allLabs) {
        if (e is Map) {
          batch.insert('lab', {
            'id': (e['id'] as num?)?.toInt(),
            'name': (e['name'] ?? '').toString(),
            'lab_type': (e['labType'] ?? '').toString(),
            'selectable': 0,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }
      for (final e in labs) {
        if (e is Map) {
          batch.insert('lab', {
            'id': (e['id'] as num?)?.toInt(),
            'name': (e['name'] ?? '').toString(),
            'lab_type': (e['labType'] ?? '').toString(),
            'selectable': 1,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }

      // Rejection types
      for (final e in rejectionTypes) {
        if (e is Map) {
          batch.insert('rejection_type', {
            'id': (e['id'] as num?)?.toInt(),
            'name': (e['name'] ?? '').toString(),
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }

      // Sites (référence circuitId)
      final seen = <int>{};
      for (final e in sites) {
        if (e is Map) {
          final id = (e['id'] as num?)?.toInt();
          if (id == null || seen.contains(id)) continue;
          seen.add(id);
          batch.insert('site', {
            'id': id,
            'name': (e['name'] ?? '').toString(),
            'dhis_code': (e['dhisCode'] ?? '').toString(),
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }

      // Mappings circuit_site
      for (final e in circuitSites) {
        if (e is Map) {
          batch.insert('circuit_site', {
            'circuit_id': (e['circuitId'] as num?)?.toInt(),
            'site_id': (e['siteId'] as num?)?.toInt(),
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }

      await batch.commit(noResult: true);
      await txn.execute('PRAGMA foreign_keys = ON');

      // Natures du bilan et du prélèvement (repli local si absentes).
      await ReferentialDao.replaceFromPayload(txn, payload);

      // Chaîne opaque, comparée telle quelle (elle n'est pas numérique).
      final version = '${payload['version'] ?? ''}';
      await txn.update(
        'metadata_version',
        {'version': version, 'updated_at': DateTime.now().toIso8601String()},
        where: 'id = ?',
        whereArgs: const [1],
      );
    });

    // Fenêtre de saisie des dates d'étape (30 jours si absente).
    await EntryWindow.saveFromServer(payload['entryWindowDays']);
  }

  /// Version des métadonnées reçue du serveur : chaîne opaque, vide avant
  /// le premier import.
  Future<String> currentVersion() async {
    final db = await _dbFuture;
    final r = await db.query('metadata_version', where: 'id = 1', limit: 1);
    if (r.isEmpty) return '';
    return '${r.first['version'] ?? ''}';
  }

  Future<List<Map<String, Object?>>> listCircuits() async {
    final db = await _dbFuture;
    return db.query('circuit', orderBy: 'name ASC');
  }

  Future<List<Map<String, Object?>>> listSitesByCircuit(int circuitId) async {
    final db = await _dbFuture;
    return db.query(
      'site',
      where: 'circuit_id = ?',
      whereArgs: [circuitId],
      orderBy: 'name ASC',
    );
  }

  Future<List<Map<String, Object?>>> listLabs() async {
    final db = await _dbFuture;
    return db.query('lab', orderBy: 'name ASC');
  }

  Future<List<Map<String, Object?>>> listRejectionTypes() async {
    final db = await _dbFuture;
    return db.query('rejection_type', orderBy: 'name ASC');
  }
}
