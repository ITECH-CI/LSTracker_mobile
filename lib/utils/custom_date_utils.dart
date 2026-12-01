import 'package:intl/intl.dart';
import 'package:lstracker/utils/entry_window.dart';

class CustomDateUtils {
  /// Converts a date string to a human-readable format.
  static String? toHumanReadable(String? dateString) {
    if (dateString == null || dateString.isEmpty) {
      return null;
    }

    // On s'assure que la chaîne a au moins 16 caractères avant de la découper.
    final String parsedString = dateString.length >= 16
        ? dateString.substring(0, 16)
        : dateString;

    try {
      final DateTime dateTime = DateTime.parse(parsedString);

      final DateFormat formatter = DateFormat('dd/MM/yyyy à HH:mm');
      return formatter.format(dateTime);
    } catch (e) {
      try {
        final String isoFormatted = parsedString.replaceFirst(' ', 'T');
        final DateTime dateTime = DateTime.parse(isoFormatted);

        final DateFormat formatter = DateFormat('dd/MM/yyyy à HH:mm');
        return formatter.format(dateTime);
      } catch (e2) {
        return null;
      }
    }
  }

  /// Borne basse d'une date enregistrée : le garde-fou absolu, commun avec
  /// le serveur. La fenêtre de saisie (EntryWindow) ne s'applique qu'au
  /// choix d'une date : un échantillon saisi il y a plus de N jours reste
  /// valide et peut être modifié puis renvoyé.
  static DateTime get minCollectionDate => EntryWindow.absoluteMin;

  /// Borne haute : aujourd'hui (pas de collecte dans le futur).
  /// Inclusif jusqu'à fin de journée (23:59:59).
  static DateTime get maxCollectionDate {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, 23, 59, 59);
  }

  /// Valide une date saisie comme "yyyy-MM-dd" ou ISO ("yyyy-MM-ddTHH:mm").
  /// Retourne null si valide, un message d'erreur sinon.
  /// Règles : non vide, parsable, dans [minCollectionDate, maxCollectionDate].
  static String? validateCollectionDate(String? value, {bool required = true}) {
    if (value == null || value.trim().isEmpty) {
      return required ? 'Date requise' : null;
    }
    final raw = value.trim();
    // Accepte "yyyy-MM-dd" ou "yyyy-MM-dd HH:mm" ou "yyyy-MM-ddTHH:mm"
    final iso = raw.contains('T') ? raw : raw.replaceFirst(' ', 'T');
    final dt = DateTime.tryParse(iso) ?? DateTime.tryParse(iso.substring(0, iso.length > 10 ? 10 : iso.length));
    if (dt == null) {
      return 'Date invalide (attendu yyyy-MM-dd)';
    }
    final minD = minCollectionDate;
    if (dt.isBefore(minD)) {
      return 'Date antérieure au ${DateFormat('dd/MM/yyyy').format(minD)}.';
    }
    if (dt.isAfter(maxCollectionDate)) {
      return 'Date dans le futur non autorisée';
    }
    return null;
  }

  /// Variante combinée date + heure (ex. "yyyy-MM-dd HH:mm").
  /// Mêmes bornes que validateCollectionDate.
  static String? validateCollectionDateTime(String? value, {bool required = true}) {
    return validateCollectionDate(value, required: required);
  }

  /// Tolérance sur l'horloge du téléphone avant de considérer une date
  /// comme « dans le futur ».
  static const futureTolerance = Duration(minutes: 5);

  /// Contrôle d'une date d'étape (dépôt, acceptation, résultat…).
  /// Retourne null si valide, un message d'erreur sinon.
  /// [notBefore] : date de l'étape précédente la plus récente, décrite par
  /// [notBeforeLabel] avec sa préposition (ex. « à la collecte »).
  static String? checkStepDate(
    DateTime dt, {
    DateTime? notBefore,
    String? notBeforeLabel,
  }) {
    if (dt.isAfter(DateTime.now().add(futureTolerance))) {
      return 'Date dans le futur non autorisée.';
    }
    if (notBefore != null && dt.isBefore(notBefore)) {
      final when = DateFormat('dd/MM/yyyy à HH:mm').format(notBefore);
      return 'Date antérieure ${notBeforeLabel ?? "à l'étape précédente"} ($when).';
    }
    return null;
  }

  /// Écart au-delà duquel un prélèvement est signalé comme ancien.
  static const oldPrelevementGap = Duration(days: 60);
  static const oldPrelevementWarning = 'Prélèvement ancien, vérifiez la date.';

  /// Contrôle bloquant de la date de prélèvement : pas avant le 1er janvier
  /// 2024, pas dans le futur, pas après la collecte. Elle n'est pas soumise
  /// à la fenêtre de saisie. Retourne null si valide.
  static String? checkPrelevementDate(DateTime prelevement, {DateTime? collecte}) {
    if (prelevement.isBefore(EntryWindow.absoluteMin)) {
      final min = DateFormat('dd/MM/yyyy').format(EntryWindow.absoluteMin);
      return 'Date de prélèvement antérieure au $min.';
    }
    final future = checkStepDate(prelevement);
    if (future != null) return future;
    if (collecte != null && prelevement.isAfter(collecte)) {
      final when = DateFormat('dd/MM/yyyy à HH:mm').format(collecte);
      return 'Date de prélèvement postérieure à la collecte ($when).';
    }
    return null;
  }

  /// Avertissement non bloquant : prélèvement antérieur de plus de 60 jours
  /// à la collecte (à aujourd'hui si la collecte n'est pas encore datée).
  static String? prelevementWarning(DateTime? prelevement, {DateTime? collecte}) {
    if (prelevement == null) return null;
    final ref = collecte ?? DateTime.now();
    return ref.difference(prelevement) > oldPrelevementGap
        ? oldPrelevementWarning
        : null;
  }

  /// Parse une date stockée ("yyyy-MM-dd", "yyyy-MM-dd HH:mm" ou ISO).
  static DateTime? parseStored(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return DateTime.tryParse(value.trim().replaceFirst(' ', 'T'));
  }
}
