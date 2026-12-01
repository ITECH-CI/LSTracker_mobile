import 'package:flutter/material.dart';
import 'package:lstracker/data/db/sample_dao.dart';
import 'package:lstracker/data/models/sample.dart';
import 'package:lstracker/utils/custom_date_utils.dart';
import 'package:lstracker/widgets/sample_list_item.dart';

/// Une information enregistrée, rappelée en lecture seule.
class RecapField {
  final IconData icon;
  final String label;
  final String? value;

  /// Valeur en plusieurs morceaux, dont certains grisés ; [value] en est la
  /// concaténation.
  final List<TextPart>? parts;

  const RecapField(this.icon, this.label, this.value) : parts = null;

  RecapField.parts(this.icon, this.label, List<TextPart> this.parts)
    : value = parts.map((p) => p.text).join();

  /// Kilométrage relevé à l'arrivée sur le site de collecte.
  static RecapField kmArrival(Sample s) => RecapField(
    Icons.speed,
    'Kilométrage d’arrivée sur site',
    s.startMileage == null ? null : '${s.startMileage} km',
  );

  /// « CV · PLASMA le 01/11/2026 à 10:00 » : type de bilan et nature du
  /// prélèvement, toujours affichée (« Nature non renseignée » si absente).
  static RecapField prelevement(Sample s) => RecapField.parts(
    Icons.water_drop_outlined,
    'Prélèvement',
    SampleListItem.prelevementParts(
      type: s.sampleType,
      nature: s.sampleNature,
      date: CustomDateUtils.toHumanReadable(s.collectionDate),
    ),
  );

  static RecapField collecte(Sample s) => RecapField(
    Icons.local_shipping_outlined,
    'Collecte',
    CustomDateUtils.toHumanReadable(s.pickupDate),
  );

  static RecapField acceptation(Sample s) => RecapField(
    Icons.verified_outlined,
    'Acceptation',
    CustomDateUtils.toHumanReadable(s.acceptedDate),
  );
}

/// Rappel, grisé et en lecture seule, des informations déjà enregistrées
/// pour les échantillons sélectionnés, affiché au-dessus des champs à saisir.
/// Au-delà de trois échantillons, la liste est repliée.
class SampleRecapPanel extends StatelessWidget {
  final List<Sample> samples;
  final List<RecapField> Function(Sample) fields;

  const SampleRecapPanel({
    super.key,
    required this.samples,
    required this.fields,
  });

  /// Charge les échantillons [ids] dans l'ordre donné (absents ignorés).
  static Future<List<Sample>> load(Iterable<int> ids) async {
    final dao = SampleDao();
    final out = <Sample>[];
    for (final id in ids) {
      final s = await dao.findById(id);
      if (s != null) out.add(s);
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    if (samples.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final blocks = [for (final s in samples) _block(context, s)];
    final title = samples.length == 1
        ? 'Informations enregistrées'
        : 'Informations enregistrées (${samples.length} échantillons)';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: samples.length > 3
          ? Theme(
              data: Theme.of(
                context,
              ).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                leading: Icon(Icons.lock_outline, color: scheme.outline),
                title: _title(context, title),
                subtitle: _caption(context, 'Lecture seule, toucher pour voir'),
                childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                children: blocks,
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.lock_outline, size: 18, color: scheme.outline),
                      const SizedBox(width: 8),
                      Expanded(child: _title(context, title)),
                    ],
                  ),
                  _caption(context, 'Lecture seule'),
                  ...blocks,
                ],
              ),
            ),
    );
  }

  Widget _title(BuildContext context, String t) => Text(
    t,
    style: TextStyle(
      fontWeight: FontWeight.w600,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    ),
  );

  Widget _caption(BuildContext context, String t) => Text(
    t,
    style: Theme.of(context).textTheme.bodySmall?.copyWith(
      color: Theme.of(context).colorScheme.outline,
    ),
  );

  Widget _block(BuildContext context, Sample s) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final name = s.sampleIdentifier?.isNotEmpty == true
        ? s.sampleIdentifier!
        : (s.patientIdentifier?.isNotEmpty == true
              ? s.patientIdentifier!
              : s.uuid);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (samples.length > 1)
            Text(
              '$name${s.sampleType?.isNotEmpty == true ? ' (${s.sampleType})' : ''}',
              style: TextStyle(fontWeight: FontWeight.w600, color: muted),
            ),
          for (final f in fields(s))
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(f.icon, size: 16, color: muted),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: '${f.label} : '),
                          if (f.parts != null)
                            for (final p in f.parts!)
                              TextSpan(
                                text: p.text,
                                style: p.muted
                                    ? TextStyle(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.outline,
                                        fontStyle: FontStyle.italic,
                                      )
                                    : const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                              )
                          else
                            TextSpan(
                              text: (f.value == null || f.value!.trim().isEmpty)
                                  ? 'Non renseigné'
                                  : f.value,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                      style: TextStyle(fontSize: 13, color: muted),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
