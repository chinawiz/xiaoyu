// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i4;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;

@_i2.immutable
class Quota extends _i1.ObjectParameterEncodable implements _i1.UriEncodable {
  const Quota({required this.availableSeconds, required this.frozenSeconds});

  factory Quota.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'available_seconds', r'frozen_seconds'},
      listKeys: {},
      context: r'Quota',
      isHeader: isHeader,
      percentDecodeKeys: false,
    );
    return Quota(
      availableSeconds: _$values[r'available_seconds'].decodeSimpleInt(
        context: r'Quota.available_seconds',
      ),
      frozenSeconds: _$values[r'frozen_seconds'].decodeSimpleInt(
        context: r'Quota.frozen_seconds',
      ),
    );
  }

  factory Quota.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'Quota');
    return Quota(
      availableSeconds: _$map[r'available_seconds'].decodeJsonInt(
        context: r'Quota.available_seconds',
      ),
      frozenSeconds: _$map[r'frozen_seconds'].decodeJsonInt(
        context: r'Quota.frozen_seconds',
      ),
    );
  }

  factory Quota.fromForm(_i3.String? value, {required _i3.bool explode}) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'available_seconds', r'frozen_seconds'},
      listKeys: {},
      context: r'Quota',
    );
    return Quota(
      availableSeconds: _$values[r'available_seconds'].decodeFormInt(
        context: r'Quota.available_seconds',
      ),
      frozenSeconds: _$values[r'frozen_seconds'].decodeFormInt(
        context: r'Quota.frozen_seconds',
      ),
    );
  }

  /// 可用额度，秒。
  ///
  /// **Example**:
  /// ```json
  /// 0
  /// ```
  final _i3.int availableSeconds;

  /// 为进行中的通话暂占的额度，秒。
  ///
  /// **Example**:
  /// ```json
  /// 0
  /// ```
  final _i3.int frozenSeconds;

  @_i3.override
  _i3.Object? toJson() => {
    r'available_seconds': this.availableSeconds,
    r'frozen_seconds': this.frozenSeconds,
  };

  Quota Function({_i3.int? availableSeconds, _i3.int? frozenSeconds})
  get copyWith {
    return ({_i3.int? availableSeconds, _i3.int? frozenSeconds}) => Quota(
      availableSeconds: availableSeconds ?? this.availableSeconds,
      frozenSeconds: frozenSeconds ?? this.frozenSeconds,
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is Quota &&
        other.availableSeconds == this.availableSeconds &&
        other.frozenSeconds == this.frozenSeconds;
  }

  @_i3.override
  _i3.int get hashCode {
    return _i3.Object.hashAll([this.availableSeconds, this.frozenSeconds]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'available_seconds'] = _i1.PropertyValue.scalar(
      this.availableSeconds.toString(),
    );
    _$result[r'frozen_seconds'] = _i1.PropertyValue.scalar(
      this.frozenSeconds.toString(),
    );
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
      r'Cannot uriEncode Quota: complex types cannot be URI-encoded',
    );
  }
}
