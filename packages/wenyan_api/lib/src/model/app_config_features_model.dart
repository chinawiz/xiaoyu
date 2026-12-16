// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i4;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;

@_i2.immutable
class AppConfigFeaturesModel extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const AppConfigFeaturesModel({
    required this.purchase,
    required this.textChat,
    required this.voiceSwitchInCall,
  });

  factory AppConfigFeaturesModel.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'purchase', r'text_chat', r'voice_switch_in_call'},
      listKeys: {},
      context: r'AppConfigFeaturesModel',
      isHeader: isHeader,
      percentDecodeKeys: false,
    );
    return AppConfigFeaturesModel(
      purchase: _$values[r'purchase'].decodeSimpleBool(
        context: r'AppConfigFeaturesModel.purchase',
      ),
      textChat: _$values[r'text_chat'].decodeSimpleBool(
        context: r'AppConfigFeaturesModel.text_chat',
      ),
      voiceSwitchInCall: _$values[r'voice_switch_in_call'].decodeSimpleBool(
        context: r'AppConfigFeaturesModel.voice_switch_in_call',
      ),
    );
  }

  factory AppConfigFeaturesModel.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'AppConfigFeaturesModel');
    return AppConfigFeaturesModel(
      purchase: _$map[r'purchase'].decodeJsonBool(
        context: r'AppConfigFeaturesModel.purchase',
      ),
      textChat: _$map[r'text_chat'].decodeJsonBool(
        context: r'AppConfigFeaturesModel.text_chat',
      ),
      voiceSwitchInCall: _$map[r'voice_switch_in_call'].decodeJsonBool(
        context: r'AppConfigFeaturesModel.voice_switch_in_call',
      ),
    );
  }

  factory AppConfigFeaturesModel.fromForm(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'purchase', r'text_chat', r'voice_switch_in_call'},
      listKeys: {},
      context: r'AppConfigFeaturesModel',
    );
    return AppConfigFeaturesModel(
      purchase: _$values[r'purchase'].decodeFormBool(
        context: r'AppConfigFeaturesModel.purchase',
      ),
      textChat: _$values[r'text_chat'].decodeFormBool(
        context: r'AppConfigFeaturesModel.text_chat',
      ),
      voiceSwitchInCall: _$values[r'voice_switch_in_call'].decodeFormBool(
        context: r'AppConfigFeaturesModel.voice_switch_in_call',
      ),
    );
  }

  /// 是否显示购买入口。
  final _i3.bool purchase;

  /// 是否开放文字对话。
  final _i3.bool textChat;

  /// 是否开放通话中切换音色。
  final _i3.bool voiceSwitchInCall;

  @_i3.override
  _i3.Object? toJson() => {
    r'purchase': this.purchase,
    r'text_chat': this.textChat,
    r'voice_switch_in_call': this.voiceSwitchInCall,
  };

  AppConfigFeaturesModel Function({
    _i3.bool? purchase,
    _i3.bool? textChat,
    _i3.bool? voiceSwitchInCall,
  })
  get copyWith {
    return ({
      _i3.bool? purchase,
      _i3.bool? textChat,
      _i3.bool? voiceSwitchInCall,
    }) => AppConfigFeaturesModel(
      purchase: purchase ?? this.purchase,
      textChat: textChat ?? this.textChat,
      voiceSwitchInCall: voiceSwitchInCall ?? this.voiceSwitchInCall,
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is AppConfigFeaturesModel &&
        other.purchase == this.purchase &&
        other.textChat == this.textChat &&
        other.voiceSwitchInCall == this.voiceSwitchInCall;
  }

  @_i3.override
  _i3.int get hashCode {
    return _i3.Object.hashAll([
      this.purchase,
      this.textChat,
      this.voiceSwitchInCall,
    ]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'purchase'] = _i1.PropertyValue.scalar(this.purchase.toString());
    _$result[r'text_chat'] = _i1.PropertyValue.scalar(this.textChat.toString());
    _$result[r'voice_switch_in_call'] = _i1.PropertyValue.scalar(
      this.voiceSwitchInCall.toString(),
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
      r'Cannot uriEncode AppConfigFeaturesModel: complex types cannot be URI-encoded',
    );
  }
}
