import 'package:flutter/material.dart';
import 'package:lstracker/widgets/sample_list_item.dart';
import 'package:lstracker/utils/app_nav.dart';
import 'package:lstracker/data/db/sample_dao.dart';
import 'package:lstracker/data/models/sample.dart';
import 'package:lstracker/data/services/auto_sync_manager.dart';
import 'package:lstracker/features/samples/sample_detail_screen.dart';
import 'package:lstracker/widgets/sync_refusal_banner.dart';

/// Échantillons refusés par le serveur au dernier envoi, avec le message
/// du serveur. On les corrige depuis leur fiche, puis on les renvoie.
class RefusedSamplesScreen extends StatefulWidget {
  const RefusedSamplesScreen({super.key});

  @override
  State<RefusedSamplesScreen> createState() => _RefusedSamplesScreenState();
}

class _RefusedSamplesScreenState extends State<RefusedSamplesScreen> {
  final _dao = SampleDao();
  List<Sample> _items = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items = await _dao.listRefused();
    if (!mounted) return;
    setState(() {
      _items = items;
      _loading = false;
    });
  }

  Future<void> _resend(Sample s) async {
    await _dao.resendRefused(s.uuid);
    AutoSyncManager.instance.pushNow();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Échantillon renvoyé au serveur.')),
    );
    await _load();
  }

  Future<void> _open(Sample s) async {
    if (s.id == null) return;
    await AppNav.push(context, SampleDetailScreen.route, arguments: {'id': s.id});
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Échantillons refusés')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Aucun échantillon refusé.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: _items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final s = _items[i];
                  final name = s.sampleIdentifier?.isNotEmpty == true
                      ? s.sampleIdentifier!
                      : (s.patientIdentifier?.isNotEmpty == true
                            ? s.patientIdentifier!
                            : s.uuid);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: '${SampleStatus.label(s.sampleStatus)} · ',
                              ),
                              for (final p in SampleListItem.prelevementParts(
                                type: s.sampleType,
                                nature: s.sampleNature,
                              ))
                                TextSpan(
                                  text: p.text,
                                  style: p.muted
                                      ? const TextStyle(
                                          fontStyle: FontStyle.italic,
                                        )
                                      : null,
                                ),
                            ],
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _open(s),
                      ),
                      SyncRefusalBanner(
                        code: s.syncRefusalCode,
                        message: s.syncRefusalMessage,
                        onResend: () => _resend(s),
                      ),
                    ],
                  );
                },
              ),
            ),
    );
  }
}
