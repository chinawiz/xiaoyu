import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:uuid/uuid.dart';

import '../../domain/call_ports.dart';
import '../../domain/models.dart';

/// The command types the service relays upstream (DESIGN §7.2: 挂断、打断、换音色、
/// 文字对话、动作). Everything else earns a backend rejection frame; initialization
/// and its acknowledgements are the backend's job alone (CALL-16).
const _sendableTypes = {5, 7, 97, 101, 102};

/// The app's side of the hosted control channel (`GET /v1/calls/{id}/ws`). The
/// service already did the platform handshake when this opens, so there is no
/// client `conn_init` here: frames arrive either as the platform's — the Vidu
/// envelope, forwarded as they were sent — or as the backend's own events, told
/// apart by their `from: backend` field (DESIGN §7.2). The one-time [ticket]
/// joins the call and the access token rides the same request headers; neither
/// is ever put in the address.
class HostedSignaling implements Signaling {
  HostedSignaling({
    required String baseUrl,
    required this.callId,
    required this.ticket,
    required this.accessToken,
    Future<WebSocket> Function(String, Map<String, String>)? connector,
    this.connectTimeout = const Duration(seconds: 10),
  }) : _connector = connector ?? _connect,
       _base = Uri.parse(baseUrl);

  static Future<WebSocket> _connect(String url, Map<String, String> headers) =>
      WebSocket.connect(url, headers: headers);

  final Future<WebSocket> Function(String, Map<String, String>) _connector;
  final Uri _base;
  final String callId;

  /// One-time join credentials. A ticket works once, for a minute; a reconnect
  /// mints another one through the call API (CALL-19).
  final String ticket;
  final String accessToken;
  final Duration connectTimeout;
  final String connectionId = const Uuid().v4();
  final _events = StreamController<Json>.broadcast();
  WebSocket? _socket;
  StreamSubscription<dynamic>? _subscription;
  int _sequence = 0;
  bool _closing = false;

  @override
  Stream<Json> get events => _events.stream;

  @override
  Future<void> connect() async {
    // Without an address there is nothing to reach; saying "network" would send
    // whoever reads the error looking in the wrong place.
    if (_base.host.isEmpty || !_base.hasScheme) {
      throw const AppFailure('serviceNotConfigured');
    }
    final uri = _base.replace(
      scheme: _base.scheme == 'http' ? 'ws' : 'wss',
      path: '${_base.path}/v1/calls/$callId/ws',
    );
    final pending = _connector(uri.toString(), {
      'Authorization': 'Bearer $accessToken',
      'x-call-ticket': ticket,
    });
    try {
      _socket = await pending.timeout(connectTimeout);
    } on Object {
      unawaited(
        pending.then<void>((socket) async {
          await socket.close();
        }, onError: (Object _) {}),
      );
      throw const AppFailure('connectionFailed');
    }
    if (_closing) {
      await _socket!.close();
      return;
    }
    // The service watches the socket, not the frames; the protocol-level ping
    // keeps the way open through anything that times out quiet connections.
    _socket!.pingInterval = const Duration(seconds: 10);
    _subscription = _socket!.listen(
      (Object? frame) {
        if (_closing || frame is! String) return;
        try {
          _events.add(jsonObject(jsonDecode(frame)));
        } on Object {
          // A frame that cannot be read is named as such rather than dropped
          // silently; nothing here acts on it either way.
          _events.add({'type': -2});
        }
      },
      onError: (Object _) {
        if (!_closing) _events.add({'type': -1});
      },
      onDone: () {
        if (!_closing) _events.add({'type': -1});
      },
    );
  }

  @override
  void send(int type, Json payload) {
    if (!_sendableTypes.contains(type)) {
      throw const AppFailure('frameNotAllowed');
    }
    if (_socket?.readyState != WebSocket.open || _closing) {
      throw const AppFailure('connectionLost');
    }
    // The Vidu frame shape, as far as the app can fill it: the connection on the
    // service side names the live and the connection, so the app numbers its own
    // frames and lets the payload speak.
    _socket!.add(
      jsonEncode({
        'type': type,
        'conn_id': connectionId,
        'seq_id': ++_sequence,
        'payload': payload,
      }),
    );
  }

  @override
  Future<void> close() async {
    _closing = true;
    try {
      await _socket?.close().timeout(const Duration(seconds: 2));
    } finally {
      await _subscription?.cancel();
      await _events.close();
    }
  }
}
