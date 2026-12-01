import 'dart:convert';

import 'package:flutter/material.dart';

/// Navigation sans empilement de doublons.
///
/// [observer] suit la pile réelle des écrans (nom de route et arguments) ;
/// il est déclaré dans `navigatorObservers` de l'application. Il est mis à
/// jour au moment même de l'ouverture d'un écran : un second appui rapide
/// voit donc l'écran déjà ouvert et ne l'ouvre pas une seconde fois.
class AppNav {
  AppNav._();

  static final AppNavObserver observer = AppNavObserver();

  /// Onglet de la barre du bas ou action globale : écran déjà affiché, rien ;
  /// déjà dans la pile, retour à lui ; sinon il est ouvert. Avec
  /// [anyArguments], seul le nom de la route compte. Avec [clearStack], un
  /// écran absent de la pile devient le seul écran.
  static Future<void> goTo(
    BuildContext context,
    String name, {
    Object? arguments,
    bool anyArguments = false,
    bool clearStack = false,
  }) async {
    final nav = Navigator.of(context);
    bool same(Route<dynamic> r) =>
        r.settings.name == name &&
        (anyArguments || _key(r.settings.arguments) == _key(arguments));

    final routes = observer.routes;
    if (routes.isNotEmpty && same(routes.last)) return;
    if (routes.any(same)) {
      nav.popUntil(same);
      return;
    }
    if (clearStack) {
      await nav.pushNamedAndRemoveUntil(
        name,
        (_) => false,
        arguments: arguments,
      );
    } else {
      await nav.pushNamed(name, arguments: arguments);
    }
  }

  /// Ouvre un écran, sauf s'il est déjà affiché avec les mêmes arguments
  /// (double appui rapide) : renvoie alors null sans rien ouvrir.
  static Future<T?> push<T extends Object?>(
    BuildContext context,
    String name, {
    Object? arguments,
  }) async {
    if (isTop(name, arguments: arguments)) return null;
    return Navigator.of(context).pushNamed<T>(name, arguments: arguments);
  }

  /// Variante pour un écran ouvert par son constructeur : [name] l'identifie
  /// dans la pile.
  static Future<T?> pushPage<T extends Object?>(
    BuildContext context,
    String name,
    WidgetBuilder builder,
  ) async {
    if (isTop(name)) return null;
    return Navigator.of(context).push<T>(
      MaterialPageRoute(
        builder: builder,
        settings: RouteSettings(name: name),
      ),
    );
  }

  /// Vrai si l'écran affiché est [name] avec ces [arguments].
  static bool isTop(String name, {Object? arguments}) {
    final routes = observer.routes;
    if (routes.isEmpty) return false;
    final top = routes.last.settings;
    return top.name == name && _key(top.arguments) == _key(arguments);
  }

  static String _key(Object? args) {
    if (args == null) return '';
    try {
      return jsonEncode(args, toEncodable: (o) => o.toString());
    } catch (_) {
      return args.toString();
    }
  }
}

/// Pile des routes du navigateur principal.
class AppNavObserver extends NavigatorObserver {
  final List<Route<dynamic>> _routes = [];

  List<Route<dynamic>> get routes => List.unmodifiable(_routes);

  /// **Pour les tests uniquement** : oublie la pile d'une application
  /// précédente.
  @visibleForTesting
  void reset() => _routes.clear();

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _routes.add(route);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _routes.remove(route);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _routes.remove(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final i = oldRoute == null ? -1 : _routes.indexOf(oldRoute);
    if (newRoute == null) return;
    if (i >= 0) {
      _routes[i] = newRoute;
    } else {
      _routes.add(newRoute);
    }
  }
}
