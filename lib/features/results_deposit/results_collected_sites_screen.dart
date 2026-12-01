import 'package:flutter/material.dart';
import 'package:lstracker/utils/auth_utils.dart';
import 'package:lstracker/widgets/global_bottom_nav.dart';

import '../../data/db/sample_dao.dart';
import 'results_collected_list_screen.dart';

class ResultsCollectedSitesScreen extends StatefulWidget {
  static const route = '/results-collected/sites';
  const ResultsCollectedSitesScreen({super.key});

  @override
  State<ResultsCollectedSitesScreen> createState() =>
      _ResultsCollectedSitesScreenState();
}

class _ResultsCollectedSitesScreenState
    extends State<ResultsCollectedSitesScreen> {
  final dao = SampleDao();
  bool _loading = true;
  String? _error;

  // [{site_key, site_id, total, name, dhis_code}]
  List<Map<String, Object?>> _rows = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final counts = await dao.countsCollectedBySite();
      final merged = counts.map((r) {
        final name = (r['site_name'] ?? '').toString().trim();
        return {
          'site_key': (r['site_key'] ?? '').toString(),
          'site_id': (r['site_id'] as num?)?.toInt(),
          'total': (r['total'] as num?)?.toInt() ?? 0,
          'name': name.isEmpty ? 'Site non renseigné' : name,
          'dhis_code': (r['site_code'] ?? '').toString().trim(),
        };
      }).toList();

      if (!mounted) return;
      setState(() => _rows = merged);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Erreur: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openSite(String siteKey, int? siteId, String siteLabel) {
    Navigator.of(context).pushNamed(
      ResultsCollectedListScreen.route,
      arguments: {'siteKey': siteKey, 'siteId': siteId, 'siteLabel': siteLabel},
    );
  }

  @override
  Widget build(BuildContext context) {
    // Rôle préchargé via AuthUtils.prime() au boot, lookup synchrone.
    final userRole = AuthUtils.roleOrNull() ?? 'ADMIN';
    return Scaffold(
          appBar: AppBar(title: const Text('Résultats récupérés au laboratoire (par site)')),
          bottomNavigationBar: GlobalBottomNav(
            current: BottomTab.collect,
            userRole: userRole,
          ),
          body: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? Center(child: Text(_error!))
              : _rows.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(
                          Icons.inbox_outlined,
                          size: 64,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 16),
                        Text(
                          'Aucun résultat récupéré en attente de dépôt.\n'
                          'Sélectionnez plus tard lorsque des résultats seront disponibles.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 16, color: Colors.black54),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: _rows.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final r = _rows[i];
                      final sid = r['site_id'] as int?;
                      final key = (r['site_key'] ?? '').toString();
                      final name = (r['name'] ?? '-').toString();
                      final code = (r['dhis_code'] ?? '').toString();
                      final total = (r['total'] as int?) ?? 0;
                      final label = code.isNotEmpty ? '$code : $name' : name;

                      return Card(
                        child: ListTile(
                          leading: const Icon(Icons.place_outlined),
                          title: Text(label),
                          subtitle: Text('Résultats récupérés: $total'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _openSite(key, sid, label),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
