import 'package:flutter/material.dart';
import 'package:lstracker/utils/app_nav.dart';
import 'package:flutter/services.dart';
import 'package:lstracker/features/about/about_info.dart';

/// Écran « À propos » : version, environnement, serveur, session et état de
/// la synchronisation, à copier pour le support. Ouvert depuis le menu du
/// compte et depuis l'écran de connexion.
class AboutScreen extends StatefulWidget {
  /// Source des informations ; [AboutInfo.collect] par défaut.
  final Future<AboutInfo> Function() loader;

  const AboutScreen({super.key, this.loader = AboutInfo.collect});

  static const route = '/about';

  static Future<void> open(BuildContext context) =>
      AppNav.pushPage(context, route, (_) => const AboutScreen());

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  AboutInfo? _info;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final info = await widget.loader();
      if (mounted) setState(() => _info = info);
    } catch (e) {
      if (mounted) setState(() => _error = 'Informations indisponibles : $e');
    }
  }

  Future<void> _copy() async {
    final info = _info;
    if (info == null) return;
    await Clipboard.setData(ClipboardData(text: info.toText()));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Informations copiées.')));
  }

  @override
  Widget build(BuildContext context) {
    final info = _info;
    return Scaffold(
      appBar: AppBar(title: const Text('À propos')),
      body: info == null
          ? Center(
              child: _error != null
                  ? Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(_error!, textAlign: TextAlign.center),
                    )
                  : const CircularProgressIndicator(),
            )
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                Card(
                  child: Column(
                    children: [
                      for (final r in info.rows)
                        ListTile(
                          dense: true,
                          title: Text(
                            r.key,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: SelectableText(r.value),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _copy,
                  icon: const Icon(Icons.copy_all_outlined),
                  label: const Text('Copier les informations'),
                ),
                const SizedBox(height: 8),
                Text(
                  'À envoyer au support. Ni jeton, ni mot de passe, ni donnée '
                  'patient.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
    );
  }
}
