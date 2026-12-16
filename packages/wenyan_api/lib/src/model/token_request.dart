// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i4;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;

@_i2.immutable
class TokenRequest extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const TokenRequest({
    required this.email,
    required this.code,
    this.deviceName = deviceNameDefault,
  });

  factory TokenRequest.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'email', r'code', r'device_name'},
      listKeys: {},
      context: r'TokenRequest',
      isHeader: isHeader,
      percentDecodeKeys: false,
    );
    return TokenRequest(
      email: _$values[r'email'].decodeSimpleString(
        context: r'TokenRequest.email',
      ),
      code: _$values[r'code'].decodeSimpleString(context: r'TokenRequest.code'),
      deviceName: _$values.containsKey(r'device_name')
          ? _$values[r'device_name'].decodeSimpleString(
              context: r'TokenRequest.device_name',
            )
          : deviceNameDefault,
    );
  }

  factory TokenRequest.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'TokenRequest');
    return TokenRequest(
      email: _$map[r'email'].decodeJsonString(context: r'TokenRequest.email'),
      code: _$map[r'code'].decodeJsonString(context: r'TokenRequest.code'),
      deviceName: _$map.containsKey(r'device_name')
          ? _$map[r'device_name'].decodeJsonString(
              context: r'TokenRequest.device_name',
            )
          : deviceNameDefault,
    );
  }

  factory TokenRequest.fromForm(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'email', r'code', r'device_name'},
      listKeys: {},
      context: r'TokenRequest',
    );
    return TokenRequest(
      email: _$values[r'email'].decodeFormString(
        context: r'TokenRequest.email',
      ),
      code: _$values[r'code'].decodeFormString(context: r'TokenRequest.code'),
      deviceName: _$values.containsKey(r'device_name')
          ? _$values[r'device_name'].decodeFormString(
              context: r'TokenRequest.device_name',
            )
          : deviceNameDefault,
    );
  }

  static const _i3.String deviceNameDefault = r'';

  /// **Example**:
  /// ```
  /// ada@example.com
  /// ```
  final _i3.String email;

  /// 收到的验证码，6 位数字。
  ///
  /// **Example**:
  /// ```
  /// 042917
  /// ```
  final _i3.String code;

  /// 设备名，只用于展示，可以省略。
  ///
  /// **Example**:
  /// ```
  /// Ada 的手机
  /// ```
  final _i3.String? deviceName;

  @_i3.override
  _i3.Object? toJson() => {
    r'email': this.email,
    r'code': this.code,
    if (this.deviceName != null) r'device_name': this.deviceName,
  };

  TokenRequest Function({
    _i3.String? email,
    _i3.String? code,
    _i3.String? deviceName,
  })
  get copyWith {
    const _i3.Object _sentinel = _i3.Object();
    return ({
      _i3.String? email,
      _i3.String? code,
      _i3.Object? deviceName = _sentinel,
    }) => TokenRequest(
      email: email ?? this.email,
      code: code ?? this.code,
      deviceName: _i3.identical(deviceName, _sentinel)
          ? this.deviceName
          : (deviceName as _i3.String?),
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is TokenRequest &&
        other.email == this.email &&
        other.code == this.code &&
        other.deviceName == this.deviceName;
  }

  @_i3.override
  _i3.int get hashCode {
    return _i3.Object.hashAll([this.email, this.code, this.deviceName]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'email'] = _i1.PropertyValue.scalar(this.email);
    _$result[r'code'] = _i1.PropertyValue.scalar(this.code);
    if (this.deviceName != null) {
      _$result[r'device_name'] = _i1.PropertyValue.scalar(this.deviceName!);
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
      r'Cannot uriEncode TokenRequest: complex types cannot be URI-encoded',
    );
  }
}
