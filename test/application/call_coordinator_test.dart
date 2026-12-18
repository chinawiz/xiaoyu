import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:xiaoyu/application/call_coordinator.dart';
import 'package:xiaoyu/domain/call_ports.dart';
import 'package:xiaoyu/domain/hosted_call.dart';
import 'package:xiaoyu/domain/models.dart';
import 'package:xiaoyu/domain/vidu_platform.dart';
import 'package:xiaoyu/domain/voice_catalog.dart';

const character = Character(
  id: 'character-one',
  name: 'Test',
  persona: 'Test persona',
  avatarId: 'asset-one',
  assetStatus: 'success',
);
const owner = 'account-one';
const rtcFacts = {
  'app_id': 'agora-app',
  'channel_id': 'channel-one',
  'user_id': 'u_test',
  'token': 'rtc-token',
};

/// The creation answer a healthy service sends: join facts, one-time ticket.
CallOpening opening({String? ticket = 'ticket-1', bool repeated = false}) =>
    CallOpening(
      callId: 'srv-call-1',
      status: CallStatuses.prepared,
      rtc: rtcFacts,
      ticket: ticket,
      ticketExpiresAt: DateTime.utc(2026, 1, 1, 12, 1),
      deadlineAt: DateTime.utc(2026, 1, 1, 13),
      createdAt: DateTime.utc(2026, 1, 1, 12),
      repeated: repeated,
    );

CallStatus settledStatus([String reason = 'user_end']) => CallStatus(
  callId: 'srv-call-1',
  characterId: character.id,
  status: CallStatuses.settled,
  createdAt: DateTime.utc(2026, 1, 1, 12),
  endReason: reason,
  billedSeconds: 30,
  deductedSeconds: 30,
  uncoveredSeconds: 0,
);

class FakeGateway implements CallGateway {
  int openedAt = 0, beganAt = 0, _clock = 0;

  /// What `open` was asked: character id and idempotency key, in order.
  final openRequests = <(String, String)>[];
  final openFailures = <Object>[];

  /// While set, `open` waits for it: the service is slow to answer a billable
  /// creation.
  Completer<CallOpening>? gate;
  CallOpening openingAnswer = opening();

  final ticketCalls = <String>[];
  Object? ticketFailure;
  final controlCalls = <(String, String)>[];

  /// The signals `control` hands out, in order. When empty (or exhausted) the
  /// [defaultSignal] is handed out again.
  final controlSignals = <Signaling>[];

  /// The standing answer for `control`, set by the test setup.
  Signaling defaultSignal = _ClosedSignal();
  Object? controlFailure;
  final finishCalls = <String>[];
  final finishFailures = <Object>[];
  CallStatus finishAnswer = settledStatus();
  final statusCalls = <String>[];
  Object? statusFailure;
  CallStatus statusAnswer = settledStatus();

  @override
  Future<CallOpening> open({
    required String characterId,
    required String idempotencyKey,
  }) async {
    openedAt = ++_clock;
    openRequests.add((characterId, idempotencyKey));
    if (openFailures.isNotEmpty) throw openFailures.removeAt(0);
    return gate?.future ?? openingAnswer;
  }

  @override
  Future<CallStatus> status(String callId) async {
    statusCalls.add(callId);
    if (statusFailure case final failure?) throw failure;
    return statusAnswer;
  }

  @override
  Future<CallStatus> finish(String callId) async {
    finishCalls.add(callId);
    if (finishFailures.isNotEmpty) throw finishFailures.removeAt(0);
    return finishAnswer;
  }

  final deleteCalls = <String>[];
  Object? deleteFailure;

  @override
  Future<void> delete(String callId) async {
    deleteCalls.add(callId);
    if (deleteFailure case final failure?) throw failure;
  }

  @override
  Future<CallTicket> renewTicket(String callId) async {
    ticketCalls.add(callId);
    if (ticketFailure case final failure?) {
      ticketFailure = null;
      throw failure;
    }
    return CallTicket(
      ticket: 'ticket-next',
      expiresAt: DateTime.utc(2026, 1, 1, 12, 1),
    );
  }

  @override
  Future<Signaling> control(String callId, String ticket) async {
    controlCalls.add((callId, ticket));
    if (controlFailure case final failure?) {
      controlFailure = null;
      throw failure;
    }
    if (controlSignals.isNotEmpty) return controlSignals.removeAt(0);
    return defaultSignal;
  }

  @override
  Future<CallHistoryPage> history({DateTime? before, int? limit}) async =>
      const CallHistoryPage(calls: [], nextCursor: null);

  @override
  Future<List<CallTranscript>> messages(
    String callId, {
    int? after,
    int? limit,
  }) async => const [];
}

class FakeStore implements CallPersistence {
  final rows = <String, Json>{};
  final texts = <String, Json>{};
  bool unresolved = false;
  @override
  Future<void> begin(
    String id,
    Character c, {
    required String ownerId,
    String? idempotencyKey,
  }) async {
    rows[id] = {
      'phase': 'creating',
      'ownerId': ownerId,
      'idempotencyKey': idempotencyKey,
    };
  }

  @override
  Future<bool> hasUnresolved() async => unresolved;
  @override
  Future<void> update(String id, Json fields) async {
    rows.putIfAbsent(id, Json.new).addAll(fields);
  }

  @override
  Future<void> message(
    String callId,
    String id,
    String speaker,
    String text,
    String delivery,
  ) async {
    texts[id] = {'callId': callId, 'text': text, 'delivery': delivery};
  }
}

class FakeSignal implements Signaling {
  FakeSignal();
  final controller = StreamController<Json>.broadcast(sync: true);
  final sent = <int>[];
  bool closed = false, failSend = false, voiceSuccess = true;

  /// While set, `connect` waits for it, so a test can hold the attach.
  Completer<void>? connectGate;
  @override
  Stream<Json> get events => controller.stream;
  @override
  Future<void> connect() async {
    await connectGate?.future;
  }

  @override
  void send(int type, Json payload) {
    if (failSend && type == 102) throw const AppFailure('network');
    sent.add(type);
    if (type == 97) {
      controller.add({
        'type': 98,
        'payload': {
          'session_update_ack': {'success': voiceSuccess},
        },
      });
    }
  }

  /// The channel dies, the way the service dropping the socket shows up.
  void drop() {
    controller.add({'type': -1});
  }

  @override
  Future<void> close() async {
    closed = true;
  }
}

class FakeRtc implements RtcSession {
  final controller = StreamController<RtcUpdate>.broadcast(sync: true);
  int joins = 0, disposals = 0;
  Json? joinedWith;
  bool firstFrame = true, muted = false, releaseFails = false;
  Completer<void>? releaseGate, playbackGate;
  bool playbackMuted = false, playbackFails = false;
  int playbackChanges = 0;
  @override
  Stream<RtcUpdate> get events => controller.stream;
  @override
  Future<void> join(Json info) async {
    joins++;
    joinedWith = info;
    controller.add(
      RtcUpdate(
        joined: true,
        published: true,
        audioReady: true,
        firstFrame: firstFrame,
      ),
    );
  }

  @override
  Future<void> mute(bool value) async {
    muted = value;
  }

  @override
  Future<void> mutePlayback(bool value) async {
    playbackChanges++;
    await playbackGate?.future;
    if (playbackFails) throw const AppFailure('rtcFailed');
    playbackMuted = value;
  }

  @override
  Future<void> route(String route) async {}
  @override
  Future<void> dispose() async {
    disposals++;
    await releaseGate?.future;
    await controller.close();
    if (releaseFails) throw StateError('release failure');
  }
}

void main() {
  late FakeGateway gateway;
  late FakeStore store;
  late FakeSignal signal;
  late FakeRtc rtc;
  late CallCoordinator call;
  setUp(() {
    gateway = FakeGateway();
    store = FakeStore();
    signal = FakeSignal();
    rtc = FakeRtc();
    gateway.defaultSignal = signal;
    call = CallCoordinator(
      gateway: gateway,
      store: store,
      rtcFactory: () => rtc,
      microphonePermission: () async => true,
      reconnectBudget: const Duration(milliseconds: 300),
    );
  });
  tearDown(() async {
    await call.dispose();
  });

  /// Drives one call to `connected` the way the service brings one up: opening,
  /// control channel, media callbacks, then the backend's `active` event.
  Future<void> reachConnected() async {
    await call.start(character, owner);
    signal.controller.add({
      'from': 'backend',
      'event': 'active',
      'billing_started_at': '2026-01-01T12:00:00Z',
    });
    expect(call.snapshot.phase, CallPhase.connected);
  }

  test('no handshake of ours: the call goes interactive on the service active event', () async {
    await call.start(character, owner);
    // Media arrived but the service has not said `active` yet.
    expect(rtc.joinedWith, {
      'provider': 'agora',
      ...rtcFacts,
    }, reason: 'the join facts are the creation answer, strings and all');
    expect(call.snapshot.phase, CallPhase.joining);
    expect(call.snapshot.interactive, isFalse);
    expect(
      signal.sent,
      isEmpty,
      reason: 'no conn_init, no ack: not ours to send',
    );

    signal.controller.add({
      'from': 'backend',
      'event': 'active',
      'billing_started_at': '2026-01-01T12:00:00Z',
    });
    expect(call.snapshot.phase, CallPhase.connected);
    expect(call.snapshot.interactive, isTrue);
    expect(gateway.openRequests.single.$1, character.id);
    expect(gateway.controlCalls.single, ('srv-call-1', 'ticket-1'));
  });

  test('the idempotency key is on disk before the creation goes out', () async {
    await call.start(character, owner);
    final key = gateway.openRequests.single.$2;
    expect(key, isNotEmpty);
    expect(store.rows.values.single['idempotencyKey'], key);
    expect(gateway.beganAt, lessThan(gateway.openedAt));
    expect(store.rows.values.single['ownerId'], owner);
    expect(store.rows.values.single['serverCallId'], 'srv-call-1');
  });

  test('a repeated creation carries no ticket, so one is minted', () async {
    // A replay (HTTP 200) hands out no ticket; the coordinator must ask for one
    // rather than join with nothing.
    gateway.openingAnswer = opening(ticket: null, repeated: true);
    await reachConnected();
    expect(gateway.ticketCalls, ['srv-call-1']);
    expect(gateway.controlCalls.single, ('srv-call-1', 'ticket-next'));
  });

  test(
    'a lost creation is never retried and leaves the call pending',
    () async {
      gateway.openFailures.add(
        const AppFailure('network', outcomeUnknown: true),
      );
      await call.start(character, owner);
      expect(gateway.openRequests, hasLength(1));
      expect(call.snapshot.phase, CallPhase.pending);
      expect(store.rows.values.single['endConfirmed'], isFalse);
      // The same key would reach the same call, but nothing here sends it again
      // on its own; the unresolved row is what blocks the next attempt.
      store.unresolved = true;
      await call.start(character, owner);
      expect(gateway.openRequests, hasLength(1));
      expect(call.snapshot.error, 'pendingCall');
    },
  );

  test(
    'a refusal by name fails the attempt without touching any call',
    () async {
      gateway.openFailures.add(
        const AppFailure('insufficientQuota', status: 400),
      );
      await call.start(character, owner);
      expect(call.snapshot.phase, CallPhase.failed);
      expect(call.snapshot.error, 'insufficientQuota');
      expect(gateway.finishCalls, isEmpty, reason: 'no call exists to end');
      expect(gateway.controlCalls, isEmpty);
      expect(rtc.joins, 0);
    },
  );

  test(
    'an opening without join facts stays pending and is never repeated',
    () async {
      gateway.openingAnswer = CallOpening(
        callId: 'srv-call-1',
        status: CallStatuses.prepared,
        rtc: {...rtcFacts}..remove('token'),
        ticket: 'ticket-1',
        ticketExpiresAt: DateTime.utc(2026, 1, 1, 12, 1),
        deadlineAt: DateTime.utc(2026, 1, 1, 13),
        createdAt: DateTime.utc(2026, 1, 1, 12),
        repeated: false,
      );
      await call.start(character, owner);
      expect(gateway.openRequests, hasLength(1));
      expect(call.snapshot.phase, CallPhase.pending);
      expect(
        gateway.finishCalls,
        isEmpty,
        reason: 'no addressable call to end',
      );
      expect(rtc.joins, 0);
    },
  );

  test(
    'a cancelled creation records the late call and ends it exactly once',
    () async {
      final gate = Completer<CallOpening>();
      final gated = _GatedGateway(gate, gateway);
      final held = CallCoordinator(
        gateway: gated,
        store: store,
        rtcFactory: () => rtc,
        microphonePermission: () async => true,
        reconnectBudget: const Duration(milliseconds: 300),
      );
      addTearDown(held.dispose);
      final starting = held.start(character, owner);
      await Future<void>.delayed(Duration.zero);
      final ending = held.end();
      gate.complete(opening());
      await Future.wait([starting, ending]);
      expect(gated.requests, hasLength(1), reason: 'the POST went out once');
      expect(store.rows.values.single['serverCallId'], 'srv-call-1');
      expect(gateway.finishCalls, ['srv-call-1']);
      expect(
        gateway.controlCalls,
        isEmpty,
        reason: 'no channel was ever joined',
      );
      expect(rtc.joins, 0);
      expect(held.snapshot.phase, CallPhase.ended);
    },
  );

  test('the service ending names the reason and settles the row', () async {
    await reachConnected();
    gateway.finishAnswer = settledStatus('quota_exhausted');
    signal.controller.add({
      'from': 'backend',
      'event': 'ending',
      'reason': 'quota_exhausted',
    });
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(call.snapshot.phase, CallPhase.ended);
    expect(call.snapshot.endReason, 'quota_exhausted');
    final row = store.rows.values.single;
    expect(row['endReason'], 'quota_exhausted');
    expect(row['endConfirmed'], isTrue);
    expect(row['billedSeconds'], 30);
    expect(row['deductedSeconds'], 30);
    expect(row['uncoveredSeconds'], 0);
    expect(rtc.disposals, 1);
    expect(signal.closed, isTrue);
    expect(gateway.finishCalls, ['srv-call-1']);
  });

  test('a platform force end ends locally with the service word', () async {
    await reachConnected();
    gateway.finishAnswer = CallStatus(
      callId: 'srv-call-1',
      characterId: character.id,
      status: CallStatuses.ending,
      createdAt: DateTime.utc(2026),
      endReason: null,
      billedSeconds: null,
      deductedSeconds: 60,
      uncoveredSeconds: 0,
    );
    signal.controller.add({'type': 6});
    await Future<void>.delayed(const Duration(milliseconds: 10));
    // The service answered the end: past the point of return, settlement to
    // follow. Its own reason has not been spoken yet, so the attempt's stands.
    expect(call.snapshot.phase, CallPhase.ended);
    expect(store.rows.values.single['endReason'], 'platform_end');
    expect(store.rows.values.single['endConfirmed'], isTrue);
    expect(store.rows.values.single['serverStatus'], 'ending');
    expect(store.rows.values.single['billedSeconds'], isNull);
  });

  test(
    'a dropped channel reconnects once on a fresh ticket, same media',
    () async {
      await reachConnected();
      final second = FakeSignal();
      gateway.controlSignals.add(second);
      signal.drop();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(gateway.ticketCalls, ['srv-call-1']);
      expect(gateway.controlCalls, hasLength(2));
      expect(gateway.controlCalls.last.$2, 'ticket-next');
      expect(signal.closed, isTrue, reason: 'the dead channel is let go');
      expect(rtc.joins, 1, reason: 'the media never left the room');
      expect(call.snapshot.phase, CallPhase.connected);

      // The stale channel's late events no longer reach the attempt.
      signal.controller.add({
        'from': 'backend',
        'event': 'ending',
        'reason': 'client_lost',
      });
      await Future<void>.delayed(Duration.zero);
      expect(call.snapshot.phase, CallPhase.connected);

      // The new channel's events do.
      second.controller.add({
        'from': 'backend',
        'event': 'ending',
        'reason': 'user_end',
      });
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(call.snapshot.phase, CallPhase.ended);
      expect(second.closed, isTrue);
    },
  );

  test('a reconnect refused as ended adopts the service record', () async {
    await reachConnected();
    gateway
      ..ticketFailure = const AppFailure('callEnded', status: 409)
      ..finishAnswer = settledStatus('client_lost');
    signal.drop();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(call.snapshot.phase, CallPhase.ended);
    final row = store.rows.values.single;
    expect(row['endReason'], 'client_lost', reason: 'the service has spoken');
    expect(row['endConfirmed'], isTrue);
    expect(rtc.disposals, 1);
  });

  test('a reconnect that cannot attach ends and settles the call', () async {
    await reachConnected();
    gateway.controlFailure = const AppFailure('network');
    gateway.finishAnswer = CallStatus(
      callId: 'srv-call-1',
      characterId: character.id,
      status: CallStatuses.active,
      createdAt: DateTime.utc(2026),
      endReason: null,
      billedSeconds: null,
      deductedSeconds: 60,
      uncoveredSeconds: 0,
    );
    signal.drop();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(call.snapshot.error, 'connectionLost');
    expect(call.snapshot.phase, CallPhase.pending);
    expect(gateway.finishCalls, [
      'srv-call-1',
    ], reason: 'the server must settle');
    expect(rtc.disposals, 1);
    expect(store.rows.values.single['endConfirmed'], isFalse);
  });

  test('a reconnect that runs past the budget gives up and settles', () async {
    await reachConnected();
    final stuck = FakeSignal()..connectGate = Completer<void>();
    gateway.controlSignals.add(stuck);
    signal.drop();
    await Future<void>.delayed(const Duration(milliseconds: 500));
    expect(call.snapshot.error, 'connectionLost');
    expect(call.snapshot.phase, CallPhase.ended);
    expect(gateway.finishCalls, ['srv-call-1']);
    expect(stuck.closed, isTrue, reason: 'the late attach is let go');
    expect(rtc.disposals, 1);
    stuck.connectGate!.complete();
  });

  test(
    'Doubao text chat and voice changes follow the platform switches',
    () async {
      const voice = 'zh_female_vv_uranus_bigtts';
      await call.start(
        character.copyWith(voiceProvider: VoiceProvider.doubao, voice: voice),
        owner,
      );
      signal.controller.add({
        'from': 'backend',
        'event': 'active',
        'billing_started_at': '2026-01-01T12:00:00Z',
      });
      expect(call.snapshot.interactive, isTrue);
      final before = signal.sent.toList();
      await expectLater(
        call.sendText('Hello'),
        throwsA(
          isA<AppFailure>().having(
            (e) => e.code,
            'code',
            'textChatUnsupported',
          ),
        ),
      );
      await expectLater(
        call.changeVoice(voice),
        throwsA(
          isA<AppFailure>().having(
            (e) => e.code,
            'code',
            'voiceChangeUnsupported',
          ),
        ),
      );
      expect(signal.sent, before);
      expect(store.texts, isEmpty);
      call.sendAction('Wave');
      expect(signal.sent.last, 101);
    },
  );

  test(
    'the global Doubao accepts text dialogue and still refuses voice changes',
    () async {
      final gateway = FakeGateway();
      final store = FakeStore();
      final signal = FakeSignal();
      final rtc = FakeRtc();
      gateway.defaultSignal = signal;
      final call = CallCoordinator(
        gateway: gateway,
        store: store,
        rtcFactory: () => rtc,
        microphonePermission: () async => true,
        platform: ViduPlatform.intl,
        reconnectBudget: const Duration(milliseconds: 300),
      );
      addTearDown(call.dispose);
      const voice = 'en_male_adam-imitation_uranus_bigtts';
      await call.start(
        character.copyWith(voiceProvider: VoiceProvider.doubao, voice: voice),
        owner,
      );
      signal.controller.add({
        'from': 'backend',
        'event': 'active',
        'billing_started_at': '2026-01-01T12:00:00Z',
      });
      expect(call.snapshot.interactive, isTrue);
      await call.sendText('Hello');
      expect(signal.sent.last, 102);
      expect(store.texts.values.single['delivery'], 'sent');
      await expectLater(
        call.changeVoice(voice),
        throwsA(
          isA<AppFailure>().having(
            (e) => e.code,
            'code',
            'voiceChangeUnsupported',
          ),
        ),
      );
      expect(call.snapshot.voice, voice);
    },
  );

  test(
    'wrong-provider voices are rejected before the paid creation or an update',
    () async {
      await call.start(
        character.copyWith(voice: 'zh_female_vv_uranus_bigtts'),
        owner,
      );
      expect(gateway.openRequests, isEmpty);
      expect(call.snapshot.error, 'voiceInvalid');
      expect(call.snapshot.phase, CallPhase.failed);
      await call.start(character, owner);
      signal.controller.add({
        'from': 'backend',
        'event': 'active',
        'billing_started_at': '2026-01-01T12:00:00Z',
      });
      expect(gateway.openRequests, hasLength(1));
      final before = signal.sent.toList();
      await expectLater(
        call.changeVoice('zh_female_vv_uranus_bigtts'),
        throwsA(isA<AppFailure>()),
      );
      expect(signal.sent, before);
      expect(call.snapshot.voice, character.voice);
    },
  );

  test(
    'playback mute is independent of microphone and preserves readiness',
    () async {
      await reachConnected();
      await call.togglePlayback();
      expect(rtc.playbackMuted, isTrue);
      expect(call.snapshot.playbackMuted, isTrue);
      expect(call.snapshot.muted, isFalse);
      expect(call.snapshot.audioReady, isTrue);
      expect(call.snapshot.interactive, isTrue);
      await call.mute();
      await call.togglePlayback();
      expect(call.snapshot.playbackMuted, isFalse);
      expect(call.snapshot.muted, isTrue);
      expect(rtc.muted, isTrue);
    },
  );

  test('playback failure leaves state unchanged and permits retry', () async {
    await reachConnected();
    rtc.playbackFails = true;
    await expectLater(call.togglePlayback(), throwsA(isA<AppFailure>()));
    expect(call.snapshot.playbackMuted, isFalse);
    rtc.playbackFails = false;
    await call.togglePlayback();
    expect(call.snapshot.playbackMuted, isTrue);
  });

  test('deduplicates playback taps and ignores result after ending', () async {
    await reachConnected();
    rtc.playbackGate = Completer<void>();
    final toggling = call.togglePlayback();
    await call.togglePlayback();
    expect(rtc.playbackChanges, 1);
    expect(call.snapshot.playbackMuted, isFalse);
    await call.end();
    rtc.playbackGate!.complete();
    await toggling;
    expect(call.snapshot.playbackMuted, isFalse);
    expect(call.snapshot.phase, CallPhase.ended);
  });

  test('repeated start shares one creation and one RTC room', () async {
    final gated = _GatedGateway(
      Completer<CallOpening>()..complete(opening()),
      gateway,
    );
    final held = CallCoordinator(
      gateway: gated,
      store: store,
      rtcFactory: () => rtc,
      microphonePermission: () async => true,
      reconnectBudget: const Duration(milliseconds: 300),
    );
    addTearDown(held.dispose);
    final first = held.start(character, owner);
    final duplicate = held.start(character, owner);
    expect(identical(first, duplicate), isTrue);
    await first;
    signal.controller.add({
      'from': 'backend',
      'event': 'active',
      'billing_started_at': '2026-01-01T12:00:00Z',
    });
    expect(rtc.joins, 1);
    expect(held.snapshot.phase, CallPhase.connected);
  });

  test('pending previous calls block creation', () async {
    store.unresolved = true;
    await call.start(character, owner);
    expect(gateway.openRequests, isEmpty);
    expect(call.snapshot.error, 'pendingCall');
  });

  test(
    'missing microphone permission never reaches the paid creation',
    () async {
      await call.dispose();
      call = CallCoordinator(
        gateway: gateway,
        store: store,
        rtcFactory: () => rtc,
        microphonePermission: () async => false,
        reconnectBudget: const Duration(milliseconds: 300),
      );
      await call.start(character, owner);
      expect(gateway.openRequests, isEmpty);
      expect(call.snapshot.error, 'microphoneDenied');
      expect(call.snapshot.phase, CallPhase.failed);
    },
  );

  test(
    'new calls remain blocked until the old native engine is released',
    () async {
      await reachConnected();
      rtc.releaseGate = Completer<void>();
      final ending = call.end();
      await Future<void>.delayed(Duration.zero);
      expect(call.snapshot.phase, CallPhase.ending);
      await call.start(character, owner);
      expect(gateway.openRequests, hasLength(1));
      rtc.releaseGate!.complete();
      await ending;
      expect(call.snapshot.phase, CallPhase.ended);
    },
  );

  test(
    'a failed finish never confirms the ending and keeps local cleanup',
    () async {
      await reachConnected();
      gateway.finishFailures.add(const AppFailure('forbidden'));
      final first = call.end(), second = call.end();
      await Future.wait([first, second]);
      expect(call.snapshot.phase, CallPhase.pending);
      expect(store.rows.values.single['endConfirmed'], isFalse);
      expect(rtc.muted, isTrue);
      expect(rtc.disposals, 1);
      expect(signal.sent.where((t) => t == 5).length, 1);
      expect(gateway.finishCalls, hasLength(1));
    },
  );

  test('text and action use separate signals, without a fabricated success receipt', () async {
    await reachConnected();
    await call.sendText('Hello');
    call.sendAction('Wave');
    expect(signal.sent, containsAllInOrder([102, 101]));
    expect(store.texts.values.single['delivery'], 'sent');
    expect(() => call.sendAction('Wave'), throwsA(isA<AppFailure>()));
    await call.changeVoice('Cherry');
    expect(call.snapshot.voice, 'Cherry');
  });

  test('observed transcripts upsert, controls and delivery failure remain explicit', () async {
    expect(() => call.interrupt(), throwsA(isA<AppFailure>()));
    await reachConnected();
    signal.controller.add({
      'type': 10,
      'payload': {
        'message': {'msg_id': 'one', 'content': 'partial'},
      },
    });
    signal.controller.add({
      'type': 10,
      'payload': {'msg_id': 'one', 'text': 'final'},
    });
    expect(store.texts.values.single['text'], 'final');
    expect(store.texts.values.single['delivery'], 'observed');
    await call.mute();
    expect(call.snapshot.muted, isTrue);
    await call.setRoute('earpiece');
    call.interrupt();
    expect(signal.sent, contains(7));
    await expectLater(call.sendText(''), throwsA(isA<AppFailure>()));
    expect(() => call.sendAction(''), throwsA(isA<AppFailure>()));
    signal.failSend = true;
    await expectLater(call.sendText('hello'), throwsA(isA<AppFailure>()));
    expect(store.texts.values.last['delivery'], 'unknown');
    signal.voiceSuccess = false;
    await expectLater(call.changeVoice('Cherry'), throwsA(isA<AppFailure>()));
    expect(call.snapshot.voice, isNot('Cherry'));
    signal.controller.add({'type': 103});
    expect(call.snapshot.error, 'commandRejected');
    // The backend's own rejections read the same way.
    signal.controller.add({
      'from': 'backend',
      'event': 'rejected',
      'reason': 'frameNotAllowed',
    });
    expect(call.snapshot.error, 'commandRejected');
  });

  test(
    'backend rejections name their reason; sensitive words get their own word',
    () async {
      await reachConnected();
      // SAFE-02: the service filters message content and answers with the
      // reason it rejected the command for.
      signal.controller.add({
        'from': 'backend',
        'event': 'rejected',
        'reason': 'sensitiveWord',
      });
      expect(call.snapshot.error, 'sensitiveWord');
      expect(call.snapshot.phase, CallPhase.connected);
      // A frame without a reason keeps the generic fallback.
      signal.controller.add({'from': 'backend', 'event': 'rejected'});
      expect(call.snapshot.error, 'commandRejected');
    },
  );

  test(
    'RTC failure releases resources while billing remains pending',
    () async {
      await reachConnected();
      gateway.finishAnswer = CallStatus(
        callId: 'srv-call-1',
        characterId: character.id,
        status: CallStatuses.active,
        createdAt: DateTime.utc(2026),
        endReason: null,
        billedSeconds: null,
        deductedSeconds: 60,
        uncoveredSeconds: 0,
      );
      rtc.controller.add(const RtcUpdate(failure: 'audioInterrupted'));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(call.snapshot.phase, CallPhase.pending);
      expect(store.rows.values.single['endReason'], 'rtc_failure');
      expect(store.rows.values.single['endConfirmed'], isFalse);
    },
  );

  test('release failure does not skip the service settlement', () async {
    await reachConnected();
    rtc.releaseFails = true;
    await call.end('app_background');
    expect(call.snapshot.phase, CallPhase.ended);
    expect(call.snapshot.error, 'rtcFailed');
    expect(
      store.rows.values.single['endReason'],
      'user_end',
      reason: 'the service word wins once it has spoken',
    );
    expect(store.rows.values.single['billedSeconds'], 30);
    await call.start(character, owner);
    expect(gateway.openRequests, hasLength(1));
    expect(call.snapshot.error, 'rtcFailed');
    expect(call.snapshot.phase, CallPhase.failed);
  });

  test('reconciliation reads one call and records the settlement', () async {
    gateway.statusAnswer = settledStatus('max_duration');
    gateway.statusAnswer = CallStatus(
      callId: 'srv-call-1',
      characterId: character.id,
      status: CallStatuses.settled,
      createdAt: DateTime.utc(2026),
      endReason: 'max_duration',
      billedSeconds: 3600,
      deductedSeconds: 3500,
      uncoveredSeconds: 100,
      deadlineAt: DateTime.utc(2026, 1, 1, 13),
    );
    final finished = await call.reconcile('local-row', 'srv-call-1');
    expect(finished, isTrue);
    final row = store.rows['local-row']!;
    expect(row['serverStatus'], 'settled');
    expect(row['endReason'], 'max_duration');
    expect(row['billedSeconds'], 3600);
    expect(row['deductedSeconds'], 3500);
    expect(row['uncoveredSeconds'], 100);
    expect(row['endConfirmed'], isTrue);
    expect(row['phase'], 'ended');
  });

  test(
    'an open call reads as not finished and keeps its row pending',
    () async {
      gateway.statusAnswer = CallStatus(
        callId: 'srv-call-2',
        characterId: character.id,
        status: CallStatuses.active,
        createdAt: DateTime.utc(2026),
        endReason: null,
        billedSeconds: null,
        deductedSeconds: 60,
        uncoveredSeconds: 0,
      );
      final finished = await call.reconcile('local-row', 'srv-call-2');
      expect(finished, isFalse);
      expect(store.rows['local-row']!['endConfirmed'], isFalse);
      expect(store.rows['local-row']!['phase'], isNot('ended'));
    },
  );

  testWidgets(
    'the session is the service\'s to end: no client clock makes a limit',
    (tester) async {
      final api = FakeGateway();
      final store = FakeStore();
      final signal = FakeSignal();
      final rtc = FakeRtc();
      api.defaultSignal = signal;
      final call = CallCoordinator(
        gateway: api,
        store: store,
        rtcFactory: () => rtc,
        microphonePermission: () async => true,
        reconnectBudget: const Duration(milliseconds: 300),
      );
      addTearDown(call.dispose);
      await call.start(character, owner);
      signal.controller.add({
        'from': 'backend',
        'event': 'active',
        'billing_started_at': '2026-01-01T12:00:00Z',
      });
      await tester.pump(const Duration(minutes: 10));
      expect(call.snapshot.phase, CallPhase.connected);
      expect(rtc.disposals, 0);
      expect(signal.sent, isNot(contains(5)));

      // Advancing the client clock does not synthesize a service time limit.
      await tester.pump(const Duration(minutes: 110));
      expect(call.snapshot.phase, CallPhase.connected);
      expect(api.openRequests, hasLength(1));
      expect(rtc.disposals, 0);

      signal.controller.add({
        'from': 'backend',
        'event': 'ending',
        'reason': 'max_duration',
      });
      // The service's own record carries the same reason once it has spoken.
      api.finishAnswer = settledStatus('max_duration');
      for (var step = 0; step < 10 && call.snapshot.active; step++) {
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pump();
      }
      expect(call.snapshot.phase, CallPhase.ended);
      expect(store.rows.values.single['endReason'], 'max_duration');
      expect(store.rows.values.single['endConfirmed'], isTrue);
      expect(rtc.disposals, 1);
      expect(signal.closed, isTrue);
      expect(api.finishCalls, ['srv-call-1']);
      await tester.pump(const Duration(hours: 1));
      expect(rtc.disposals, 1);
      expect(api.openRequests, hasLength(1));
    },
  );

  testWidgets(
    'a preparation that never finishes is ended once and its call settled',
    (tester) async {
      final gate = Completer<CallOpening>();
      final gated = _GatedGateway(gate, gateway);
      final call = CallCoordinator(
        gateway: gated,
        store: store,
        rtcFactory: () => rtc,
        microphonePermission: () async => true,
        preparationTimeout: const Duration(milliseconds: 50),
        reconnectBudget: const Duration(milliseconds: 300),
      );
      addTearDown(call.dispose);
      final starting = call.start(character, owner);
      await tester.pump(const Duration(milliseconds: 200));
      expect(call.snapshot.error, 'prepareTimeout');
      gate.complete(opening());
      await starting;
      expect(gated.requests, hasLength(1), reason: 'never repeated');
      expect(store.rows.values.single['serverCallId'], 'srv-call-1');
      expect(gateway.finishCalls, ['srv-call-1']);
      expect(rtc.joins, 0);
      expect(call.snapshot.phase, CallPhase.ended);
    },
  );
}

/// A signaling that is closed at birth: the placeholder before a test installs
/// its own standing answer, and a canary that fails loudly if ever used.
class _ClosedSignal implements Signaling {
  @override
  Stream<Json> get events => throw UnimplementedError('no signal installed');
  @override
  Future<void> connect() => throw UnimplementedError('no signal installed');
  @override
  void send(int type, Json payload) =>
      throw UnimplementedError('no signal installed');
  @override
  Future<void> close() async {}
}

/// A gateway whose `open` waits for [gate], standing in for the service being
/// slow to answer a billable creation.
class _GatedGateway implements CallGateway {
  _GatedGateway(this.gate, this.fallback);
  final Completer<CallOpening> gate;
  final FakeGateway fallback;
  final requests = <(String, String)>[];
  @override
  Future<CallOpening> open({
    required String characterId,
    required String idempotencyKey,
  }) async {
    requests.add((characterId, idempotencyKey));
    return gate.future;
  }

  @override
  Future<CallStatus> status(String callId) => fallback.status(callId);
  @override
  Future<CallStatus> finish(String callId) => fallback.finish(callId);
  @override
  Future<void> delete(String callId) => fallback.delete(callId);
  @override
  Future<CallTicket> renewTicket(String callId) => fallback.renewTicket(callId);
  @override
  Future<Signaling> control(String callId, String ticket) =>
      fallback.control(callId, ticket);
  @override
  Future<CallHistoryPage> history({DateTime? before, int? limit}) =>
      fallback.history(before: before, limit: limit);
  @override
  Future<List<CallTranscript>> messages(
    String callId, {
    int? after,
    int? limit,
  }) => fallback.messages(callId, after: after, limit: limit);
}
