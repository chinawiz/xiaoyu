import 'models.dart';

/// Tidies an address up for the service, and refuses text that cannot be one. The service
/// applies the same rule, so what it rejects for its shape never leaves the device.
String normalizeEmail(String input) {
  final email = input.trim().toLowerCase();
  final at = email.indexOf('@');
  final domain = at < 0 ? '' : email.substring(at + 1);
  final plausible =
      at > 0 &&
      at == email.lastIndexOf('@') &&
      email.length <= 254 &&
      !email.contains(RegExp(r'\s')) &&
      domain.contains('.') &&
      !domain.startsWith('.') &&
      !domain.endsWith('.');
  if (!plausible) throw const AppFailure('emailInvalid');
  return email;
}

/// An account on the hosted service.
class Account {
  const Account({required this.id, required this.email, this.nickname});
  final String id, email;

  /// `null` until the user picks one.
  final String? nickname;

  /// What to call the account: its nickname, and until there is one its address.
  String get name => nickname ?? email;

  factory Account.fromJson(Json json) => Account(
    id: textField(json, 'id'),
    email: textField(json, 'email'),
    nickname: json['nickname'] == null ? null : textField(json, 'nickname'),
  );

  Json toJson() => {'id': id, 'email': email, 'nickname': nickname};

  @override
  bool operator ==(Object other) =>
      other is Account &&
      other.id == id &&
      other.email == email &&
      other.nickname == nickname;

  @override
  int get hashCode => Object.hash(id, email, nickname);

  @override
  String toString() => 'Account($id, $email)';
}

/// What the service hands out for a login. Only the secure storage may keep it.
class HostedTokens {
  const HostedTokens({
    required this.accessToken,
    required this.refreshToken,
    required this.sessionId,
    required this.expiresAt,
    required this.account,
  });
  final String accessToken, refreshToken, sessionId;

  /// When the service stops accepting the access token.
  final DateTime expiresAt;
  final Account account;

  /// How far ahead of [expiresAt] a token is traded in, so that a request started at the
  /// last moment is not refused on arrival.
  static const tradeInMargin = Duration(seconds: 30);

  /// Whether a request started at `time` can count on the access token.
  bool usableAt(DateTime time) => time.add(tradeInMargin).isBefore(expiresAt);

  /// A login as the service just handed it out. It says how long the access token lasts
  /// from the moment it answered, which is [at].
  factory HostedTokens.received({
    required String accessToken,
    required String refreshToken,
    required String sessionId,
    required int expiresIn,
    required Account account,
    required DateTime at,
  }) => HostedTokens(
    accessToken: accessToken,
    refreshToken: refreshToken,
    sessionId: sessionId,
    expiresAt: at.add(Duration(seconds: expiresIn)),
    account: account,
  );

  /// Reads back what [toJson] wrote. This is how a login is kept on this device. It is
  /// not how the service sends one: that is read by the client generated from the
  /// service's contract.
  factory HostedTokens.fromJson(Json json) => HostedTokens(
    accessToken: textField(json, 'access_token'),
    refreshToken: textField(json, 'refresh_token'),
    sessionId: textField(json, 'session_id'),
    expiresAt: DateTime.parse(textField(json, 'expires_at')),
    account: Account.fromJson(objectField(json, 'account')),
  );

  Json toJson() => {
    'access_token': accessToken,
    'refresh_token': refreshToken,
    'session_id': sessionId,
    'expires_at': expiresAt.toUtc().toIso8601String(),
    'account': account.toJson(),
  };

  /// Never names the tokens: the text can end up in logs and diagnostics.
  @override
  String toString() =>
      'HostedTokens(session: $sessionId, account: ${account.id})';
}

// Reading the fields of a login as it is kept on this device. A field that is missing
// or of another type is a stored login the app cannot read, which is reported as
// `protocol` rather than guessed at.

String textField(Json json, String key) {
  final value = json[key];
  if (value is String) return value;
  throw const AppFailure('protocol');
}

Json objectField(Json json, String key) {
  final value = json[key];
  if (value is Map) return Map<String, dynamic>.from(value);
  throw const AppFailure('protocol');
}
