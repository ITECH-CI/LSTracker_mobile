import 'package:sqflite/sqflite.dart';

import 'app_database.dart';

/// Élément d'un référentiel reçu de `meta/full` (nature du bilan ou du
/// prélèvement). [code] est la valeur enregistrée sur l'échantillon et
/// envoyée au serveur ; [label] est celle affichée.
class RefItem {
  final String code;
  final String label;
  final bool active;
  final int order;

  const RefItem(this.code, this.label, {this.active = true, this.order = 0});

  /// « Charge Virale (CV) », ou le code seul s'il n'a pas de libellé propre ;
  /// suivi de « (désactivé) » pour un élément désactivé.
  String get display {
    final base = (label.trim().isEmpty || label.trim() == code)
        ? code
        : '$label ($code)';
    return active ? base : '$base (désactivé)';
  }
}

/// Liste proposée par un champ de saisie, avec la valeur à présélectionner.
class RefOptions {
  final List<RefItem> items;

  /// Code présent dans [items] qui correspond à la valeur de l'échantillon,
  /// ou null.
  final String? value;

  const RefOptions(this.items, this.value);
}

class RefKind {
  static const sampleType = 'sample_type';
  static const sampleNature = 'sample_nature';

  /// Clé du tableau correspondant dans `meta/full`.
  static const payloadKeys = {
    sampleType: 'sampleTypes',
    sampleNature: 'sampleNatures',
  };
}

/// Référentiels des natures, stockés localement pour le hors-ligne. Tant que
/// le serveur ne les envoie pas, les listes historiques du mobile servent de
/// repli.
class ReferentialDao {
  static const fallback = <String, List<String>>{
    RefKind.sampleType: [
      'BI', 'BS', 'CV', 'EID', 'PrEP', 'IVSA', 'TB', 'HPV', 'Autre', //
    ],
    RefKind.sampleNature: [
      'DBS', 'SANG TOTAL', 'PLASMA', 'PSC', 'CRACHAT', 'LCR', 'SELLES', //
      'PV', 'Autre',
    ],
  };

  /// Remplace les référentiels à partir de `meta/full`. Un référentiel
  /// absent ou vide est effacé : le repli s'applique alors.
  static Future<void> replaceFromPayload(
    DatabaseExecutor db,
    Map<String, dynamic> payload,
  ) async {
    for (final e in RefKind.payloadKeys.entries) {
      await db.delete(
        'referential_item',
        where: 'kind = ?',
        whereArgs: [e.key],
      );
      final list = payload[e.value];
      if (list is! List) continue;
      for (final raw in list) {
        if (raw is! Map) continue;
        final code = (raw['code'] ?? '').toString().trim();
        if (code.isEmpty) continue;
        await db.insert('referential_item', {
          'kind': e.key,
          'id': (raw['id'] as num?)?.toInt(),
          'code': code,
          'label': (raw['label'] ?? code).toString(),
          'active': raw['active'] == false ? 0 : 1,
          'sort_order': (raw['order'] as num?)?.toInt(),
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    }
  }

  /// Tous les éléments du référentiel [kind], actifs ou non, triés ; le
  /// repli si le serveur n'en a pas envoyé.
  Future<List<RefItem>> all(String kind) async {
    final db = await AppDatabase.instance.database;
    final rows = await db.query(
      'referential_item',
      where: 'kind = ?',
      whereArgs: [kind],
      orderBy: 'COALESCE(sort_order, 2147483647), label COLLATE NOCASE',
    );
    if (rows.isEmpty) {
      final codes = fallback[kind] ?? const <String>[];
      return [
        for (var i = 0; i < codes.length; i++)
          RefItem(codes[i], codes[i], order: i),
      ];
    }
    return [
      for (final r in rows)
        RefItem(
          (r['code'] ?? '').toString(),
          (r['label'] ?? r['code'] ?? '').toString(),
          active: (r['active'] as num?)?.toInt() != 0,
          order: (r['sort_order'] as num?)?.toInt() ?? 0,
        ),
    ];
  }

  /// Éléments proposés à la saisie : les actifs, plus celui de l'échantillon
  /// [current] s'il est désactivé ou inconnu du référentiel, pour qu'il
  /// reste affiché. La correspondance ignore la casse et les espaces.
  Future<RefOptions> options(String kind, {String? current}) async =>
      optionsFrom(await all(kind), current: current);

  static RefOptions optionsFrom(List<RefItem> all, {String? current}) {
    final cur = current?.trim() ?? '';
    final items = all.where((i) => i.active).toList();
    if (cur.isEmpty) return RefOptions(items, null);

    bool same(RefItem i) => i.code.toUpperCase() == cur.toUpperCase();
    final active = items.where(same);
    if (active.isNotEmpty) return RefOptions(items, active.first.code);

    final inactive = all.where(same);
    final kept = inactive.isNotEmpty ? inactive.first : RefItem(cur, cur);
    return RefOptions([...items, kept], kept.code);
  }
}
