import 'package:lstracker/data/models/sample.dart';
import 'package:lstracker/utils/auth_utils.dart';

/// Actions proposées sur une sélection d'échantillons de la liste.
enum SampleListAction {
  depositToLab,
  edit,
  delete,
  editDeposit,
  accept,
  reject,
  resultReady,
  analysisFailed,
  collectResults,
}

const _delivered = {
  SampleStatus.receivedAtDistrictLab,
  SampleStatus.receivedAtHub,
  SampleStatus.receivedAtReferenceLab,
  SampleStatus.receivedAtTbLab,
};

const _accepted = {
  SampleStatus.acceptedAtDistrictLab,
  SampleStatus.acceptedAtHub,
  SampleStatus.acceptedAtReferenceLab,
  SampleStatus.acceptedAtTbLab,
};

/// Actions autorisées pour une liste filtrée sur [status], selon le [role].
///
/// Tâches de terrain ([AuthUtils.canDoConveyorTasks]) : déposer, modifier ou
/// supprimer une collecte, modifier le dépôt tant que le laboratoire ne l'a
/// pas reçu, récupérer les résultats. Tâches de laboratoire
/// ([AuthUtils.canDoLabTasks]) : accepter, rejeter, résultat prêt, analyses
/// échouées. Les autres rôles consultent sans agir.
Set<SampleListAction> sampleListActionsFor({
  required String? status,
  required String? role,
}) {
  final conveyor = AuthUtils.canDoConveyorTasks(role);
  final lab = AuthUtils.canDoLabTasks(role);
  status = status?.toUpperCase();

  if (status == SampleStatus.onTransit) {
    return conveyor
        ? {
            SampleListAction.depositToLab,
            SampleListAction.edit,
            SampleListAction.delete,
          }
        : {};
  }
  if (_delivered.contains(status)) {
    return {
      if (lab) ...[SampleListAction.accept, SampleListAction.reject],
      if (conveyor) SampleListAction.editDeposit,
    };
  }
  if (_accepted.contains(status)) {
    return lab
        ? {SampleListAction.resultReady, SampleListAction.analysisFailed}
        : {};
  }
  if (status == SampleStatus.analysisDone) {
    return conveyor ? {SampleListAction.collectResults} : {};
  }
  return {};
}

/// Vrai si un échantillon à ce [status] attend encore sa réception par le
/// laboratoire, seule période où le dépôt peut être modifié.
bool isAwaitingLabReception(String? status) =>
    _delivered.contains(status?.toUpperCase());
