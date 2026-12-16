// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i4;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;

@_i2.immutable
class Account extends _i1.ObjectParameterEncodable implements _i1.UriEncodable {
  const Account({
    required this.id,
    required this.email,
    required this.nickname,
  });

  factory Account.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'id', r'email', r'nickname'},
      listKeys: {},
      context: r'Account',
      isHeader: isHeader,
      percentDecodeKeys: false,
    );
    return Account(
      id: _$values[r'id'].decodeSimpleString(context: r'Account.id'),
      email: _$values[r'email'].decodeSimpleString(context: r'Account.email'),
      nickname: _$values[r'nickname'].decodeSimpleNullableString(
        context: r'Account.nickname',
      ),
    );
  }

  factory Account.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'Account');
    return Account(
      id: _$map[r'id'].decodeJsonString(context: r'Account.id'),
      email: _$map[r'email'].decodeJsonString(context: r'Account.email'),
      nickname: _$map[r'nickname'].decodeJsonNullableString(
        context: r'Account.nickname',
      ),
    );
  }

  factory Account.fromForm(_i3.String? value, {required _i3.bool explode}) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'id', r'email', r'nickname'},
      listKeys: {},
      context: r'Account',
    );
    return Account(
      id: _$values[r'id'].decodeFormString(context: r'Account.id'),
      email: _$values[r'email'].decodeFormString(context: r'Account.email'),
      nickname: _$values[r'nickname'].decodeFormNullableString(
        context: r'Account.nickname',
      ),
    );
  }

  final _i3.String id;

  /// **Example**:
  /// ```
  /// ada@example.com
  /// ```
  final _i3.String email;

  /// 昵称；还没有设置时为 `null`。
  final _i3.String? nickname;

  @_i3.override
  _i3.Object? toJson() => {
    r'id': this.id,
    r'email': this.email,
    r'nickname': this.nickname,
  };

  Account Function({_i3.String? id, _i3.String? email, _i3.String? nickname})
  get copyWith {
    const _i3.Object _sentinel = _i3.Object();
    return ({
      _i3.String? id,
      _i3.String? email,
      _i3.Object? nickname = _sentinel,
    }) => Account(
      id: id ?? this.id,
      email: email ?? this.email,
      nickname: _i3.identical(nickname, _sentinel)
          ? this.nickname
          : (nickname as _i3.String?),
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is Account &&
        other.id == this.id &&
        other.email == this.email &&
        other.nickname == this.nickname;
  }

  @_i3.override
  _i3.int get hashCode {
    return _i3.Object.hashAll([this.id, this.email, this.nickname]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'id'] = _i1.PropertyValue.scalar(this.id);
    _$result[r'email'] = _i1.PropertyValue.scalar(this.email);
    if (this.nickname != null) {
      _$result[r'nickname'] = _i1.PropertyValue.scalar(this.nickname!);
    }
    return _$result;
  }

  @_i3.override
  _i3.String uriEncode({
    required _i3.bool allowEmpty,
    required _i4.Encoding textEncoding,
    _i3.bool useQueryComponent = false,
    _i3.bool allowReserved = false,
  }) {
    throw _i1.EncodingException(
      r'Cannot uriEncode Account: complex types cannot be URI-encoded',
    );
  }
}
