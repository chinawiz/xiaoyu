// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i5;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;
import 'package:wenyan_api/src/model/error_error_model.dart' as _i4;

@_i2.immutable
class Error extends _i1.ObjectParameterEncodable implements _i1.UriEncodable {
  const Error({required this.error});

  factory Error.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'error'},
      listKeys: {},
      context: r'Error',
      isHeader: isHeader,
      percentDecodeKeys: false,
    );
    return Error(
      error: _i4.ErrorErrorModel.fromSimple(
        _$values[r'error'],
        explode: explode,
      ),
    );
  }

  factory Error.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'Error');
    return Error(error: _i4.ErrorErrorModel.fromJson(_$map[r'error']));
  }

  factory Error.fromForm(_i3.String? value, {required _i3.bool explode}) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'error'},
      listKeys: {},
      context: r'Error',
    );
    return Error(
      error: _i4.ErrorErrorModel.fromForm(_$values[r'error'], explode: explode),
    );
  }

  /// 稳定的错误码，客户端据此分支；不要匹配文字说明。
  final _i4.ErrorErrorModel error;

  @_i3.override
  _i3.Object? toJson() => {r'error': this.error.toJson()};

  Error Function({_i4.ErrorErrorModel? error}) get copyWith {
    return ({_i4.ErrorErrorModel? error}) => Error(error: error ?? this.error);
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is Error && other.error == this.error;
  }

  @_i3.override
  _i3.int get hashCode => this.error.hashCode;

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'error'] = _i1.PropertyValue.scalar(this.error.toJson());
    return _$result;
  }

  @_i3.override
  _i3.String uriEncode({
    required _i3.bool allowEmpty,
    required _i5.Encoding textEncoding,
    _i3.bool useQueryComponent = false,
    _i3.bool allowReserved = false,
  }) {
    throw _i1.EncodingException(
      r'Cannot uriEncode Error: complex types cannot be URI-encoded',
    );
  }
}
