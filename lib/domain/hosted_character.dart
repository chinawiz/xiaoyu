import 'hosted_account.dart' show textField;
import 'models.dart';
import 'vidu_platform.dart';
import 'voice_catalog.dart';

// The types here are pre-written from docs/BACKEND_CONTRACT_PROPOSAL.md §2 and
// PRD §13.1 / §22.2 (角色缓存). Every wire shape carries the marker
// “契约落地后复核”: when the service lands these paths in contracts/openapi.yaml,
// each field is checked against the copy and the generated client, and this file
// is adjusted to whatever the reviewed contract says.

/// The one vocabulary for avatar asset progress, shared by the service's words
/// and the app's own working states.
///
/// The service only ever reports [created], [processing], [success] and [failed]
/// (their exact names are 契约落地后复核). The remaining words are local working
/// states that never come from the service: [draft] before any upload, [uploading]
/// while a POST is in flight, [uploadUnknown] when a POST's result cannot be known
/// (CHAR-10: kept, never resent automatically), and [uploadFailed] when the
/// service refused and said so.
class AssetStatuses {
  const AssetStatuses._();

  static const draft = 'draft';
  static const uploading = 'uploading';
  static const uploadUnknown = 'uploadUnknown';
  static const uploadFailed = 'uploadFailed';
  static const created = 'created';
  static const processing = 'processing';
  static const success = 'success';
  static const failed = 'failed';

  /// The words the service may send. Anything else is an answer this build cannot
  /// read and is reported as `protocol`, never guessed at.
  static const Set<String> serverWords = {created, processing, success, failed};

  /// Terminal: no further status queries are made.
  static bool terminal(String status) => status == success || status == failed;

  /// Waiting on the service: the asset id is known and polling continues
  /// (PRD 第 299 行: created/processing are queried, at most forty rounds).
  static bool pending(String status) =>
      status == created || status == processing;

  /// A POST whose result is unknown. Such a state is kept and never resent
  /// without the user acting (CHAR-10: 请求结果不明时保留状态，不自动重复 POST).
  static bool uncertain(String status) =>
      status == uploading || status == uploadUnknown;
}

/// A saved character as the hosted service owns it (PRD §22.2 角色缓存投影).
///
/// The [id] is the service's own, generated there and stable across image,
/// voice and asset rebuilds (ID-02); the client never mints one. [revision] is
/// the service's change counter for cache reconciliation. There is no
/// credential and no memory switch: the service holds the key (PRD §22.1) and
/// knowledge/memory are out of scope for V2.
class HostedCharacter {
  const HostedCharacter({
    required this.id,
    required this.revision,
    required this.name,
    required this.prompt,
    this.summary = '',
    this.openingPrompt = '',
    this.actionStyle = '',
    this.voice = const VoiceSelection(VoiceProvider.qwenOmni, 'Serena'),
    this.imageId = '',
    this.imagePath = '',
    this.avatarId = '',
    this.assetStatus = AssetStatuses.draft,
    this.officialCharacterId = '',
  });

  /// The service's character id: a non-empty string (PRD §22.2: 服务端 ID 按字符串处理).
  final String id;

  /// The service's change counter; a cache row may only be overwritten by a
  /// state the service confirmed later than this.
  final int revision;

  /// PRD §13.1: 角色名（必填，1~30 字符）.
  final String name;

  /// PRD §13.1: 提示词，完整 persona，用户原文（≤50000 字，发送前校验，不截断）.
  final String prompt;

  /// PRD §13.1: 角色简介（可选，首页与详情展示）.
  final String summary;

  /// PRD §13.1: 开场提示（可选，平台 ≤200 字符）.
  final String openingPrompt;

  /// PRD §13.1: 动作风格（可选，创建会话时传入）.
  final String actionStyle;

  /// PRD §13.1: 语音模型与音色，必须兼容（VOICE-01）.
  final VoiceSelection voice;

  /// The service's id of the kept original image, the source a 90-day rebuild
  /// needs (CHAR-08). Empty for official-sourced characters.
  final String imageId;

  /// The app-private copy of the original picture (PRD §13.1: 头像与原图保存
  /// App 私有目录副本). A client-side field: the service never sends one, and
  /// only drafts and this device's cache carry it.
  final String imagePath;

  /// The Vidu avatar asset the service created for this character, when it has
  /// its own. Empty while none exists or for an official source.
  final String avatarId;

  /// One of [AssetStatuses]; for saved characters a server word.
  final String assetStatus;

  /// The official catalog entry this character was created from, empty when the
  /// photo is the user's own (CHAR-09).
  final String officialCharacterId;

  /// Ready to take a call: saved fields present, and the avatar asset succeeded
  /// or the character rides an official asset the service owns.
  bool get ready =>
      name.isNotEmpty &&
      prompt.isNotEmpty &&
      voice.id.isNotEmpty &&
      (officialCharacterId.isNotEmpty ||
          (avatarId.isNotEmpty && assetStatus == AssetStatuses.success));

  HostedCharacter copyWith({
    String? id,
    int? revision,
    String? name,
    String? summary,
    String? prompt,
    String? openingPrompt,
    String? actionStyle,
    VoiceSelection? voice,
    String? imageId,
    String? imagePath,
    String? avatarId,
    String? assetStatus,
    String? officialCharacterId,
  }) => HostedCharacter(
    id: id ?? this.id,
    revision: revision ?? this.revision,
    name: name ?? this.name,
    summary: summary ?? this.summary,
    prompt: prompt ?? this.prompt,
    openingPrompt: openingPrompt ?? this.openingPrompt,
    actionStyle: actionStyle ?? this.actionStyle,
    voice: voice ?? this.voice,
    imageId: imageId ?? this.imageId,
    imagePath: imagePath ?? this.imagePath,
    avatarId: avatarId ?? this.avatarId,
    assetStatus: assetStatus ?? this.assetStatus,
    officialCharacterId: officialCharacterId ?? this.officialCharacterId,
  );

  /// What the local cache keeps. This is the app's own storage shape, not the
  /// service's wire shape (契约落地后复核 applies to [fromWire] only).
  Json toJson() => {
    'id': id,
    'revision': revision,
    'name': name,
    'summary': summary,
    'prompt': prompt,
    'openingPrompt': openingPrompt,
    'actionStyle': actionStyle,
    'voice': {'provider': voice.provider.apiValue, 'id': voice.id},
    'imageId': imageId,
    'imagePath': imagePath,
    'avatarId': avatarId,
    'assetStatus': assetStatus,
    'officialCharacterId': officialCharacterId,
  };

  /// Reads back what [toJson] wrote. A row the app cannot read is `protocol`.
  factory HostedCharacter.fromJson(Json json) {
    final voice = jsonObject(json['voice']);
    return HostedCharacter(
      id: textField(json, 'id'),
      revision: json['revision'] is int ? json['revision'] as int : -1,
      name: textField(json, 'name'),
      summary: textField(json, 'summary'),
      prompt: textField(json, 'prompt'),
      openingPrompt: textField(json, 'openingPrompt'),
      actionStyle: textField(json, 'actionStyle'),
      voice: VoiceSelection(switch (textField(voice, 'provider')) {
        'qwen_omni' => VoiceProvider.qwenOmni,
        'doubao' => VoiceProvider.doubao,
        _ => throw const AppFailure('protocol'),
      }, textField(voice, 'id')),
      imageId: textField(json, 'imageId'),
      imagePath: textField(json, 'imagePath'),
      avatarId: textField(json, 'avatarId'),
      assetStatus: textField(json, 'assetStatus'),
      officialCharacterId: textField(json, 'officialCharacterId'),
    );
  }

  /// A character as the service sends it (契约落地后复核：字段名按
  /// docs/BACKEND_CONTRACT_PROPOSAL.md §2.1 草图预写). An answer that misses a
  /// required field, carries an empty id or a status word outside
  /// [AssetStatuses.serverWords] is `protocol`; optional text fields the answer
  /// leaves out stay empty.
  factory HostedCharacter.fromWire(Json json) {
    final status = textField(json, 'avatar_status');
    if (!AssetStatuses.serverWords.contains(status)) {
      throw const AppFailure('protocol');
    }
    final revision = json['revision'];
    if (revision is! int) throw const AppFailure('protocol');
    final id = textField(json, 'id');
    if (id.isEmpty) throw const AppFailure('protocol');
    final voice = jsonObject(json['voice']);
    return HostedCharacter(
      id: id,
      revision: revision,
      name: textField(json, 'name'),
      summary: textOr(json, 'summary'),
      prompt: textField(json, 'prompt'),
      openingPrompt: textOr(json, 'opening_prompt'),
      actionStyle: textOr(json, 'action_style'),
      voice: VoiceSelection(switch (textField(voice, 'provider')) {
        'qwen_omni' => VoiceProvider.qwenOmni,
        'doubao' => VoiceProvider.doubao,
        _ => throw const AppFailure('protocol'),
      }, textField(voice, 'voice_id')),
      imageId: textOr(json, 'image_id'),
      avatarId: textOr(json, 'avatar_id'),
      assetStatus: status,
      officialCharacterId: textOr(json, 'official_character_id'),
    );
  }
}

/// An optional wire text field: absent or of another shape reads as empty rather
/// than failing, so the reviewed contract may simply drop optional fields.
String textOr(Json json, String key) =>
    json[key] is String ? json[key] as String : '';

/// What the client sends to create a character. It carries no id: the service
/// mints one (ID-02). An own asset and an official source exclude each other
/// (docs/BACKEND_CONTRACT_PROPOSAL.md §2.2).
class CharacterDraft {
  const CharacterDraft({
    this.id = '',
    required this.name,
    required this.prompt,
    this.summary = '',
    this.openingPrompt = '',
    this.actionStyle = '',
    required this.voice,
    this.avatarId = '',
    this.officialCharacterId = '',
  });

  /// The local draft's own id, kept only in the working copy; never sent as the
  /// character id.
  final String id;

  final String name, summary, prompt, openingPrompt, actionStyle;
  final VoiceSelection voice;
  final String avatarId, officialCharacterId;

  Json toJson() => {
    'name': name,
    'summary': summary,
    'prompt': prompt,
    'openingPrompt': openingPrompt,
    'actionStyle': actionStyle,
    'voice': {'provider': voice.provider.apiValue, 'id': voice.id},
    'avatarId': avatarId,
    'officialCharacterId': officialCharacterId,
  };
}

/// A partial update (契约落地后复核：PATCH 形态按提案 §2.4 待定项，先按稀疏字段预写).
class CharacterPatch {
  const CharacterPatch({
    this.name,
    this.summary,
    this.prompt,
    this.openingPrompt,
    this.actionStyle,
    this.voice,
    this.avatarId,
    this.officialCharacterId,
  });
  final String? name, summary, prompt, openingPrompt, actionStyle;
  final VoiceSelection? voice;
  final String? avatarId, officialCharacterId;

  Json toJson() => {
    if (name != null) 'name': name,
    if (summary != null) 'summary': summary,
    if (prompt != null) 'prompt': prompt,
    if (openingPrompt != null) 'openingPrompt': openingPrompt,
    if (actionStyle != null) 'actionStyle': actionStyle,
    if (voice != null)
      'voice': {'provider': voice!.provider.apiValue, 'id': voice!.id},
    if (avatarId != null) 'avatarId': avatarId,
    if (officialCharacterId != null) 'officialCharacterId': officialCharacterId,
  };
}

/// The answer to creating an avatar asset (契约落地后复核：提案 §2.7 草图).
/// The creation response is never taken as readiness (CHAR-03).
class CreatedAvatar {
  const CreatedAvatar({required this.avatarId, required this.status});
  final String avatarId;
  final String status;
}

/// The answer to a status query (契约落地后复核：提案 §2.8 草图).
class AvatarStatusReport {
  const AvatarStatusReport({
    required this.avatarId,
    required this.status,
    this.failureReason = '',
  });
  final String avatarId;
  final String status;

  /// Why the asset failed, when the service says. Empty otherwise.
  final String failureReason;
}

/// One official recommended character (契约落地后复核：提案 §2.9 草图).
/// The service pre-builds these, every account shares them (PLAN.md 第 85 行).
class OfficialCharacterEntry {
  const OfficialCharacterEntry({
    required this.id,
    required this.name,
    this.description = '',
    this.imageUrl = '',
  });
  final String id, name, description, imageUrl;
}

/// The official catalog with the version it was delivered under (VOICE-01 的
/// 同款版本语义，PLAN.md 第 231 行：目录走独立接口并带版本号).
class OfficialCharacterCatalog {
  const OfficialCharacterCatalog({required this.version, required this.items});
  final String version;
  final List<OfficialCharacterEntry> items;
}

/// PRD §13.1 的发送前校验：不截断、不放宽。通过的角色才能保存为可通话状态。
void validateHostedCharacter(HostedCharacter c, {ViduPlatform? platform}) {
  if (c.name.trim().isEmpty ||
      c.prompt.trim().isEmpty ||
      c.name.runes.length > 30 ||
      c.prompt.runes.length > 50000 ||
      c.openingPrompt.runes.length > 200 ||
      c.voice.id.isEmpty) {
    throw const AppFailure('characterFieldsIncomplete');
  }
  if (!isCompatibleVoice(c.voice.provider, c.voice.id, platform: platform)) {
    throw const AppFailure('voiceInvalid');
  }
}

/// The same checks for what the client is about to send to create a character.
/// An own asset and an official source exclude each other; whether a character
/// may be created with neither (the save-during-upload case, CHAR-11) is a
/// contract review item (提案 §2.2 待定), so neither is allowed here for now.
void validateCharacterDraft(CharacterDraft d, {ViduPlatform? platform}) {
  if (d.avatarId.isNotEmpty && d.officialCharacterId.isNotEmpty) {
    throw const AppFailure('characterFieldsIncomplete');
  }
  validateHostedCharacter(
    HostedCharacter(
      id: 'draft',
      revision: 0,
      name: d.name,
      summary: d.summary,
      prompt: d.prompt,
      openingPrompt: d.openingPrompt,
      actionStyle: d.actionStyle,
      voice: d.voice,
      avatarId: d.avatarId,
      assetStatus: AssetStatuses.success,
    ),
    platform: platform,
  );
}
