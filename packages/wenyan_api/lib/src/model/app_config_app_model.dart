// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i4;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;

@_i2.immutable
class AppConfigAppModel extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const AppConfigAppModel({
    required this.minVersion,
    required this.forceUpdateVersion,
  });

  factory AppConfigAppModel.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'min_version', r'force_update_version'},
      listKeys: {},
      context: r'AppConfigAppModel',
      isHeader: isHeader,
      percentDecodeKeys: false,
    );
    return AppConfigAppModel(
      minVersion: _$values[r'min_version'].decodeSimpleString(
        context: r'AppConfigAppModel.min_version',
      ),
      forceUpdateVersion: _$values[r'force_update_version'].decodeSimpleString(
        context: r'AppConfigAppModel.force_update_version',
      ),
    );
  }

  factory AppConfigAppModel.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'AppConfigAppModel');
    return AppConfigAppModel(
      minVersion: _$map[r'min_version'].decodeJsonString(
        context: r'AppConfigAppModel.min_version',
      ),
      forceUpdateVersion: _$map[r'force_update_version'].decodeJsonString(
        context: r'AppConfigAppModel.force_update_version',
      ),
    );
  }

  factory AppConfigAppModel.fromForm(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'min_version', r'force_update_version'},
      listKeys: {},
      context: r'AppConfigAppModel',
    );
    return AppConfigAppModel(
      minVersion: _$values[r'min_version'].decodeFormString(
        context: r'AppConfigAppModel.min_version',
      ),
      forceUpdateVersion: _$values[r'force_update_version'].decodeFormString(
        context: r'AppConfigAppModel.force_update_version',
      ),
    );
  }

  /// 最低可用版本。低于它的版本提示升级。`0.0.0` 表示暂不限制。
  ///
  /// **Example**:
  /// ```
  /// 0.0.0
  /// ```
  final _i3.String minVersion;

  /// 强制升级版本。低于它的版本必须先升级才能继续使用。`0.0.0` 表示暂不限制。
  ///
  /// **Example**:
  /// ```
  /// 0.0.0
  /// ```
  final _i3.String forceUpdateVersion;

  @_i3.override
  _i3.Object? toJson() => {
    r'min_version': this.minVersion,
    r'force_update_version': this.forceUpdateVersion,
  };

  AppConfigAppModel Function({
    _i3.String? minVersion,
    _i3.String? forceUpdateVersion,
  })
  get copyWith {
    return ({_i3.String? minVersion, _i3.String? forceUpdateVersion}) =>
        AppConfigAppModel(
          minVersion: minVersion ?? this.minVersion,
          forceUpdateVersion: forceUpdateVersion ?? this.forceUpdateVersion,
        );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is AppConfigAppModel &&
        other.minVersion == this.minVersion &&
        other.forceUpdateVersion == this.forceUpdateVersion;
  }

  @_i3.override
  _i3.int get hashCode {
    return _i3.Object.hashAll([this.minVersion, this.forceUpdateVersion]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'min_version'] = _i1.PropertyValue.scalar(this.minVersion);
    _$result[r'force_update_version'] = _i1.PropertyValue.scalar(
      this.forceUpdateVersion,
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
      r'Cannot uriEncode AppConfigAppModel: complex types cannot be URI-encoded',
    );
  }
}
