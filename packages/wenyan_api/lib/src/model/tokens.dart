// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i5;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;
import 'package:wenyan_api/src/model/account.dart' as _i4;

@_i2.immutable
class Tokens extends _i1.ObjectParameterEncodable implements _i1.UriEncodable {
  const Tokens({
    required this.accessToken,
    required this.refreshToken,
    required this.sessionId,
    required this.expiresIn,
    required this.user,
  });

  factory Tokens.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    throw _i1.SimpleDecodingException(
      r'Simple encoding not supported for Tokens: contains complex types',
    );
  }

  factory Tokens.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'Tokens');
    return Tokens(
      accessToken: _$map[r'access_token'].decodeJsonString(
        context: r'Tokens.access_token',
      ),
      refreshToken: _$map[r'refresh_token'].decodeJsonString(
        context: r'Tokens.refresh_token',
      ),
      sessionId: _$map[r'session_id'].decodeJsonString(
        context: r'Tokens.session_id',
      ),
      expiresIn: _$map[r'expires_in'].decodeJsonInt(
        context: r'Tokens.expires_in',
      ),
      user: _i4.Account.fromJson(_$map[r'user']),
    );
  }

  factory Tokens.fromForm(_i3.String? value, {required _i3.bool explode}) {
    throw _i1.FormDecodingException(
      r'Form encoding not supported for Tokens: contains complex types',
    );
  }

  /// 访问令牌（JWT）。客户端只负责携带，不需要解析。
  final _i3.String accessToken;

  /// 刷新令牌，有效期 30 天，使用一次即失效。必须存进系统的安全存储。
  final _i3.String refreshToken;

  /// 这次登录的标识，刷新前后不变，退出登录时使用。
  final _i3.String sessionId;

  /// 访问令牌的有效秒数。
  ///
  /// **Example**:
  /// ```json
  /// 900
  /// ```
  final _i3.int expiresIn;

  final _i4.Account user;

  @_i3.override
  _i3.Object? toJson() => {
    r'access_token': this.accessToken,
    r'refresh_token': this.refreshToken,
    r'session_id': this.sessionId,
    r'expires_in': this.expiresIn,
    r'user': this.user.toJson(),
  };

  Tokens Function({
    _i3.String? accessToken,
    _i3.String? refreshToken,
    _i3.String? sessionId,
    _i3.int? expiresIn,
    _i4.Account? user,
  })
  get copyWith {
    return ({
      _i3.String? accessToken,
      _i3.String? refreshToken,
      _i3.String? sessionId,
      _i3.int? expiresIn,
      _i4.Account? user,
    }) => Tokens(
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      sessionId: sessionId ?? this.sessionId,
      expiresIn: expiresIn ?? this.expiresIn,
      user: user ?? this.user,
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is Tokens &&
        other.accessToken == this.accessToken &&
        other.refreshToken == this.refreshToken &&
        other.sessionId == this.sessionId &&
        other.expiresIn == this.expiresIn &&
        other.user == this.user;
  }

  @_i3.override
  _i3.int get hashCode {
    return _i3.Object.hashAll([
      this.accessToken,
      this.refreshToken,
      this.sessionId,
      this.expiresIn,
      this.user,
    ]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) => throw _i1.EncodingException(
    r'parameterProperties not supported for Tokens: contains complex types',
  );

  @_i3.override
  _i3.String uriEncode({
    required _i3.bool allowEmpty,
    required _i5.Encoding textEncoding,
    _i3.bool useQueryComponent = false,
    _i3.bool allowReserved = false,
  }) {
    throw _i1.EncodingException(
      r'Cannot uriEncode Tokens: complex types cannot be URI-encoded',
    );
  }
}
