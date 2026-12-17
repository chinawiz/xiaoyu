// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i5;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;
import 'package:wenyan_api/src/model/voice_selection.dart' as _i4;

/// 编辑角色的请求体，稀疏更新：缺省的字段保留原值。
@_i2.immutable
class CharacterEdit extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const CharacterEdit({
    this.name,
    this.summary,
    this.prompt,
    this.openingPrompt,
    this.actionStyle,
    this.voice,
    this.avatarId,
  });

  factory CharacterEdit.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    throw _i1.SimpleDecodingException(
      r'Simple encoding not supported for CharacterEdit: contains complex types',
    );
  }

  factory CharacterEdit.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'CharacterEdit');
    return CharacterEdit(
      name: _$map[r'name'].decodeJsonNullableString(
        context: r'CharacterEdit.name',
      ),
      summary: _$map[r'summary'].decodeJsonNullableString(
        context: r'CharacterEdit.summary',
      ),
      prompt: _$map[r'prompt'].decodeJsonNullableString(
        context: r'CharacterEdit.prompt',
      ),
      openingPrompt: _$map[r'opening_prompt'].decodeJsonNullableString(
        context: r'CharacterEdit.opening_prompt',
      ),
      actionStyle: _$map[r'action_style'].decodeJsonNullableString(
        context: r'CharacterEdit.action_style',
      ),
      voice: _$map[r'voice'] == null
          ? null
          : _i4.VoiceSelection.fromJson(_$map[r'voice']),
      avatarId: _$map[r'avatar_id'].decodeJsonNullableString(
        context: r'CharacterEdit.avatar_id',
      ),
    );
  }

  factory CharacterEdit.fromForm(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    throw _i1.FormDecodingException(
      r'Form encoding not supported for CharacterEdit: contains complex types',
    );
  }

  final _i3.String? name;

  /// 空字符串表示清空。
  final _i3.String? summary;

  final _i3.String? prompt;

  /// 空字符串表示清空。
  final _i3.String? openingPrompt;

  /// 空字符串表示清空。
  final _i3.String? actionStyle;

  final _i4.VoiceSelection? voice;

  /// 换绑本账号的形象资产（CHAR-12 换图后由新资产接入）。
  final _i3.String? avatarId;

  @_i3.override
  _i3.Object? toJson() => {
    if (this.name != null) r'name': this.name,
    if (this.summary != null) r'summary': this.summary,
    if (this.prompt != null) r'prompt': this.prompt,
    if (this.openingPrompt != null) r'opening_prompt': this.openingPrompt,
    if (this.actionStyle != null) r'action_style': this.actionStyle,
    if (this.voice != null) r'voice': this.voice?.toJson(),
    if (this.avatarId != null) r'avatar_id': this.avatarId,
  };

  CharacterEdit Function({
    _i3.String? name,
    _i3.String? summary,
    _i3.String? prompt,
    _i3.String? openingPrompt,
    _i3.String? actionStyle,
    _i4.VoiceSelection? voice,
    _i3.String? avatarId,
  })
  get copyWith {
    const _i3.Object _sentinel = _i3.Object();
    return ({
      _i3.Object? name = _sentinel,
      _i3.Object? summary = _sentinel,
      _i3.Object? prompt = _sentinel,
      _i3.Object? openingPrompt = _sentinel,
      _i3.Object? actionStyle = _sentinel,
      _i3.Object? voice = _sentinel,
      _i3.Object? avatarId = _sentinel,
    }) => CharacterEdit(
      name: _i3.identical(name, _sentinel) ? this.name : (name as _i3.String?),
      summary: _i3.identical(summary, _sentinel)
          ? this.summary
          : (summary as _i3.String?),
      prompt: _i3.identical(prompt, _sentinel)
          ? this.prompt
          : (prompt as _i3.String?),
      openingPrompt: _i3.identical(openingPrompt, _sentinel)
          ? this.openingPrompt
          : (openingPrompt as _i3.String?),
      actionStyle: _i3.identical(actionStyle, _sentinel)
          ? this.actionStyle
          : (actionStyle as _i3.String?),
      voice: _i3.identical(voice, _sentinel)
          ? this.voice
          : (voice as _i4.VoiceSelection?),
      avatarId: _i3.identical(avatarId, _sentinel)
          ? this.avatarId
          : (avatarId as _i3.String?),
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is CharacterEdit &&
        other.name == this.name &&
        other.summary == this.summary &&
        other.prompt == this.prompt &&
        other.openingPrompt == this.openingPrompt &&
        other.actionStyle == this.actionStyle &&
        other.voice == this.voice &&
        other.avatarId == this.avatarId;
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
    ]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) => throw _i1.EncodingException(
    r'parameterProperties not supported for CharacterEdit: contains complex types',
  );

  @_i3.override
  _i3.String uriEncode({
    required _i3.bool allowEmpty,
    required _i5.Encoding textEncoding,
    _i3.bool useQueryComponent = false,
    _i3.bool allowReserved = false,
  }) {
    throw _i1.EncodingException(
      r'Cannot uriEncode CharacterEdit: complex types cannot be URI-encoded',
    );
  }
}
