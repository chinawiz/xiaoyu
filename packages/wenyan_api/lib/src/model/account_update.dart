// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i4;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;

@_i2.immutable
class AccountUpdate extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const AccountUpdate({required this.nickname});

  factory AccountUpdate.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'nickname'},
      listKeys: {},
      context: r'AccountUpdate',
      isHeader: isHeader,
      percentDecodeKeys: false,
    );
    return AccountUpdate(
      nickname: _$values[r'nickname'].decodeSimpleNullableString(
        context: r'AccountUpdate.nickname',
      ),
    );
  }

  factory AccountUpdate.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'AccountUpdate');
    return AccountUpdate(
      nickname: _$map[r'nickname'].decodeJsonNullableString(
        context: r'AccountUpdate.nickname',
      ),
    );
  }

  factory AccountUpdate.fromForm(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'nickname'},
      listKeys: {},
      context: r'AccountUpdate',
    );
    return AccountUpdate(
      nickname: _$values[r'nickname'].decodeFormNullableString(
        context: r'AccountUpdate.nickname',
      ),
    );
  }

  /// 新昵称。服务端去掉首尾空白后保存；空字符串与 `null` 都表示清除昵称；
  /// 清理后最多 40 个字符，超长返回 400 `invalidRequest`。
  ///
  ///
  /// **Example**:
  /// ```
  /// 阿暖
  /// ```
  final _i3.String? nickname;

  @_i3.override
  _i3.Object? toJson() => {r'nickname': this.nickname};

  AccountUpdate Function({_i3.String? nickname}) get copyWith {
    const _i3.Object _sentinel = _i3.Object();
    return ({_i3.Object? nickname = _sentinel}) => AccountUpdate(
      nickname: _i3.identical(nickname, _sentinel)
          ? this.nickname
          : (nickname as _i3.String?),
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is AccountUpdate && other.nickname == this.nickname;
  }

  @_i3.override
  _i3.int get hashCode => this.nickname.hashCode;

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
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
      r'Cannot uriEncode AccountUpdate: complex types cannot be URI-encoded',
    );
  }
}
