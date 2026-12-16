import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../domain/hosted_account.dart';
import '../../domain/hosted_ports.dart';
import '../../domain/models.dart';

/// Keeps the login in the system's secure storage.
class SecureLoginStore implements LoginStore {
  SecureLoginStore(this._secure, {this.key = 'hosted.session'});
  final FlutterSecureStorage _secure;
  final String key;

  @override
  Future<HostedTokens?> load() async {
    final text = await _secure.read(key: key);
    if (text == null) return null;
    try {
      return HostedTokens.fromJson(jsonObject(jsonDecode(text)));
    } on FormatException {
      throw const AppFailure('protocol');
    }
  }

  @override
  Future<void> save(HostedTokens tokens) =>
      _secure.write(key: key, value: jsonEncode(tokens.toJson()));

  @override
  Future<void> clear() => _secure.delete(key: key);
}
