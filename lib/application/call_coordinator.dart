import 'dart:async';

import 'package:uuid/uuid.dart';

import '../domain/call_ports.dart';
import '../domain/hosted_call.dart';
import '../domain/models.dart';
import '../domain/vidu_platform.dart';
import '../domain/voice_catalog.dart';

/// One attempt at one call, from the tap to the last release. The service mints
/// the call's id; the idempotency key is this attempt's own and travels with the
/// creation request, so a lost answer can be shown again without a second call
/// being made (CALL-15).
class _Attempt {
  _Attempt(this.character, this.ownerId);
  final String id = const Uuid().v4();
  final String idempotencyKey = const Uuid().v4();
  final Character character;

  /// The account the local row belongs to (the hosted calls' owner).
  final String ownerId;
  bool cancelled = false,
      creating = false,
      knownFailure = false,
      preparing = true;
  String reason = 'user_end';
  String? serverCallId;
  Json rtc = const {};
  Signaling? signal;
  RtcSession? rtcSession;
  StreamSubscription<Json>? signals;
  StreamSubscription<RtcUpdate>? media;
  Completer<void>? voiceAck;
  bool voiceUnknown = false, playbackUpdating = false, reconnecting = false;
  Timer? preparationTimer;
  final clock = Stopwatch();
  Future<void>? finishing;
}

/// Runs one hosted call: creates it on the service (never twice), joins the
/// control channel and the media, and releases everything in the opposite
/// order. The service performs the platform handshake itself, so there is no
/// client `conn_init` here — the attempt's part starts when its frames arrive.
class CallCoordinator {
  CallCoordinator({
    required this.gateway,
    required this.store,
    required this.rtcFactory,
    required this.microphonePermission,
    ViduPlatform? platform,
    this.preparationTimeout = const Duration(seconds: 45),
    this.reconnectBudget = const Duration(seconds: 12),
  }) : platform = platform ?? buildPlatform;

  /// The hosted call chain: creation, tickets, the control channel, detail.
  final CallGateway gateway;
  final CallPersistence store;
  final RtcSession Function() rtcFactory;
  final Future<bool> Function() microphonePermission;
  final ViduPlatform platform;

  /// How long the whole preparation may take: creation, control channel and
  /// first media frame. The service hangs a call nobody joined up after 30
  /// seconds (END-04); this stays above that so the attempt's own guard never
  /// races the service's — and below it a call whose media never came is ended
  /// and settled rather than left open.
  final Duration preparationTimeout;

  /// How long one ticket reconnect may take. The service waits fifteen seconds
  /// for the app to come back (CALL-19); a budget inside that leaves time to
  /// end locally before the service would end it as `client_lost`.
  final Duration reconnectBudget;

  final _changes = StreamController<CallSnapshot>.broadcast();
  CallSnapshot snapshot = const CallSnapshot();
  Stream<CallSnapshot> get changes => _changes.stream;
  _Attempt? _attempt;
  Future<void>? _starting;
  bool _releaseUncertain = false;
  DateTime? _lastAction;
  Duration get elapsed => _attempt?.clock.elapsed ?? Duration.zero;
  RtcSession? get rtc => _attempt?.rtcSession;
  void _emit(CallSnapshot state) {
    snapshot = state;
    _changes.add(state);
  }

  Future<void> start(Character character, String ownerId) {
    if (_releaseUncertain) {
      _emit(snapshot.copyWith(phase: CallPhase.failed, error: 'rtcFailed'));
      return Future.value();
    }
    if (snapshot.active) return _starting ?? Future.value();
    final a = _Attempt(character, ownerId);
    _attempt = a;
    _lastAction = null;
    _emit(
      CallSnapshot(
        phase: CallPhase.creating,
        callId: a.id,
        character: character,
        voice: character.voice,
      ),
    );
    return _starting = _prepare(a);
  }

  Future<void> _prepare(_Attempt a) async {
    var persisted = false;
    try {
      // Everything checkable on the device is checked before the service is
      // asked for a billable call.
      validateCharacterDetails(a.character, platform: platform);
      if (!a.character.ready) throw const AppFailure('characterIncomplete');
      if (await store.hasUnresolved()) throw const AppFailure('pendingCall');
      if (!await microphonePermission()) {
        throw const AppFailure('microphoneDenied');
      }
      if (a.cancelled) {
        _emit(snapshot.copyWith(phase: CallPhase.ended));
        return;
      }
      // The idempotency key is on disk before the request leaves: a creation
      // whose answer never arrived is presented again under the same key, or
      // not at all.
      await store.begin(
        a.id,
        a.character,
        ownerId: a.ownerId,
        idempotencyKey: a.idempotencyKey,
      );
      persisted = true;
      if (a.cancelled) {
        a.knownFailure = true;
        await _finish(a);
        return;
      }
      a.preparationTimer = Timer(preparationTimeout, () {
        a.cancelled = true;
        a.reason = 'prepare_timeout';
        _emit(
          snapshot.copyWith(
            phase: CallPhase.ending,
            error: 'prepareTimeout',
            endReason: a.reason,
          ),
        );
        if (!a.preparing) unawaited(_finish(a));
      });
      a.creating = true;
      // One POST, never repeated and never cancelled: creating is billable, and
      // its late answer is owned here.
      final opening = await gateway.open(
        characterId: a.character.id,
        idempotencyKey: a.idempotencyKey,
      );
      a.creating = false;
      a.serverCallId = _usable(opening);
      // The contract's RTC facts are Agora's; the engine expects the provider
      // named the way the join knows it.
      a.rtc = {'provider': 'agora', ...opening.rtc};
      await store.update(a.id, {
        'serverCallId': a.serverCallId,
        'serverStatus': opening.status,
        'phase': 'initializing',
      });
      _emit(
        snapshot.copyWith(
          serverCallId: a.serverCallId,
          phase: a.cancelled ? CallPhase.ending : CallPhase.initializing,
        ),
      );
      if (a.cancelled) {
        await _finish(a);
        return;
      }
      // A fresh creation carries its one-time ticket; a repeated submission of
      // the same key (HTTP 200) does not, so one is minted for the replayed
      // call before joining.
      final ticket =
          opening.ticket ?? (await gateway.renewTicket(a.serverCallId!)).ticket;
      await _attach(a, ticket);
      if (a.cancelled) {
        await _finish(a);
        return;
      }
      final now = DateTime.now().toUtc();
      await store.update(a.id, {'phase': 'joining', 'readyAt': now});
      if (a.cancelled) {
        await _finish(a);
        return;
      }
      _emit(snapshot.copyWith(phase: CallPhase.joining, readyAt: now));
      final rtcSession = a.rtcSession = rtcFactory();
      a.media = rtcSession.events.listen((event) => _onRtc(a, event));
      await rtcSession.join(a.rtc);
      if (a.cancelled) await _finish(a);
    } on Object catch (e) {
      a.creating = false;
      final failure = e is AppFailure
          ? e
          : const AppFailure('connectionFailed', outcomeUnknown: true);
      // A refusal the service named means no call of ours exists: the attempt
      // failed for good. Anything else — a timeout, an unreadable answer, a
      // call whose join facts never arrived — may have left one behind, and a
      // second creation must not run ahead of finding out.
      a.knownFailure = a.serverCallId == null && !failure.outcomeUnknown;
      if (_attempt == a) _emit(snapshot.copyWith(error: failure.code));
      if (persisted) {
        await _finish(a);
      } else {
        _emit(snapshot.copyWith(phase: CallPhase.failed));
      }
    } finally {
      a.preparing = false;
    }
  }

  /// The join facts a creation must carry before media can be joined: the
  /// call's own id and all four RTC strings. Anything less is an answer whose
  /// outcome stays unknown — a call may exist that nobody can join.
  String _usable(CallOpening opening) {
    if (opening.callId.isEmpty) {
      throw const AppFailure('protocol', outcomeUnknown: true);
    }
    for (final key in ['app_id', 'channel_id', 'user_id', 'token']) {
      final value = opening.rtc[key];
      if (value is! String || value.isEmpty) {
        throw const AppFailure('protocol', outcomeUnknown: true);
      }
    }
    return opening.callId;
  }

  /// Listens to a control channel and opens it. The subscription is bound
  /// before the socket so no early frame is lost, and is unbound again if the
  /// opening fails, so a late socket belongs to nobody.
  Future<void> _attach(_Attempt a, String ticket, {Duration? budget}) async {
    final signal = await gateway.control(a.serverCallId!, ticket);
    final subscription = signal.events.listen((event) => _onSignal(a, event));
    try {
      if (budget == null) {
        await signal.connect();
      } else {
        await signal.connect().timeout(budget);
      }
    } on Object {
      await subscription.cancel();
      unawaited(_quietly(() => signal.close()));
      rethrow;
    }
    a.signals = subscription;
    a.signal = signal;
  }

  void _onSignal(_Attempt a, Json event) {
    if (_attempt != a || a.finishing != null) return;
    // The backend's own events come first (DESIGN §7.2): they carry `from`
    // instead of a frame type, and the app is told to tell them apart first.
    if (event['from'] == 'backend') {
      switch (event['event']) {
        case 'active':
          // Billing has started; the channel is ready for the app's commands.
          a.preparationTimer?.cancel();
          if (!a.clock.isRunning) a.clock.start();
          if (snapshot.controlReady != true) {
            _emit(snapshot.copyWith(controlReady: true));
          }
          _advance(a);
        case 'ending':
          _endByService(a, '${event['reason'] ?? 'platform_end'}');
        case 'rejected':
          // The service says why a command was refused; a sensitive word is
          // named as its own reason so the send line can say what happened
          // (SAFE-02). Anything unnamed keeps the generic refusal.
          _emit(
            snapshot.copyWith(
              error: event['reason'] == 'sensitiveWord'
                  ? 'sensitiveWord'
                  : 'commandRejected',
            ),
          );
      }
      return;
    }
    switch (event['type']) {
      case 6:
        // The platform forced the end; the service's own `ending` event with
        // its reason rides separately.
        _endByService(a, 'platform_end');
      case 5:
        // The platform hung the media session up. The service settles the call
        // either way; this attempt stops locally and reconciles.
        _endByService(a, 'platform_end');
      case -1:
        unawaited(_reconnect(a));
      case 98:
        final ack = event['payload'] is Map
            ? jsonObject(event['payload'])['session_update_ack']
            : null;
        if (ack is Map && a.voiceAck?.isCompleted == false) {
          if (jsonObject(ack)['success'] == true) {
            a.voiceAck!.complete();
          } else {
            a.voiceAck!.completeError(const AppFailure('voiceChangeFailed'));
          }
        }
      case 9 || 10:
        // Preserve observed frames; the service records its own authoritative
        // transcript, the local one keeps the live view complete.
        final payload = event['payload'] is Map
            ? jsonObject(event['payload'])
            : <String, dynamic>{};
        final bodies = [
          payload,
          ...payload.values.whereType<Map<String, dynamic>>().map(jsonObject),
        ];
        for (final body in bodies) {
          final content = body['content'] ?? body['text'];
          if (content is String && content.isNotEmpty) {
            final speaker = event['type'] == 9 ? 'user' : 'assistant';
            final remoteId = body['msg_id'] ?? body['message_id'];
            final id = remoteId == null
                ? const Uuid().v4()
                : '${a.id}:$speaker:$remoteId';
            unawaited(store.message(a.id, id, speaker, content, 'observed'));
            break;
          }
        }
      case 103:
        _emit(snapshot.copyWith(error: 'commandRejected'));
    }
  }

  /// The service ended the call for its own reasons. The reason word is one of
  /// END-01..10 and goes to the row and the screen as it was named; the
  /// localized words live with the interface.
  void _endByService(_Attempt a, String reason) {
    a.cancelled = true;
    a.reason = reason;
    _emit(snapshot.copyWith(phase: CallPhase.ending, endReason: reason));
    if (!a.preparing) unawaited(_finish(a));
  }

  /// The control channel dropped mid-call. Inside the service's fifteen-second
  /// window (CALL-19) one fresh ticket buys a new channel on the same call —
  /// the RTC media never left. Anything slower loses the race to the service's
  /// `client_lost` watchdog, and this attempt ends and reconciles instead.
  Future<void> _reconnect(_Attempt a) async {
    if (_attempt != a || a.cancelled || a.finishing != null) return;
    if (a.reconnecting || a.serverCallId == null) {
      // Nothing to rejoin with, or one is already under way: drop this signal
      // and let the running attempt decide.
      return;
    }
    a.reconnecting = true;
    // The dead channel is unbound before anything else: its events must never
    // reach this attempt again, whoever wins the race.
    await a.signals?.cancel();
    a.signals = null;
    final stale = a.signal;
    a.signal = null;
    if (stale != null) unawaited(_quietly(stale.close));
    try {
      await _reattach(a).timeout(reconnectBudget);
      a.reconnecting = false;
      // Billing never stopped; the new channel simply picked up where the old
      // one left off.
      if (!a.clock.isRunning && snapshot.controlReady) a.clock.start();
      _emit(snapshot.copyWith(controlReady: true));
    } on Object catch (failure) {
      a.reconnecting = false;
      if (a.cancelled || a.finishing != null || _attempt != a) return;
      if (failure is AppFailure && failure.code == 'callEnded') {
        // The service ended the call while the channel was down: its word is
        // the ending, and the ordinary finish reads the settlement back.
        a.cancelled = true;
        a.reason = 'connection_interrupted';
        unawaited(_finish(a));
        return;
      }
      a.reason = 'connection_lost';
      _emit(
        snapshot.copyWith(
          error: 'connectionLost',
          phase: CallPhase.ending,
          endReason: a.reason,
        ),
      );
      unawaited(_finish(a));
    }
  }

  Future<void> _reattach(_Attempt a) async {
    final ticket = await gateway.renewTicket(a.serverCallId!);
    await _attach(a, ticket.ticket, budget: reconnectBudget);
  }

  void _onRtc(_Attempt a, RtcUpdate event) {
    if (_attempt != a || a.cancelled || a.finishing != null) return;
    if (event.failure != null) {
      _emit(snapshot.copyWith(error: event.failure));
      a.reason = 'rtc_failure';
      a.cancelled = true;
      if (!a.preparing) unawaited(_finish(a));
      return;
    }
    _emit(
      snapshot.copyWith(
        joined: event.joined,
        published: event.published,
        audioReady: event.audioReady,
        firstFrame: event.firstFrame,
        video: event.video,
        route: event.route,
      ),
    );
    _advance(a);
  }

  /// Moves the call to `connected` the moment both halves are proven: the
  /// service's channel active and every media callback in. Whichever arrives
  /// last triggers it, so no arrival order is special.
  void _advance(_Attempt a) {
    final state = snapshot;
    if (state.phase == CallPhase.connected) return;
    if (state.controlReady &&
        state.joined &&
        state.published &&
        state.audioReady &&
        state.firstFrame) {
      a.preparationTimer?.cancel();
      _emit(state.copyWith(phase: CallPhase.connected));
      unawaited(store.update(a.id, {'phase': 'connected'}));
    }
  }

  Future<void> end([String reason = 'user_end']) {
    final a = _attempt;
    if (a == null || !snapshot.active) return Future.value();
    a.cancelled = true;
    a.reason = reason;
    _emit(snapshot.copyWith(phase: CallPhase.ending, endReason: reason));
    if (a.preparing) return _starting ?? Future.value();
    return _finish(a);
  }

  Future<void> _finish(_Attempt a) => a.finishing ??= _cleanup(a);

  Future<void> _cleanup(_Attempt a) async {
    a.cancelled = true;
    a.clock.stop();
    a.preparationTimer?.cancel();
    if (_attempt == a) _emit(snapshot.copyWith(phase: CallPhase.ending));
    Future<void> attempt(Future<void> Function() work) async {
      try {
        await work().timeout(const Duration(seconds: 3));
      } on Object {
        /* Continue remaining cleanup. */
      }
    }

    await attempt(() async {
      await a.rtcSession?.mute(true);
    });
    await attempt(() async {
      a.signal?.send(5, {
        'hangup': {'hangup_reason': 'user_end'},
      });
    });
    await attempt(() async {
      await a.signal?.close();
    });
    await attempt(() async {
      await a.media?.cancel();
    });
    // The RTC engine remains owned until its native teardown completes.
    // Timing this out would allow a new call to race the old engine release.
    try {
      await a.rtcSession?.dispose();
    } on Object {
      // A failed native release cannot establish that another engine is safe.
      _releaseUncertain = true;
      if (_attempt == a) _emit(snapshot.copyWith(error: 'rtcFailed'));
    }
    await attempt(() async {
      await a.signals?.cancel();
    });
    await store.update(a.id, {
      'phase': 'pending',
      'releasedAt': DateTime.now().toUtc(),
      'endReason': a.reason,
    });
    // One idempotent POST /end per call, whoever ended it first (END-01). The
    // answer carries the service's own reason and whatever settlement has
    // reached; repeating it is never needed and is never done.
    var confirmed = false;
    final serverCallId = a.serverCallId;
    if (serverCallId != null) {
      try {
        final status = await gateway
            .finish(serverCallId)
            .timeout(const Duration(seconds: 3));
        confirmed = !status.open;
        await _record(a, status, fallbackReason: a.reason);
      } on Object {
        /* Preserve pending state on 404/network errors. */
      }
    }
    final phase = confirmed
        ? CallPhase.ended
        : a.knownFailure
        ? CallPhase.failed
        : CallPhase.pending;
    await store.update(a.id, {
      'phase': phase.name,
      'endConfirmed': confirmed,
      if (snapshot.error != null) 'error': snapshot.error,
    });
    if (_attempt == a) _emit(snapshot.copyWith(phase: phase));
  }

  /// Writes what the service says about the call into the row: its status
  /// word, its reason, and whatever settlement numbers exist so far. The
  /// service's own reason wins once it has spoken; the attempt's word stands
  /// only until then.
  Future<void> _record(
    _Attempt a,
    CallStatus status, {
    required String fallbackReason,
  }) async {
    await store.update(a.id, {
      'serverStatus': status.status,
      if (status.endReason != null) 'endReason': status.endReason,
      if (status.viduEndReason != null) 'viduEndReason': status.viduEndReason,
      if (status.billedSeconds != null) 'billedSeconds': status.billedSeconds,
      'deductedSeconds': status.deductedSeconds,
      'uncoveredSeconds': status.uncoveredSeconds,
      if (status.deadlineAt != null) 'deadlineAt': status.deadlineAt,
    });
    if (_attempt == a) {
      _emit(snapshot.copyWith(endReason: status.endReason ?? fallbackReason));
    }
  }

  /// Reads one call back from the service and records what it says (the
  /// history page's "check status"). `true` once the service has taken the
  /// call past the point of return; its settlement numbers may still arrive.
  Future<bool> reconcile(String callId, String serverCallId) async {
    final status = await gateway.status(serverCallId);
    await store.update(callId, {
      'serverStatus': status.status,
      if (status.endReason != null) 'endReason': status.endReason,
      if (status.viduEndReason != null) 'viduEndReason': status.viduEndReason,
      if (status.billedSeconds != null) 'billedSeconds': status.billedSeconds,
      'deductedSeconds': status.deductedSeconds,
      'uncoveredSeconds': status.uncoveredSeconds,
      if (status.deadlineAt != null) 'deadlineAt': status.deadlineAt,
      'endConfirmed': !status.open,
      if (!status.open) 'phase': 'ended',
    });
    return !status.open;
  }

  /// The service's id for the account's still-open call on [characterId], if
  /// there is one: what a creation whose answer was lost can be bound to (GET
  /// /v1/calls, newest first). `null` when the account has no open call.
  Future<String?> findOpenCall(String characterId) async {
    final page = await gateway.history(limit: 20);
    for (final status in page.calls) {
      if (status.open && status.characterId == characterId) {
        return status.callId;
      }
    }
    return null;
  }

  Future<void> sendText(String text) async {
    final a = _interactive();
    if (a.character.voiceProvider == VoiceProvider.doubao &&
        !platform.doubaoTextChat) {
      throw const AppFailure('textChatUnsupported');
    }
    if (text.trim().isEmpty || text.runes.length > 1000) {
      throw const AppFailure('inputInvalid');
    }
    final id = const Uuid().v4();
    await store.message(a.id, id, 'user', text, 'sending');
    try {
      a.signal!.send(102, {
        'text_dialog': {'msg_id': id, 'content': text},
      });
      await store.message(a.id, id, 'user', text, 'sent');
    } on Object {
      await store.message(a.id, id, 'user', text, 'unknown');
      rethrow;
    }
  }

  void sendAction(String text) {
    final a = _interactive();
    if (text.trim().isEmpty || text.runes.length > 200) {
      throw const AppFailure('inputInvalid');
    }
    final now = DateTime.now();
    if (_lastAction != null &&
        now.difference(_lastAction!).inMilliseconds < 2000) {
      throw const AppFailure('actionCooldown');
    }
    a.signal!.send(101, {
      'text_action': {'msg_id': const Uuid().v4(), 'content': text},
    });
    _lastAction = now;
  }

  void interrupt() => _interactive().signal!.send(7, {});
  Future<void> mute() async {
    final a = _interactive();
    final value = !snapshot.muted;
    await a.rtcSession!.mute(value);
    _emit(snapshot.copyWith(muted: value));
  }

  Future<void> togglePlayback() async {
    final a = _interactive();
    if (a.playbackUpdating) return;
    a.playbackUpdating = true;
    final value = !snapshot.playbackMuted;
    try {
      await a.rtcSession!.mutePlayback(value);
      if (_attempt == a && !a.cancelled) {
        _emit(snapshot.copyWith(playbackMuted: value));
      }
    } finally {
      a.playbackUpdating = false;
    }
  }

  Future<void> setRoute(String route) =>
      _interactive().rtcSession!.route(route);
  Future<void> changeVoice(String voice) async {
    final a = _interactive();
    if (a.character.voiceProvider == VoiceProvider.doubao) {
      throw const AppFailure('voiceChangeUnsupported');
    }
    if (!isCompatibleVoice(
      a.character.voiceProvider,
      voice,
      platform: platform,
    )) {
      throw const AppFailure('voiceInvalid');
    }
    if (a.voiceAck != null || a.voiceUnknown) {
      throw const AppFailure('voicePending');
    }
    final ack = a.voiceAck = Completer<void>();
    try {
      a.signal!.send(97, {
        'session_update': {
          'avatar': {'voice': voice},
        },
      });
      await ack.future.timeout(const Duration(seconds: 8));
      if (_attempt == a && !a.cancelled) _emit(snapshot.copyWith(voice: voice));
    } on TimeoutException {
      a.voiceUnknown = true;
      throw const AppFailure('voiceUnknown');
    } finally {
      a.voiceAck = null;
    }
  }

  _Attempt _interactive() {
    if (!snapshot.interactive || _attempt?.cancelled != false) {
      throw const AppFailure('notConnected');
    }
    return _attempt!;
  }

  Future<void> dispose() async {
    await end('app_exit');
    await _changes.close();
  }
}

Future<void> _quietly(Future<void> Function() work) async {
  try {
    await work();
  } on Object {
    /* Best effort by contract. */
  }
}
