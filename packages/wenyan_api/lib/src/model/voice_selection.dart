// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i5;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;
import 'package:wenyan_api/src/model/voice_selection_provider_model.dart'
    as _i4;

/// 语音模型与音色的组合，必须是兼容组合（VOICE-01）。
@_i2.immutable
class VoiceSelection extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const VoiceSelection({required this.provider, required this.voiceId});

  factory VoiceSelection.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'provider', r'voice_id'},
      listKeys: {},
      context: r'VoiceSelection',
      isHeader: isHeader,
      percentDecodeKeys: false,
    );
    return VoiceSelection(
      provider: _i4.VoiceSelectionProviderModel.fromSimple(
        _$values[r'provider'],
        explode: explode,
      ),
      voiceId: _$values[r'voice_id'].decodeSimpleString(
        context: r'VoiceSelection.voice_id',
      ),
    );
  }

  factory VoiceSelection.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'VoiceSelection');
    return VoiceSelection(
      provider: _i4.VoiceSelectionProviderModel.fromJson(_$map[r'provider']),
      voiceId: _$map[r'voice_id'].decodeJsonString(
        context: r'VoiceSelection.voice_id',
      ),
    );
  }

  factory VoiceSelection.fromForm(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'provider', r'voice_id'},
      listKeys: {},
      context: r'VoiceSelection',
    );
    return VoiceSelection(
      provider: _i4.VoiceSelectionProviderModel.fromForm(
        _$values[r'provider'],
        explode: explode,
      ),
      voiceId: _$values[r'voice_id'].decodeFormString(
        context: r'VoiceSelection.voice_id',
      ),
    );
  }

  /// 语音供应商。
  final _i4.VoiceSelectionProviderModel provider;

  /// 该供应商下的音色标识。
  ///
  /// **Example**:
  /// ```
  /// Serena
  /// ```
  final _i3.String voiceId;

  @_i3.override
  _i3.Object? toJson() => {
    r'provider': this.provider.toJson(),
    r'voice_id': this.voiceId,
  };

  VoiceSelection Function({
    _i4.VoiceSelectionProviderModel? provider,
    _i3.String? voiceId,
  })
  get copyWith {
    return ({_i4.VoiceSelectionProviderModel? provider, _i3.String? voiceId}) =>
        VoiceSelection(
          provider: provider ?? this.provider,
          voiceId: voiceId ?? this.voiceId,
        );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is VoiceSelection &&
        other.provider == this.provider &&
        other.voiceId == this.voiceId;
  }

  @_i3.override
  _i3.int get hashCode {
    return _i3.Object.hashAll([this.provider, this.voiceId]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'provider'] = _i1.PropertyValue.scalar(this.provider.toJson());
    _$result[r'voice_id'] = _i1.PropertyValue.scalar(this.voiceId);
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
      r'Cannot uriEncode VoiceSelection: complex types cannot be URI-encoded',
    );
  }
}
