// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i6;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;
import 'package:wenyan_api/src/model/character_avatar_status_model.dart' as _i5;
import 'package:wenyan_api/src/model/voice_selection.dart' as _i4;

/// 一个角色的完整配置。字段语义见 PRD §13.1。
@_i2.immutable
class Character extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const Character({
    required this.id,
    required this.revision,
    required this.name,
    required this.prompt,
    required this.voice,
    required this.avatarStatus,
    this.summary,
    this.openingPrompt,
    this.actionStyle,
    this.imageId,
    this.avatarId,
    this.officialCharacterId,
  });

  factory Character.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    throw _i1.SimpleDecodingException(
      r'Simple encoding not supported for Character: contains complex types',
    );
  }

  factory Character.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'Character');
    return Character(
      id: _$map[r'id'].decodeJsonString(context: r'Character.id'),
      revision: _$map[r'revision'].decodeJsonInt(
        context: r'Character.revision',
      ),
      name: _$map[r'name'].decodeJsonString(context: r'Character.name'),
      summary: _$map[r'summary'].decodeJsonNullableString(
        context: r'Character.summary',
      ),
      prompt: _$map[r'prompt'].decodeJsonString(context: r'Character.prompt'),
      openingPrompt: _$map[r'opening_prompt'].decodeJsonNullableString(
        context: r'Character.opening_prompt',
      ),
      actionStyle: _$map[r'action_style'].decodeJsonNullableString(
        context: r'Character.action_style',
      ),
      voice: _i4.VoiceSelection.fromJson(_$map[r'voice']),
      imageId: _$map[r'image_id'].decodeJsonNullableString(
        context: r'Character.image_id',
      ),
      avatarId: _$map[r'avatar_id'].decodeJsonNullableString(
        context: r'Character.avatar_id',
      ),
      avatarStatus: _i5.CharacterAvatarStatusModel.fromJson(
        _$map[r'avatar_status'],
      ),
      officialCharacterId: _$map[r'official_character_id']
          .decodeJsonNullableString(
            context: r'Character.official_character_id',
          ),
    );
  }

  factory Character.fromForm(_i3.String? value, {required _i3.bool explode}) {
    throw _i1.FormDecodingException(
      r'Form encoding not supported for Character: contains complex types',
    );
  }

  /// 服务端生成的角色 id，换图、换音色、重建形象都不变（ID-02）。
  final _i3.String id;

  /// 服务端的修改计数器，每次成功的编辑加一；客户端缓存据此判断先后。
  final _i3.int revision;

  /// 角色名。
  final _i3.String name;

  /// 角色简介；没有时为空字符串。
  final _i3.String? summary;

  /// 完整 persona，用户原文。
  final _i3.String prompt;

  /// 开场提示；没有时为空字符串。
  final _i3.String? openingPrompt;

  /// 动作风格；没有时为空字符串。
  final _i3.String? actionStyle;

  final _i4.VoiceSelection voice;

  /// 保留原图的标识，90 天到期重建的来源（CHAR-08）；没有时为 `null`。
  final _i3.String? imageId;

  /// 这个角色的形象资产；官方来源的角色为 `null`。
  final _i3.String? avatarId;

  /// 形象资产的处理状态；官方来源的角色固定为 `success`（目录只下发就绪的形象）。
  /// `created`/`processing` 表示仍在处理，就绪与否以这里的查询为准，
  /// 不以创建响应为准（CHAR-03）。
  ///
  final _i5.CharacterAvatarStatusModel avatarStatus;

  /// 官方来源的目录条目；自建照片的角色为 `null`。
  final _i3.String? officialCharacterId;

  @_i3.override
  _i3.Object? toJson() => {
    r'id': this.id,
    r'revision': this.revision,
    r'name': this.name,
    if (this.summary != null) r'summary': this.summary,
    r'prompt': this.prompt,
    if (this.openingPrompt != null) r'opening_prompt': this.openingPrompt,
    if (this.actionStyle != null) r'action_style': this.actionStyle,
    r'voice': this.voice.toJson(),
    r'image_id': this.imageId,
    r'avatar_id': this.avatarId,
    r'avatar_status': this.avatarStatus.toJson(),
    r'official_character_id': this.officialCharacterId,
  };

  Character Function({
    _i3.String? id,
    _i3.int? revision,
    _i3.String? name,
    _i3.String? summary,
    _i3.String? prompt,
    _i3.String? openingPrompt,
    _i3.String? actionStyle,
    _i4.VoiceSelection? voice,
    _i3.String? imageId,
    _i3.String? avatarId,
    _i5.CharacterAvatarStatusModel? avatarStatus,
    _i3.String? officialCharacterId,
  })
  get copyWith {
    const _i3.Object _sentinel = _i3.Object();
    return ({
      _i3.String? id,
      _i3.int? revision,
      _i3.String? name,
      _i3.Object? summary = _sentinel,
      _i3.String? prompt,
      _i3.Object? openingPrompt = _sentinel,
      _i3.Object? actionStyle = _sentinel,
      _i4.VoiceSelection? voice,
      _i3.Object? imageId = _sentinel,
      _i3.Object? avatarId = _sentinel,
      _i5.CharacterAvatarStatusModel? avatarStatus,
      _i3.Object? officialCharacterId = _sentinel,
    }) => Character(
      id: id ?? this.id,
      revision: revision ?? this.revision,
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
      imageId: _i3.identical(imageId, _sentinel)
          ? this.imageId
          : (imageId as _i3.String?),
      avatarId: _i3.identical(avatarId, _sentinel)
          ? this.avatarId
          : (avatarId as _i3.String?),
      avatarStatus: avatarStatus ?? this.avatarStatus,
      officialCharacterId: _i3.identical(officialCharacterId, _sentinel)
          ? this.officialCharacterId
          : (officialCharacterId as _i3.String?),
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is Character &&
        other.id == this.id &&
        other.revision == this.revision &&
        other.name == this.name &&
        other.summary == this.summary &&
        other.prompt == this.prompt &&
        other.openingPrompt == this.openingPrompt &&
        other.actionStyle == this.actionStyle &&
        other.voice == this.voice &&
        other.imageId == this.imageId &&
        other.avatarId == this.avatarId &&
        other.avatarStatus == this.avatarStatus &&
        other.officialCharacterId == this.officialCharacterId;
  }

  @_i3.override
  _i3.int get hashCode {
    return _i3.Object.hashAll([
      this.id,
      this.revision,
      this.name,
      this.summary,
      this.prompt,
      this.openingPrompt,
      this.actionStyle,
      this.voice,
      this.imageId,
      this.avatarId,
      this.avatarStatus,
      this.officialCharacterId,
    ]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) => throw _i1.EncodingException(
    r'parameterProperties not supported for Character: contains complex types',
  );

  @_i3.override
  _i3.String uriEncode({
    required _i3.bool allowEmpty,
    required _i6.Encoding textEncoding,
    _i3.bool useQueryComponent = false,
    _i3.bool allowReserved = false,
  }) {
    throw _i1.EncodingException(
      r'Cannot uriEncode Character: complex types cannot be URI-encoded',
    );
  }
}
