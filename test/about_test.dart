import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lstracker/app_config/app_config.dart';
import 'package:lstracker/data/db/sample_dao.dart';
import 'package:lstracker/data/models/sample.dart';
import 'package:lstracker/features/about/about_info.dart';
import 'package:lstracker/features/about/about_screen.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/test_db.dart';

AboutInfo _info({bool loggedIn = true}) => AboutInfo(
  version: '2.2.4',
  build: '11',
  environment: 'demo',
  server: 'https://lstracker-demo.itech-civ.org',
  loggedIn: loggedIn,
  username: 'convoyeur1',
  role: 'CONVOYEUR',
  lastSync: DateTime(2026, 12, 1, 9, 30),
  pending: 3,
  refused: 1,
  metadataVersion: 'v-4-12',
  system: 'Android 14 (API 34)',
  device: 'samsung SM-A155F',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('texte copié', () {
    test('toutes les informations, une par ligne', () {
      expect(_info().toText(), '''
LSTracker mobile
Version : 2.2.4 (build 11)
Environnement : demo
Serveur : https://lstracker-demo.itech-civ.org
Utilisateur : convoyeur1
Rôle : CONVOYEUR
Dernière synchronisation réussie : 01/12/2026 à 09:30
Échantillons en attente d’envoi : 3
Échantillons refusés : 1
Version des métadonnées : v-4-12
Système : Android 14 (API 34)
Téléphone : samsung SM-A155F''');
    });

    test('sans session ni synchronisation', () {
      final info = AboutInfo(
        version: '2.2.4',
        build: '11',
        environment: 'prod',
        server: 'https://lstracker.org',
        loggedIn: false,
        pending: 0,
        refused: 0,
        metadataVersion: '',
        system: 'Android 13 (API 33)',
        device: 'X',
      ).toText();
      expect(info, contains('Utilisateur : Non connecté'));
      expect(info, contains('Rôle : Non connecté'));
      expect(info, contains('Dernière synchronisation réussie : Jamais'));
      expect(info, contains('Version des métadonnées : Non reçue'));
    });
  });

  group('collecte sur le téléphone', () {
    setUp(() async {
      PackageInfo.setMockInitialValues(
        appName: 'LSTracker',
        packageName: 'org.itech.lstracker',
        version: '2.2.4',
        buildNumber: '11',
        buildSignature: '',
      );
      FlutterSecureStorage.setMockInitialValues({
        'access_token': 'SECRET-ACCESS',
        'refresh_token': 'SECRET-REFRESH',
        'role': 'CONVOYEUR',
        'user_id': '98765',
      });
      SharedPreferences.setMockInitialValues({
        'saved_username': 'convoyeur1',
        'sync.last_pull_at': '2026-12-01T08:30:00.000Z',
      });
      await setUpTestDb();
      final dao = SampleDao();
      await dao.insertSample(
        Sample(
          uuid: 'u-1',
          patientIdentifier: 'PATIENT-SECRET',
          sampleType: 'CV',
          sampleStatus: SampleStatus.onTransit,
          dirty: 1,
        ),
      );
      AppConfig.environment = 'demo';
    });
    tearDown(() async {
      AppConfig.environment = 'dev';
      await tearDownTestDb();
    });

    test('ni jeton ni donnée patient dans le texte', () async {
      final text = (await AboutInfo.collect()).toText();
      expect(text, isNot(contains('SECRET')));
      expect(
        text,
        isNot(contains('98765')),
        reason: 'identifiant interne absent',
      );
      expect(text, isNot(contains('n°')));
      expect(text, contains('Version : 2.2.4 (build 11)'));
      expect(text, contains('Environnement : demo'));
      expect(text, contains('Utilisateur : convoyeur1'));
      expect(text, contains('Rôle : CONVOYEUR'));
      expect(text, contains('Échantillons en attente d’envoi : 1'));
      expect(text, contains('Échantillons refusés : 0'));
    });
  });

  testWidgets('« Copier les informations » met le texte dans le '
      'presse-papiers', (t) async {
    String? copied;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    t.view.physicalSize = const Size(1080, 3200);
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(home: AboutScreen(loader: () async => _info())),
    );
    await t.pumpAndSettle();
    expect(find.text('Serveur'), findsOneWidget);
    expect(find.text('https://lstracker-demo.itech-civ.org'), findsOneWidget);
    await t.tap(find.text('Copier les informations'));
    await t.pumpAndSettle();
    expect(find.text('Informations copiées.'), findsOneWidget);
    expect(copied, _info().toText());
  });
}
