/// Refus d'un échantillon par le serveur au push (liste `rejected`).
class SyncRefusal {
  static const transitionNotAllowed = 'TRANSITION_NOT_ALLOWED';
  static const dateOutOfWindow = 'DATE_OUT_OF_WINDOW';

  final String code;

  /// Message du serveur, rédigé pour être affiché tel quel.
  final String message;

  const SyncRefusal(this.code, this.message);

  /// Ce que l'utilisateur peut faire, selon le code.
  static String explain(String? code) {
    switch (code) {
      case transitionNotAllowed:
        return 'Action non autorisée pour votre rôle : elle ne peut pas être '
            'enregistrée sur le serveur.';
      case dateOutOfWindow:
        return 'Date impossible : corrigez-la, puis renvoyez l’échantillon.';
      default:
        return 'Refusé par le serveur : corrigez l’échantillon, puis '
            'renvoyez-le.';
    }
  }

  /// Lit la liste `rejected` d'une réponse de push : uuid → refus.
  static Map<String, SyncRefusal> parseRejected(Object? rejected) {
    final out = <String, SyncRefusal>{};
    if (rejected is! List) return out;
    for (final r in rejected) {
      if (r is! Map) continue;
      final uuid = (r['uuid'] ?? '').toString();
      if (uuid.isEmpty) continue;
      final code = (r['code'] ?? '').toString().trim();
      final msg = (r['message'] ?? '').toString().trim();
      out[uuid] = SyncRefusal(
        code.isEmpty ? 'REFUSED' : code,
        msg.isEmpty ? explain(code) : msg,
      );
    }
    return out;
  }
}
