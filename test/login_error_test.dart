import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lstracker/data/db/metadata_dao.dart';
import 'package:lstracker/data/services/auth_service.dart';
import 'package:lstracker/data/stores/auth_store.dart';
import 'package:lstracker/features/login/login_error.dart';
import 'package:lstracker/features/login/login_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/test_db.dart';

const _warning =
    'Identifiant ou mot de passe incorrect. Il vous reste 2 tentative(s) '
    'avant le blocage du compte.';
const _blocked =
    'Compte bloqué après 5 tentatives. Contactez l\'administration centrale.';

class _Adapter implements HttpClientAdapter {
  ResponseBody Function()? responder;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async => responder!();

  @override
  void close({bool force = false}) {}
}

ResponseBody _response(int status, String body, {String type = 'json'}) =>
    ResponseBody.fromBytes(
      Uint8List.fromList(utf8.encode(body)),
      status,
      headers: {
        'content-type': [
          type == 'json' ? 'application/json; charset=utf-8' : 'text/html',
        ],
      },
    );

void main() {
  group('lecture du refus 401', () {
    test('tentatives restantes : avertissement', () {
      final e = LoginErrorMessage.unauthorized({'message': _warning});
      expect(e.text, _warning);
      expect(e.kind, LoginErrorKind.attemptsWarning);
    });

    test('compte bloqué', () {
      final e = LoginErrorMessage.unauthorized({'message': _blocked});
      expect(e.text, _blocked);
      expect(e.kind, LoginErrorKind.blocked);
    });

    test('sans message : message générique', () {
      for (final body in <Object?>[
        null,
        <String, dynamic>{},
        {'message': '   '},
        {'message': 42},
        '<html>java.lang.IllegalStateException at …</html>',
        ['message'],
      ]) {
        final e = LoginErrorMessage.unauthorized(body);
        expect(e.text, LoginErrorMessage.generic, reason: '$body');
        expect(e.kind, LoginErrorKind.plain);
      }
    });

    test('texte seul : corps JSON en chaîne, caractères de contrôle, '
        'longueur limitée', () {
      expect(
        LoginErrorMessage.unauthorized(jsonEncode({'message': _blocked})).text,
        _blocked,
      );
      expect(
        LoginErrorMessage.serverMessage({'message': 'Ligne 1\n\tLigne 2'}),
        'Ligne 1 Ligne 2',
      );
      final long = LoginErrorMessage.serverMessage({'message': 'a' * 500})!;
      expect(long.length, LoginErrorMessage.maxLength);
      expect(long.endsWith('…'), isTrue);
    });

    test('message ordinaire du serveur : sans mise en évidence', () {
      final e = LoginErrorMessage.unauthorized({
        'message': 'Identifiant ou mot de passe incorrect.',
      });
      expect(e.kind, LoginErrorKind.plain);
    });
  });

  group('écran de connexion sur un refus 401', () {
    late _Adapter adapter;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await setUpTestDb();
      adapter = _Adapter();
    });
    tearDown(tearDownTestDb);

    Future<void> login(WidgetTester t, ResponseBody Function() answer) async {
      adapter.responder = answer;
      final dio = Dio()..httpClientAdapter = adapter;
      await t.pumpWidget(
        MaterialApp(
          home: LoginScreen(
            authService: AuthService(dio, AuthStore(), MetadataDao()),
          ),
        ),
      );
      await t.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await t.enterText(fields.at(0), 'convoyeur1');
      await t.enterText(fields.at(1), 'mauvais');
      await t.tap(find.text('Se connecter'));
      await t.runAsync(() => Future<void>.delayed(Duration.zero));
      await t.pumpAndSettle();
    }

    testWidgets('tentatives restantes : encadré orange', (t) async {
      await login(t, () => _response(401, jsonEncode({'message': _warning})));
      expect(find.byKey(const ValueKey('login-error-warning')), findsOneWidget);
      expect(find.text(_warning), findsOneWidget);
    });

    testWidgets('compte bloqué : encadré rouge', (t) async {
      await login(t, () => _response(401, jsonEncode({'message': _blocked})));
      expect(find.byKey(const ValueKey('login-error-blocked')), findsOneWidget);
      expect(find.text(_blocked), findsOneWidget);
    });

    testWidgets('sans message : message générique, jamais le corps brut', (
      t,
    ) async {
      await login(
        t,
        () => _response(401, '<html>stacktrace</html>', type: 'html'),
      );
      expect(find.text(LoginErrorMessage.generic), findsOneWidget);
      expect(find.textContaining('stacktrace'), findsNothing);
      expect(find.byKey(const ValueKey('login-error-warning')), findsNothing);
      expect(find.byKey(const ValueKey('login-error-blocked')), findsNothing);
    });
  });
}
