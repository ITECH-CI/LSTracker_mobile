import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lstracker/data/db/sample_dao.dart';
import 'package:lstracker/data/models/sample.dart';
import 'package:lstracker/data/models/sync_refusal.dart';
import 'package:lstracker/data/services/sync_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/test_db.dart';

class _Adapter implements HttpClientAdapter {
  ResponseBody Function(RequestOptions o)? responder;
  final pushedUuids = <List<String>>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.path.contains('push')) {
      final data = options.data as Map;
      pushedUuids.add([
        for (final s in data['samples'] as List) (s as Map)['uuid'] as String,
      ]);
    }
    return responder!(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Map<String, dynamic> body) => ResponseBody.fromBytes(
  Uint8List.fromList(utf8.encode(jsonEncode(body))),
  200,
  headers: {
    'content-type': ['application/json; charset=utf-8'],
  },
);

Sample _dirty(String uuid) => Sample(
  uuid: uuid,
  sampleType: 'CV',
  sampleStatus: SampleStatus.onTransit,
  createdAt: '2026-11-20 10:00',
  lastupdatedAt: '2026-11-20 10:00',
  dirty: 1,
);

void main() {
  late SampleDao dao;
  late SyncService sync;
  late _Adapter adapter;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await setUpTestDb();
    dao = SampleDao();
    adapter = _Adapter();
    final dio = Dio()..httpClientAdapter = adapter;
    sync = SyncService(dio: dio, sampleDao: dao);
  });
  tearDown(tearDownTestDb);

  group('liste rejected du push', () {
    setUp(() async {
      await dao.insertSample(_dirty('ok'));
      await dao.insertSample(_dirty('date'));
      await dao.insertSample(_dirty('role'));
      await dao.insertSample(_dirty('muet'));
      adapter.responder = (_) => _json({
        'mapped': [
          {'uuid': 'ok', 'external_id': '1'},
        ],
        'rejected': [
          {
            'uuid': 'date',
            'code': 'DATE_OUT_OF_WINDOW',
            'message': 'La date de collecte (02/09/2027) est dans le futur.',
          },
          {
            'uuid': 'role',
            'code': 'TRANSITION_NOT_ALLOWED',
            'message': 'Étape réservée au laboratoire.',
          },
        ],
      });
      await sync.pushDirty();
    });

    test('refusé : marqué avec le code et le message du serveur', () async {
      final s = (await dao.findByUuid('date'))!;
      expect(s.dirty, 1);
      expect(s.isSyncRefused, isTrue);
      expect(s.syncRefusalCode, 'DATE_OUT_OF_WINDOW');
      expect(
        s.syncRefusalMessage,
        'La date de collecte (02/09/2027) est dans le futur.',
      );
      expect(await dao.countRefused(), 2);
      expect((await dao.listRefused()).map((s) => s.uuid).toSet(), {
        'date',
        'role',
      });
    });

    test('ni acquitté ni refusé : « non acquitté », pas « refusé »', () async {
      final s = (await dao.findByUuid('muet'))!;
      expect(s.isSyncRefused, isFalse);
      expect(s.dirty, 1);
    });

    test('acquitté : plus en attente', () async {
      expect((await dao.findByUuid('ok'))!.dirty, 0);
    });

    test('pas renvoyé tel quel, renvoyé après correction', () async {
      await sync.pushDirty();
      expect(adapter.pushedUuids.last, ['muet']);

      final id = (await dao.findByUuid('date'))!.id!;
      await dao.updateFields(id, {'pickup_date': '2026-11-20 09:00'});
      await sync.pushDirty();
      expect(adapter.pushedUuids.last.toSet(), {'muet', 'date'});
    });

    test('« Renvoyer » lève le refus et le renvoie', () async {
      await dao.resendRefused('role');
      expect((await dao.findByUuid('role'))!.isSyncRefused, isFalse);
      adapter.responder = (_) => _json({
        'mapped': [
          {'uuid': 'role', 'external_id': '3'},
          {'uuid': 'muet', 'external_id': '4'},
        ],
      });
      await sync.pushDirty();
      expect(adapter.pushedUuids.last.toSet(), {'muet', 'role'});
      final s = (await dao.findByUuid('role'))!;
      expect(s.dirty, 0);
      expect(s.isSyncRefused, isFalse);
    });
  });

  group('SyncRefusal', () {
    test('explication selon le code', () {
      expect(
        SyncRefusal.explain('TRANSITION_NOT_ALLOWED'),
        startsWith('Action non autorisée pour votre rôle'),
      );
      expect(
        SyncRefusal.explain('DATE_OUT_OF_WINDOW'),
        startsWith('Date impossible'),
      );
      expect(SyncRefusal.explain('AUTRE'), startsWith('Refusé par le serveur'));
    });

    test('message absent : explication à la place', () {
      final r = SyncRefusal.parseRejected([
        {'uuid': 'x', 'code': 'DATE_OUT_OF_WINDOW'},
        {'code': 'SANS_UUID'},
        'pas un objet',
      ]);
      expect(r.keys, ['x']);
      expect(r['x']!.message, startsWith('Date impossible'));
    });

    test('liste absente : aucun refus', () {
      expect(SyncRefusal.parseRejected(null), isEmpty);
    });
  });
}
