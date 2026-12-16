// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i4;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;

@_i2.immutable
class CodeRequest extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const CodeRequest({required this.email});

  factory CodeRequest.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'email'},
      listKeys: {},
      context: r'CodeRequest',
      isHeader: isHeader,
      percentDecodeKeys: false,
    );
    return CodeRequest(
      email: _$values[r'email'].decodeSimpleString(
        context: r'CodeRequest.email',
      ),
    );
  }

  factory CodeRequest.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'CodeRequest');
    return CodeRequest(
      email: _$map[r'email'].decodeJsonString(context: r'CodeRequest.email'),
    );
  }

  factory CodeRequest.fromForm(_i3.String? value, {required _i3.bool explode}) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'email'},
      listKeys: {},
      context: r'CodeRequest',
    );
    return CodeRequest(
      email: _$values[r'email'].decodeFormString(context: r'CodeRequest.email'),
    );
  }

  /// 邮箱地址。服务端先去掉首尾空白并转为小写，再校验格式。
  ///
  /// **Example**:
  /// ```
  /// ada@example.com
  /// ```
  final _i3.String email;

  @_i3.override
  _i3.Object? toJson() => {r'email': this.email};

  CodeRequest Function({_i3.String? email}) get copyWith {
    return ({_i3.String? email}) => CodeRequest(email: email ?? this.email);
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is CodeRequest && other.email == this.email;
  }

  @_i3.override
  _i3.int get hashCode => this.email.hashCode;

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'email'] = _i1.PropertyValue.scalar(this.email);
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
      r'Cannot uriEncode CodeRequest: complex types cannot be URI-encoded',
    );
  }
}
