import 'package:shared_preferences/shared_preferences.dart';

/// Fenêtre de saisie des dates d'étape : [aujourd'hui − N jours ; aujourd'hui].
///
/// N vient de `entryWindowDays` dans `meta/full` (30 si absent). La fenêtre
/// ne limite que le choix d'une date dans les sélecteurs : un échantillon
/// saisi correctement il y a plus de N jours reste modifiable et s'envoie
/// normalement, le serveur l'acceptant à la synchronisation.
class EntryWindow {
  EntryWindow._();

  static const defaultDays = 30;

  /// Garde-fou absolu, commun avec le serveur.
  static final DateTime absoluteMin = DateTime(2024, 1, 1);

  static const _key = 'meta.entry_window_days';

  static int _days = defaultDays;
  static bool _loaded = false;

  static int get days => _days;

  /// Lit N depuis le stockage local (une seule fois par lancement).
  static Future<void> ensureLoaded() async {
    if (_loaded) return;
    final sp = await SharedPreferences.getInstance();
    _days = sp.getInt(_key) ?? defaultDays;
    _loaded = true;
  }

  /// Enregistre la valeur reçue du serveur ; absente ou invalide : 30.
  static Future<void> saveFromServer(Object? raw) async {
    final v = parse(raw);
    final sp = await SharedPreferences.getInstance();
    await sp.setInt(_key, v);
    _days = v;
    _loaded = true;
  }

  /// Valeur reçue convertie en nombre de jours, 30 si absente ou invalide.
  static int parse(Object? raw) {
    final v = raw is num ? raw.toInt() : int.tryParse('${raw ?? ''}'.trim());
    return (v == null || v < 0) ? defaultDays : v;
  }

  /// Premier jour proposé : début du jour `aujourd'hui − N`, jamais avant
  /// le garde-fou absolu.
  static DateTime firstDate({DateTime? now, int? days}) {
    final n = now ?? DateTime.now();
    final d = DateTime(n.year, n.month, n.day - (days ?? _days));
    return d.isBefore(absoluteMin) ? absoluteMin : d;
  }

  /// Dernier jour proposé : aujourd'hui.
  static DateTime lastDate({DateTime? now}) {
    final n = now ?? DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  /// Date initiale d'un sélecteur, ramenée dans la fenêtre (une date
  /// enregistrée hors fenêtre ferait lever une assertion à showDatePicker).
  static DateTime clampInitial(DateTime? d, {DateTime? now, int? days}) =>
      clampDay(d, firstDate(now: now, days: days), lastDate(now: now));

  /// Dernier jour proposé pour la date de prélèvement : le jour de la
  /// collecte, sinon aujourd'hui. La date de prélèvement n'est pas soumise
  /// à la fenêtre : elle part du garde-fou absolu ([absoluteMin]).
  static DateTime prelevementLastDate({DateTime? collecte, DateTime? now}) {
    final today = lastDate(now: now);
    if (collecte == null) return today;
    final c = DateTime(collecte.year, collecte.month, collecte.day);
    if (c.isAfter(today)) return today;
    return c.isBefore(absoluteMin) ? absoluteMin : c;
  }

  /// [d] ramenée au jour, dans [first ; last] ; `null` donne [last].
  static DateTime clampDay(DateTime? d, DateTime first, DateTime last) {
    final day = d == null ? last : DateTime(d.year, d.month, d.day);
    if (day.isBefore(first)) return first;
    if (day.isAfter(last)) return last;
    return day;
  }
}
