import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lstracker/features/sync/sync_screen.dart';
import 'package:lstracker/utils/app_nav.dart';
import 'package:lstracker/widgets/global_bottom_nav.dart';
import 'package:lstracker/widgets/sync_queue_action.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/test_db.dart';

/// Écran factice : barre d'application avec l'action Sync, barre du bas.
Widget _page(String text, BottomTab tab) => Scaffold(
  appBar: AppBar(title: Text(text), actions: const [SyncQueueAction()]),
  body: Center(child: Text(text)),
  bottomNavigationBar: GlobalBottomNav(current: tab, userRole: 'ADMIN'),
);

Widget _app() => MaterialApp(
  navigatorObservers: [AppNav.observer],
  home: _page('Accueil', BottomTab.dashboard),
  routes: {
    SyncScreen.route: (_) => _page('Écran Sync', BottomTab.sync),
    '/autre': (_) => _page('Autre', BottomTab.collect),
    '/detail': (ctx) => Scaffold(
      appBar: AppBar(),
      body: Text('Détail ${ModalRoute.of(ctx)!.settings.arguments}'),
    ),
  },
);

int get _depth => AppNav.observer.routes.length;

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await setUpTestDb();
    AppNav.observer.reset();
  });
  tearDown(tearDownTestDb);

  Future<void> start(WidgetTester t) async {
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
  }

  /// Démonte l’application et laisse expirer ses minuteries (dont le délai
  /// de 10 s posé par sqflite autour des requêtes des compteurs).
  Future<void> finish(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 11));
  }

  Finder syncTab() => find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text('Sync'),
  );

  testWidgets('trois appuis sur Sync, puis un seul retour ramène à l’écran '
      'précédent', (t) async {
    await start(t);
    for (var i = 0; i < 3; i++) {
      await t.tap(syncTab().last);
      await t.pumpAndSettle();
    }
    expect(find.text('Écran Sync'), findsWidgets);
    expect(_depth, 2);

    await t.pageBack();
    await t.pumpAndSettle();
    expect(find.text('Accueil'), findsWidgets);
    expect(_depth, 1);
    await finish(t);
  });

  testWidgets('double appui rapide : un seul écran ouvert', (t) async {
    await start(t);
    // Deux appuis sur le même bouton, sans image intermédiaire.
    await t.tap(syncTab());
    await t.tap(syncTab());
    await t.pumpAndSettle();
    expect(_depth, 2);
    await finish(t);
  });

  testWidgets('action Sync de la barre d’application : pas d’empilement', (
    t,
  ) async {
    await start(t);
    for (var i = 0; i < 3; i++) {
      await t.tap(find.byType(SyncQueueAction).last);
      await t.pumpAndSettle();
    }
    expect(_depth, 2);
    await t.pageBack();
    await t.pumpAndSettle();
    expect(find.text('Accueil'), findsWidgets);
    await finish(t);
  });

  testWidgets('onglet d’un écran déjà dans la pile : retour à lui', (t) async {
    await start(t);
    await t.tap(syncTab());
    await t.pumpAndSettle();
    final ctx = t.element(find.text('Écran Sync').last);
    Navigator.of(ctx).pushNamed('/autre');
    await t.pumpAndSettle();
    expect(_depth, 3);

    await t.tap(syncTab().last);
    await t.pumpAndSettle();
    expect(_depth, 2, reason: 'retour à Sync, sans nouvel écran');
    expect(find.text('Écran Sync'), findsWidgets);
    await finish(t);
  });

  testWidgets('bouton qui ouvre un écran : double appui ignoré, autre '
      'argument accepté', (t) async {
    await start(t);
    final ctx = t.element(find.text('Accueil').last);
    AppNav.push(ctx, '/detail', arguments: {'id': 1});
    AppNav.push(ctx, '/detail', arguments: {'id': 1});
    await t.pumpAndSettle();
    expect(_depth, 2);
    expect(find.text('Détail {id: 1}'), findsOneWidget);

    AppNav.push(
      t.element(find.text('Détail {id: 1}')),
      '/detail',
      arguments: {'id': 2},
    );
    await t.pumpAndSettle();
    expect(_depth, 3);
    await finish(t);
  });
}
