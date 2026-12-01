import 'dart:convert';

import 'package:flutter/material.dart';

/// Nature d'un message d'échec de connexion, qui fixe sa mise en évidence.
enum LoginErrorKind {
  /// Erreur ordinaire (texte rouge).
  plain,

  /// Tentatives restantes avant le blocage (encadré orange).
  attemptsWarning,

  /// Compte bloqué (encadré rouge).
  blocked,
}

/// Message affiché sous le formulaire de connexion.
class LoginErrorMessage {
  static const generic = 'Identifiant ou mot de passe incorrect.';

  /// Longueur maximale d'un message du serveur affiché tel quel.
  static const maxLength = 200;

  final String text;
  final LoginErrorKind kind;

  const LoginErrorMessage(this.text, [this.kind = LoginErrorKind.plain]);

  /// Refus 401 de /api_v2/auth/login : le champ `message` du serveur s'il
  /// est présent (texte seul, longueur limitée), sinon le message générique.
  /// Le corps brut de la réponse n'est jamais affiché.
  factory LoginErrorMessage.unauthorized(Object? body) {
    final msg = serverMessage(body);
    if (msg == null) return const LoginErrorMessage(generic);
    return LoginErrorMessage(msg, kindOf(msg));
  }

  /// Champ `message` d'un corps JSON, nettoyé ; null s'il est absent.
  static String? serverMessage(Object? body) {
    Object? data = body;
    if (data is String) {
      try {
        data = jsonDecode(data);
      } catch (_) {
        return null;
      }
    }
    if (data is! Map) return null;
    final raw = data['message'];
    if (raw is! String) return null;
    final text = raw
        .replaceAll(RegExp(r'[\u0000-\u001F\u007F]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (text.isEmpty) return null;
    return text.length <= maxLength
        ? text
        : '${text.substring(0, maxLength - 1).trimRight()}…';
  }

  /// Blocage du compte, avertissement de tentatives restantes, ou erreur.
  static LoginErrorKind kindOf(String message) {
    final m = message.toLowerCase();
    if (m.contains('bloqué')) return LoginErrorKind.blocked;
    if (m.contains('tentative')) return LoginErrorKind.attemptsWarning;
    return LoginErrorKind.plain;
  }
}

/// Rendu du message : texte rouge, ou encadré orange (tentatives restantes)
/// ou rouge (compte bloqué).
class LoginErrorView extends StatelessWidget {
  final LoginErrorMessage error;

  const LoginErrorView(this.error, {super.key});

  static const warningColor = Color(0xFFB45309);

  @override
  Widget build(BuildContext context) {
    switch (error.kind) {
      case LoginErrorKind.plain:
        return Text(error.text, style: const TextStyle(color: Colors.red));
      case LoginErrorKind.attemptsWarning:
        return _box(
          key: const ValueKey('login-error-warning'),
          icon: Icons.warning_amber_rounded,
          color: warningColor,
          background: const Color(0xFFFFF7ED),
        );
      case LoginErrorKind.blocked:
        return _box(
          key: const ValueKey('login-error-blocked'),
          icon: Icons.lock_outline,
          color: Colors.red.shade800,
          background: Colors.red.shade50,
        );
    }
  }

  Widget _box({
    required Key key,
    required IconData icon,
    required Color color,
    required Color background,
  }) {
    return Container(
      key: key,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              error.text,
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
