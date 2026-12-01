import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:intl/intl.dart';
import 'package:lstracker/app_config/app_config.dart';
import 'package:lstracker/data/db/metadata_dao.dart';
import 'package:lstracker/data/db/sample_dao.dart';
import 'package:lstracker/data/services/sync_service.dart';
import 'package:lstracker/data/stores/auth_store.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Informations de l'écran « À propos », à transmettre au support.
///
/// Aucune donnée sensible : ni jeton, ni mot de passe, ni donnée patient.
/// Le jeton n'est lu que pour savoir si une session est ouverte.
class AboutInfo {
  final String version;
  final String build;
  final String environment;
  final String server;
  final bool loggedIn;
  final String? username;
  final int? userId;
  final String? role;
  final DateTime? lastSync;
  final int pending;
  final int refused;
  final String metadataVersion;
  final String system;
  final String device;

  const AboutInfo({
    required this.version,
    required this.build,
    required this.environment,
    required this.server,
    required this.loggedIn,
    this.username,
    this.userId,
    this.role,
    this.lastSync,
    required this.pending,
    required this.refused,
    required this.metadataVersion,
    required this.system,
    required this.device,
  });

  String get _user {
    if (!loggedIn) return 'Non connecté';
    final name = (username ?? '').trim();
    final id = userId == null || userId == 0 ? '' : ' (n° $userId)';
    return '${name.isEmpty ? 'Identifiant non mémorisé' : name}$id';
  }

  /// Lignes affichées, dans l'ordre : libellé et valeur.
  List<MapEntry<String, String>> get rows => [
    MapEntry('Version', '$version (build $build)'),
    MapEntry('Environnement', environment),
    MapEntry('Serveur', server),
    MapEntry('Utilisateur', _user),
    MapEntry('Rôle', loggedIn ? (role ?? 'Non renseigné') : 'Non connecté'),
    MapEntry(
      'Dernière synchronisation réussie',
      lastSync == null
          ? 'Jamais'
          : DateFormat('dd/MM/yyyy à HH:mm').format(lastSync!.toLocal()),
    ),
    MapEntry('Échantillons en attente d’envoi', '$pending'),
    MapEntry('Échantillons refusés', '$refused'),
    MapEntry(
      'Version des métadonnées',
      metadataVersion.isEmpty ? 'Non reçue' : metadataVersion,
    ),
    MapEntry('Système', system),
    MapEntry('Téléphone', device),
  ];

  /// Texte copié dans le presse-papiers.
  String toText() => [
    'LSTracker mobile',
    for (final r in rows) '${r.key} : ${r.value}',
  ].join('\n');

  /// Rassemble les informations sur le téléphone.
  static Future<AboutInfo> collect() async {
    final pkg = await PackageInfo.fromPlatform();
    final store = AuthStore();
    final token = await store.accessToken;
    final loggedIn = token != null && token.isNotEmpty;
    final dao = SampleDao();
    final (system, device) = await _platform();
    return AboutInfo(
      version: pkg.version,
      build: pkg.buildNumber,
      environment: AppConfig.environment,
      server: AppConfig.apiBase,
      loggedIn: loggedIn,
      username: loggedIn ? await store.savedUsername : null,
      userId: loggedIn ? await store.userId : null,
      role: loggedIn ? await store.role : null,
      lastSync: await SyncService(sampleDao: dao).getLastPull(),
      pending: await dao.countDirty(),
      refused: await dao.countRefused(),
      metadataVersion: await MetadataDao().currentVersion(),
      system: system,
      device: device,
    );
  }

  static Future<(String, String)> _platform() async {
    try {
      final info = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final a = await info.androidInfo;
        return (
          'Android ${a.version.release} (API ${a.version.sdkInt})',
          '${a.manufacturer} ${a.model}',
        );
      }
      if (Platform.isIOS) {
        final i = await info.iosInfo;
        return ('${i.systemName} ${i.systemVersion}', i.utsname.machine);
      }
      return (Platform.operatingSystem, 'Non renseigné');
    } catch (_) {
      return ('Non renseigné', 'Non renseigné');
    }
  }
}
