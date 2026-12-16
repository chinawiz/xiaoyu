// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i4;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;

@_i2.immutable
class AppConfigCallsModel extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const AppConfigCallsModel({
    required this.maxSeconds,
    required this.minBalanceSeconds,
  });

  factory AppConfigCallsModel.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'max_seconds', r'min_balance_seconds'},
      listKeys: {},
      context: r'AppConfigCallsModel',
      isHeader: isHeader,
      percentDecodeKeys: false,
    );
    return AppConfigCallsModel(
      maxSeconds: _$values[r'max_seconds'].decodeSimpleInt(
        context: r'AppConfigCallsModel.max_seconds',
      ),
      minBalanceSeconds: _$values[r'min_balance_seconds'].decodeSimpleInt(
        context: r'AppConfigCallsModel.min_balance_seconds',
      ),
    );
  }

  factory AppConfigCallsModel.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'AppConfigCallsModel');
    return AppConfigCallsModel(
      maxSeconds: _$map[r'max_seconds'].decodeJsonInt(
        context: r'AppConfigCallsModel.max_seconds',
      ),
      minBalanceSeconds: _$map[r'min_balance_seconds'].decodeJsonInt(
        context: r'AppConfigCallsModel.min_balance_seconds',
      ),
    );
  }

  factory AppConfigCallsModel.fromForm(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'max_seconds', r'min_balance_seconds'},
      listKeys: {},
      context: r'AppConfigCallsModel',
    );
    return AppConfigCallsModel(
      maxSeconds: _$values[r'max_seconds'].decodeFormInt(
        context: r'AppConfigCallsModel.max_seconds',
      ),
      minBalanceSeconds: _$values[r'min_balance_seconds'].decodeFormInt(
        context: r'AppConfigCallsModel.min_balance_seconds',
      ),
    );
  }

  /// 单次通话的时长上限，秒。
  ///
  /// **Example**:
  /// ```json
  /// 3600
  /// ```
  final _i3.int maxSeconds;

  /// 发起通话所需的最低可用额度，秒。
  ///
  /// **Example**:
  /// ```json
  /// 60
  /// ```
  final _i3.int minBalanceSeconds;

  @_i3.override
  _i3.Object? toJson() => {
    r'max_seconds': this.maxSeconds,
    r'min_balance_seconds': this.minBalanceSeconds,
  };

  AppConfigCallsModel Function({
    _i3.int? maxSeconds,
    _i3.int? minBalanceSeconds,
  })
  get copyWith {
    return ({_i3.int? maxSeconds, _i3.int? minBalanceSeconds}) =>
        AppConfigCallsModel(
          maxSeconds: maxSeconds ?? this.maxSeconds,
          minBalanceSeconds: minBalanceSeconds ?? this.minBalanceSeconds,
        );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is AppConfigCallsModel &&
        other.maxSeconds == this.maxSeconds &&
        other.minBalanceSeconds == this.minBalanceSeconds;
  }

  @_i3.override
  _i3.int get hashCode {
    return _i3.Object.hashAll([this.maxSeconds, this.minBalanceSeconds]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'max_seconds'] = _i1.PropertyValue.scalar(
      this.maxSeconds.toString(),
    );
    _$result[r'min_balance_seconds'] = _i1.PropertyValue.scalar(
      this.minBalanceSeconds.toString(),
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
      r'Cannot uriEncode AppConfigCallsModel: complex types cannot be URI-encoded',
    );
  }
}
