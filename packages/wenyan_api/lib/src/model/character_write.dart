// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i5;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;
import 'package:wenyan_api/src/model/voice_selection.dart' as _i4;

/// 新建角色的请求体。三种来源见接口说明；`source_character_id` 与其它内容字段互斥。
@_i2.immutable
class CharacterWrite extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const CharacterWrite({
    required this.name,
    required this.prompt,
    required this.voice,
    this.summary,
    this.openingPrompt,
    this.actionStyle,
    this.avatarId,
    this.officialCharacterId,
    this.sourceCharacterId,
  });

  factory CharacterWrite.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    throw _i1.SimpleDecodingException(
      r'Simple encoding not supported for CharacterWrite: contains complex types',
    );
  }

  factory CharacterWrite.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'CharacterWrite');
    return CharacterWrite(
      name: _$map[r'name'].decodeJsonString(context: r'CharacterWrite.name'),
      summary: _$map[r'summary'].decodeJsonNullableString(
        context: r'CharacterWrite.summary',
      ),
      prompt: _$map[r'prompt'].decodeJsonString(
        context: r'CharacterWrite.prompt',
      ),
      openingPrompt: _$map[r'opening_prompt'].decodeJsonNullableString(
        context: r'CharacterWrite.opening_prompt',
      ),
      actionStyle: _$map[r'action_style'].decodeJsonNullableString(
        context: r'CharacterWrite.action_style',
      ),
      voice: _i4.VoiceSelection.fromJson(_$map[r'voice']),
      avatarId: _$map[r'avatar_id'].decodeJsonNullableString(
        context: r'CharacterWrite.avatar_id',
      ),
      officialCharacterId: _$map[r'official_character_id']
          .decodeJsonNullableString(
            context: r'CharacterWrite.official_character_id',
          ),
      sourceCharacterId: _$map[r'source_character_id'].decodeJsonNullableString(
        context: r'CharacterWrite.source_character_id',
      ),
    );
  }

  factory CharacterWrite.fromForm(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    throw _i1.FormDecodingException(
      r'Form encoding not supported for CharacterWrite: contains complex types',
    );
  }

  /// 角色名，必填（复制时可以省略以沿用来源值）。
  final _i3.String name;

  /// 角色简介，可省略。
  final _i3.String? summary;

  /// 完整 persona，必填（复制时可以省略以沿用来源值）。
  final _i3.String prompt;

  /// 开场提示，可省略。
  final _i3.String? openingPrompt;

  /// 动作风格，可省略。
  final _i3.String? actionStyle;

  final _i4.VoiceSelection voice;

  /// 本账号的形象资产；与 `official_character_id` 互斥。
  final _i3.String? avatarId;

  /// 官方推荐形象目录条目；与 `avatar_id` 互斥。
  final _i3.String? officialCharacterId;

  /// 复制来源；出现时正文其它内容字段可选（缺省沿用来源）。
  final _i3.String? sourceCharacterId;

  @_i3.override
  _i3.Object? toJson() => {
    r'name': this.name,
    if (this.summary != null) r'summary': this.summary,
    r'prompt': this.prompt,
    if (this.openingPrompt != null) r'opening_prompt': this.openingPrompt,
    if (this.actionStyle != null) r'action_style': this.actionStyle,
    r'voice': this.voice.toJson(),
    if (this.avatarId != null) r'avatar_id': this.avatarId,
    if (this.officialCharacterId != null)
      r'official_character_id': this.officialCharacterId,
    if (this.sourceCharacterId != null)
      r'source_character_id': this.sourceCharacterId,
  };

  CharacterWrite Function({
    _i3.String? name,
    _i3.String? summary,
    _i3.String? prompt,
    _i3.String? openingPrompt,
    _i3.String? actionStyle,
    _i4.VoiceSelection? voice,
    _i3.String? avatarId,
    _i3.String? officialCharacterId,
    _i3.String? sourceCharacterId,
  })
  get copyWith {
    const _i3.Object _sentinel = _i3.Object();
    return ({
      _i3.String? name,
      _i3.Object? summary = _sentinel,
      _i3.String? prompt,
      _i3.Object? openingPrompt = _sentinel,
      _i3.Object? actionStyle = _sentinel,
      _i4.VoiceSelection? voice,
      _i3.Object? avatarId = _sentinel,
      _i3.Object? officialCharacterId = _sentinel,
      _i3.Object? sourceCharacterId = _sentinel,
    }) => CharacterWrite(
      name: name ?? this.name,
      summary: _i3.identical(summary, _sentinel)
          ? this.summary
          : (summary as _i3.String?),
      prompt: prompt ?? this.prompt,
      openingPrompt: _i3.identical(openingPrompt, _sentinel)
          ? this.openingPrompt
          : (openingPrompt as _i3.String?),
      actionStyle: _i3.identical(actionStyle, _sentinel)
          ? this.actionStyle
          : (actionStyle as _i3.String?),
      voice: voice ?? this.voice,
      avatarId: _i3.identical(avatarId, _sentinel)
          ? this.avatarId
          : (avatarId as _i3.String?),
      officialCharacterId: _i3.identical(officialCharacterId, _sentinel)
          ? this.officialCharacterId
          : (officialCharacterId as _i3.String?),
      sourceCharacterId: _i3.identical(sourceCharacterId, _sentinel)
          ? this.sourceCharacterId
          : (sourceCharacterId as _i3.String?),
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is CharacterWrite &&
        other.name == this.name &&
        other.summary == this.summary &&
        other.prompt == this.prompt &&
        other.openingPrompt == this.openingPrompt &&
        other.actionStyle == this.actionStyle &&
        other.voice == this.voice &&
        other.avatarId == this.avatarId &&
        other.officialCharacterId == this.officialCharacterId &&
        other.sourceCharacterId == this.sourceCharacterId;
  }

  @_i3.override
  _i3.int get hashCode {
    return _i3.Object.hashAll([
      this.name,
      this.summary,
      this.prompt,
      this.openingPrompt,
      this.actionStyle,
      this.voice,
      this.avatarId,
      this.officialCharacterId,
      this.sourceCharacterId,
    ]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) => throw _i1.EncodingException(
    r'parameterProperties not supported for CharacterWrite: contains complex types',
  );

  @_i3.override
  _i3.String uriEncode({
    required _i3.bool allowEmpty,
    required _i5.Encoding textEncoding,
    _i3.bool useQueryComponent = false,
    _i3.bool allowReserved = false,
  }) {
    throw _i1.EncodingException(
      r'Cannot uriEncode CharacterWrite: complex types cannot be URI-encoded',
    );
  }
}
