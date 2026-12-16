// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i8;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;
import 'package:wenyan_api/src/model/app_config_announcement_all_of_model.dart'
    as _i7;
import 'package:wenyan_api/src/model/app_config_app_model.dart' as _i4;
import 'package:wenyan_api/src/model/app_config_calls_model.dart' as _i6;
import 'package:wenyan_api/src/model/app_config_features_model.dart' as _i5;

@_i2.immutable
class AppConfig extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const AppConfig({
    required this.app,
    required this.features,
    required this.calls,
    required this.maxCharacters,
    required this.announcement,
  });

  factory AppConfig.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    throw _i1.SimpleDecodingException(
      r'Simple encoding not supported for AppConfig: contains complex types',
    );
  }

  factory AppConfig.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'AppConfig');
    return AppConfig(
      app: _i4.AppConfigAppModel.fromJson(_$map[r'app']),
      features: _i5.AppConfigFeaturesModel.fromJson(_$map[r'features']),
      calls: _i6.AppConfigCallsModel.fromJson(_$map[r'calls']),
      maxCharacters: _$map[r'max_characters'].decodeJsonInt(
        context: r'AppConfig.max_characters',
      ),
      announcement: _$map[r'announcement'] == null
          ? null
          : _i7.AppConfigAnnouncementAllOfModel.fromJson(
              _$map[r'announcement'],
            ),
    );
  }

  factory AppConfig.fromForm(_i3.String? value, {required _i3.bool explode}) {
    throw _i1.FormDecodingException(
      r'Form encoding not supported for AppConfig: contains complex types',
    );
  }

  final _i4.AppConfigAppModel app;

  final _i5.AppConfigFeaturesModel features;

  final _i6.AppConfigCallsModel calls;

  /// 每个账号最多可建的角色数。
  ///
  /// **Example**:
  /// ```json
  /// 5
  /// ```
  final _i3.int maxCharacters;

  /// 公告；没有公告时为 `null`。
  final _i7.AppConfigAnnouncementAllOfModel? announcement;

  @_i3.override
  _i3.Object? toJson() => {
    r'app': this.app.toJson(),
    r'features': this.features.toJson(),
    r'calls': this.calls.toJson(),
    r'max_characters': this.maxCharacters,
    r'announcement': this.announcement?.toJson(),
  };

  AppConfig Function({
    _i4.AppConfigAppModel? app,
    _i5.AppConfigFeaturesModel? features,
    _i6.AppConfigCallsModel? calls,
    _i3.int? maxCharacters,
    _i7.AppConfigAnnouncementAllOfModel? announcement,
  })
  get copyWith {
    const _i3.Object _sentinel = _i3.Object();
    return ({
      _i4.AppConfigAppModel? app,
      _i5.AppConfigFeaturesModel? features,
      _i6.AppConfigCallsModel? calls,
      _i3.int? maxCharacters,
      _i3.Object? announcement = _sentinel,
    }) => AppConfig(
      app: app ?? this.app,
      features: features ?? this.features,
      calls: calls ?? this.calls,
      maxCharacters: maxCharacters ?? this.maxCharacters,
      announcement: _i3.identical(announcement, _sentinel)
          ? this.announcement
          : (announcement as _i7.AppConfigAnnouncementAllOfModel?),
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is AppConfig &&
        other.app == this.app &&
        other.features == this.features &&
        other.calls == this.calls &&
        other.maxCharacters == this.maxCharacters &&
        other.announcement == this.announcement;
  }

  @_i3.override
  _i3.int get hashCode {
    return _i3.Object.hashAll([
      this.app,
      this.features,
      this.calls,
      this.maxCharacters,
      this.announcement,
    ]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) => throw _i1.EncodingException(
    r'parameterProperties not supported for AppConfig: contains complex types',
  );

  @_i3.override
  _i3.String uriEncode({
    required _i3.bool allowEmpty,
    required _i8.Encoding textEncoding,
    _i3.bool useQueryComponent = false,
    _i3.bool allowReserved = false,
  }) {
    throw _i1.EncodingException(
      r'Cannot uriEncode AppConfig: complex types cannot be URI-encoded',
    );
  }
}
