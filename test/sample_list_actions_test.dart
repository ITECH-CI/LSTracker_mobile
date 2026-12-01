import 'package:flutter_test/flutter_test.dart';
import 'package:lstracker/data/models/sample.dart';
import 'package:lstracker/features/samples/sample_list_actions.dart';
import 'package:lstracker/utils/auth_utils.dart';

const _labActions = {
  SampleListAction.accept,
  SampleListAction.reject,
  SampleListAction.resultReady,
  SampleListAction.analysisFailed,
};

const _delivered = [
  SampleStatus.receivedAtDistrictLab,
  SampleStatus.receivedAtHub,
  SampleStatus.receivedAtReferenceLab,
  SampleStatus.receivedAtTbLab,
];

const _accepted = [
  SampleStatus.acceptedAtDistrictLab,
  SampleStatus.acceptedAtHub,
  SampleStatus.acceptedAtReferenceLab,
  SampleStatus.acceptedAtTbLab,
];

const _allStatuses = [
  SampleStatus.onTransit,
  ..._delivered,
  ..._accepted,
  SampleStatus.analysisDone,
  SampleStatus.nonConform,
  SampleStatus.analysisFailed,
  SampleStatus.resultCollected,
  SampleStatus.resultOnSite,
];

Set<SampleListAction> _for(String status, String? role) =>
    sampleListActionsFor(status: status, role: role);

void main() {
  group('AuthUtils.canDoLabTasks', () {
    test('biologiste et administrateur', () {
      expect(AuthUtils.canDoLabTasks('BIOLOGISTE'), isTrue);
      expect(AuthUtils.canDoLabTasks('ADMIN'), isTrue);
      expect(AuthUtils.canDoLabTasks('biologiste'), isTrue);
    });

    test('aucun autre rôle', () {
      for (final r in [
        'CONVOYEUR',
        'USER',
        'MANAGER',
        'SUPERVISEUR_REGION',
        'SUPERVISEUR_DISTRICT',
        'SUPER_ADMIN',
        null,
      ]) {
        expect(AuthUtils.canDoLabTasks(r), isFalse, reason: '$r');
      }
    });
  });

  group('BIOLOGISTE', () {
    test('accepte et rejette un échantillon déposé', () {
      for (final st in _delivered) {
        expect(_for(st, 'BIOLOGISTE'), {
          SampleListAction.accept,
          SampleListAction.reject,
        }, reason: st);
      }
    });

    test('déclare résultat prêt ou analyse échouée après acceptation', () {
      for (final st in _accepted) {
        expect(_for(st, 'BIOLOGISTE'), {
          SampleListAction.resultReady,
          SampleListAction.analysisFailed,
        }, reason: st);
      }
    });

    test('aucune tâche de terrain', () {
      for (final st in _allStatuses) {
        final a = _for(st, 'BIOLOGISTE');
        expect(a.difference(_labActions), isEmpty, reason: st);
      }
    });
  });

  group('CONVOYEUR', () {
    test('aucune action de laboratoire, quel que soit le statut', () {
      for (final st in _allStatuses) {
        expect(
          _for(st, 'CONVOYEUR').intersection(_labActions),
          isEmpty,
          reason: st,
        );
      }
    });

    test('modifie le dépôt tant que le laboratoire ne l’a pas reçu', () {
      for (final st in _delivered) {
        expect(_for(st, 'CONVOYEUR'), {
          SampleListAction.editDeposit,
        }, reason: st);
      }
      for (final st in _accepted) {
        expect(_for(st, 'CONVOYEUR'), isEmpty, reason: st);
      }
    });

    test(
      'dépose, modifie, supprime une collecte et récupère les résultats',
      () {
        expect(_for(SampleStatus.onTransit, 'CONVOYEUR'), {
          SampleListAction.depositToLab,
          SampleListAction.edit,
          SampleListAction.delete,
        });
        expect(_for(SampleStatus.analysisDone, 'CONVOYEUR'), {
          SampleListAction.collectResults,
        });
      },
    );
  });

  group('ADMIN', () {
    test('cumule les actions du laboratoire et du terrain', () {
      expect(_for(SampleStatus.receivedAtHub, 'ADMIN'), {
        SampleListAction.accept,
        SampleListAction.reject,
        SampleListAction.editDeposit,
      });
      expect(_for(SampleStatus.acceptedAtHub, 'ADMIN'), {
        SampleListAction.resultReady,
        SampleListAction.analysisFailed,
      });
      expect(_for(SampleStatus.onTransit, 'ADMIN'), hasLength(3));
    });
  });

  group('rôles de consultation', () {
    test('aucune action', () {
      for (final r in [
        'USER',
        'MANAGER',
        'SUPERVISEUR_REGION',
        'SUPERVISEUR_DISTRICT',
        null,
      ]) {
        for (final st in _allStatuses) {
          expect(_for(st, r), isEmpty, reason: '$r / $st');
        }
      }
    });
  });

  test('statut en minuscules reconnu', () {
    expect(_for('received_at_hub', 'BIOLOGISTE'), {
      SampleListAction.accept,
      SampleListAction.reject,
    });
  });

  group('isAwaitingLabReception', () {
    test('vrai seulement avant réception', () {
      for (final st in _delivered) {
        expect(isAwaitingLabReception(st), isTrue, reason: st);
      }
      for (final st in [SampleStatus.onTransit, ..._accepted, null]) {
        expect(isAwaitingLabReception(st), isFalse, reason: '$st');
      }
    });
  });
}
