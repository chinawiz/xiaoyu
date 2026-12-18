import 'vidu_platform.dart';
import 'voice_catalog.dart';

typedef Json = Map<String, dynamic>;

Json jsonObject(Object? value) => value is Map
    ? Map<String, dynamic>.from(value)
    : throw const AppFailure('protocol');

class AppFailure implements Exception {
  const AppFailure(this.code, {this.status, this.outcomeUnknown = false});
  final String code;
  final int? status;
  final bool outcomeUnknown;
  @override
  String toString() => 'AppFailure($code)';
}

/// A character as the call path reads it: the fields the coordinator and the
/// history snapshots carry. The hosted service is the authority for the rows
/// ([HostedCharacter] is what it sends); this shape travels through the call
/// flow and the local call rows' snapshots, so a pre-hosted snapshot with keys
/// this version no longer writes still reads.
class Character {
  const Character({
    required this.id,
    required this.name,
    required this.persona,
    this.summary = '',
    this.imagePath = '',
    this.avatarId = '',
    this.assetStatus = 'draft',
    this.voice = 'Serena',
    this.voiceProvider = VoiceProvider.qwenOmni,
    this.greeting = '',
    this.memory = false,
    this.sourceImageUrl = '',
    this.officialRoleId = '',
  });
  final String id, name, persona, summary, imagePath;
  final String avatarId, assetStatus, voice, greeting;
  final VoiceProvider voiceProvider;
  final bool memory;
  final String sourceImageUrl, officialRoleId;
  bool get ready =>
      name.isNotEmpty &&
      persona.isNotEmpty &&
      avatarId.isNotEmpty &&
      assetStatus == 'success';

  Character copyWith({
    String? id,
    String? name,
    String? persona,
    String? summary,
    String? imagePath,
    String? avatarId,
    String? assetStatus,
    String? voice,
    VoiceProvider? voiceProvider,
    String? greeting,
    bool? memory,
    String? sourceImageUrl,
    String? officialRoleId,
  }) => Character(
    id: id ?? this.id,
    name: name ?? this.name,
    persona: persona ?? this.persona,
    summary: summary ?? this.summary,
    imagePath: imagePath ?? this.imagePath,
    avatarId: avatarId ?? this.avatarId,
    assetStatus: assetStatus ?? this.assetStatus,
    voice: voice ?? this.voice,
    voiceProvider: voiceProvider ?? this.voiceProvider,
    greeting: greeting ?? this.greeting,
    memory: memory ?? this.memory,
    sourceImageUrl: sourceImageUrl ?? this.sourceImageUrl,
    officialRoleId: officialRoleId ?? this.officialRoleId,
  );

  Json toJson() => {
    'id': id,
    'name': name,
    'persona': persona,
    'summary': summary,
    'imagePath': imagePath,
    'avatarId': avatarId,
    'assetStatus': assetStatus,
    'voice': voice,
    'voiceProvider': voiceProvider.apiValue,
    'greeting': greeting,
    'memory': memory,
    'sourceImageUrl': sourceImageUrl,
    'officialRoleId': officialRoleId,
  };

  /// A snapshot as a call row keeps it. Keys this version no longer writes (a
  /// pre-hosted row's `credentialId`, say) are ignored, never guessed at.
  factory Character.fromJson(Json j) => Character(
    id: j['id'] as String,
    name: j['name'] as String,
    persona: j['persona'] as String,
    summary: j['summary'] as String? ?? '',
    imagePath: j['imagePath'] as String? ?? '',
    avatarId: j['avatarId'] as String? ?? '',
    assetStatus: j['assetStatus'] as String? ?? 'draft',
    voice: j['voice'] as String? ?? 'Serena',
    voiceProvider: switch (j['voiceProvider']) {
      null || 'qwen_omni' => VoiceProvider.qwenOmni,
      'doubao' => VoiceProvider.doubao,
      _ => throw const AppFailure('voiceInvalid'),
    },
    greeting: j['greeting'] as String? ?? '',
    memory: j['memory'] as bool? ?? false,
    sourceImageUrl: j['sourceImageUrl'] as String? ?? '',
    officialRoleId: j['officialRoleId'] as String? ?? '',
  );
}

enum CallPhase {
  idle,
  creating,
  initializing,
  joining,
  connected,
  ending,
  ended,
  pending,
  failed,
}

class RemoteVideo {
  const RemoteVideo(this.roomId, this.uid);
  final String roomId;
  final int uid;
}

class CallSnapshot {
  const CallSnapshot({
    this.phase = CallPhase.idle,
    this.callId,
    this.character,
    this.serverCallId,
    this.controlReady = false,
    this.joined = false,
    this.published = false,
    this.audioReady = false,
    this.firstFrame = false,
    this.video,
    this.muted = false,
    this.playbackMuted = false,
    this.route = 'speakerphone',
    this.error,
    this.readyAt,
    this.voice,
    this.endReason,
  });
  final CallPhase phase;

  /// The attempt's local row id and the service's id for the call, once the
  /// creation answered.
  final String? callId, serverCallId, error, voice;
  final Character? character;
  final bool controlReady, joined, published, audioReady, firstFrame, muted;
  final bool playbackMuted;
  final String route;
  final RemoteVideo? video;
  final DateTime? readyAt;

  /// Why the call is ending, as the service named it (PRD §9 END-01..10).
  /// Displayed through the localized end-reason words, never raw.
  final String? endReason;
  bool get active => {
    CallPhase.creating,
    CallPhase.initializing,
    CallPhase.joining,
    CallPhase.connected,
    CallPhase.ending,
  }.contains(phase);
  bool get interactive => phase == CallPhase.connected && controlReady;
  CallSnapshot copyWith({
    CallPhase? phase,
    String? serverCallId,
    bool? controlReady,
    bool? joined,
    bool? published,
    bool? audioReady,
    bool? firstFrame,
    RemoteVideo? video,
    bool? muted,
    bool? playbackMuted,
    String? route,
    String? error,
    DateTime? readyAt,
    String? voice,
    String? endReason,
  }) => CallSnapshot(
    phase: phase ?? this.phase,
    callId: callId,
    character: character,
    serverCallId: serverCallId ?? this.serverCallId,
    controlReady: controlReady ?? this.controlReady,
    joined: joined ?? this.joined,
    published: published ?? this.published,
    audioReady: audioReady ?? this.audioReady,
    firstFrame: firstFrame ?? this.firstFrame,
    video: video ?? this.video,
    muted: muted ?? this.muted,
    playbackMuted: playbackMuted ?? this.playbackMuted,
    route: route ?? this.route,
    error: error ?? this.error,
    readyAt: readyAt ?? this.readyAt,
    voice: voice ?? this.voice,
    endReason: endReason ?? this.endReason,
  );
}

void validateCharacterDetails(Character c, {ViduPlatform? platform}) {
  if (c.name.trim().isEmpty ||
      c.persona.trim().isEmpty ||
      c.name.runes.length > 30 ||
      c.persona.runes.length > 50000 ||
      c.greeting.runes.length > 200 ||
      c.voice.isEmpty) {
    throw const AppFailure('characterFieldsIncomplete');
  }
  if (!isCompatibleVoice(c.voiceProvider, c.voice, platform: platform)) {
    throw const AppFailure('voiceInvalid');
  }
}
