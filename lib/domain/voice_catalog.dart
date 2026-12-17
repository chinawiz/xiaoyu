import 'vidu_platform.dart';

part 'voice_catalog_data.g.dart';
part 'voice_catalog_intl_data.g.dart';

enum VoiceProvider {
  qwenOmni('qwen_omni'),
  doubao('doubao');

  const VoiceProvider(this.apiValue);
  final String apiValue;
}

class VoiceSelection {
  const VoiceSelection(this.provider, this.id);
  final VoiceProvider provider;
  final String id;
}

class VoiceOption {
  const VoiceOption({
    required this.provider,
    required this.id,
    required this.name,
    required this.description,
    required this.languages,
    required this.languageSummary,
    this.trialUrl = '',
    this.avatarUrl = '',
  });
  final VoiceProvider provider;
  final String id, name, description, languages, languageSummary;
  final String trialUrl, avatarUrl;
  VoiceSelection get selection => VoiceSelection(provider, id);

  bool matches(String query) {
    final terms = query.toLowerCase().trim().split(RegExp(r'\s+'));
    final text = '$name $id $description $languages'.toLowerCase();
    return terms.every(text.contains);
  }
}

/// The catalog as one delivery carries it, with the version the service gave it
/// (VOICE-01: 目录由后端下发并带版本号).
class VoiceCatalogSnapshot {
  const VoiceCatalogSnapshot({required this.version, required this.voices});
  final String version;
  final List<VoiceOption> voices;
}

/// Where a catalog comes from. The bundled one ships with the app as the
/// fallback; the service delivers one that stands in for it (VOICE-01).
abstract class VoiceCatalogSource {
  Future<VoiceCatalogSnapshot> load();
}

/// The catalog compiled into this build, mapped by Vidu environment. It never
/// consults [ActiveVoiceCatalog], so it stays the plain bundled fallback.
class BundledVoiceCatalogSource implements VoiceCatalogSource {
  const BundledVoiceCatalogSource(this.platform);
  final ViduPlatform platform;
  @override
  Future<VoiceCatalogSnapshot> load() async => VoiceCatalogSnapshot(
    version: bundledCatalogVersion,
    voices: switch (platform) {
      ViduPlatform.cn => officialVoices,
      ViduPlatform.intl => intlVoices,
    },
  );
}

/// The version the bundled fallback travels under: not a service version.
const bundledCatalogVersion = 'bundled';

/// The catalog the service last delivered. `voicesFor`, `findVoice` and
/// `isCompatibleVoice` read it before the bundled fallback, so pages keep their
/// code while the application layer swaps the source (VOICE-01). The
/// application layer installs it after a fetch and resets it when the login
/// ends; tests install their own.
class ActiveVoiceCatalog {
  ActiveVoiceCatalog._();
  static VoiceCatalogSnapshot? _snapshot;

  /// What the service last delivered, `null` while only the bundle is in use.
  static VoiceCatalogSnapshot? get installed => _snapshot;

  static void install(VoiceCatalogSnapshot snapshot) => _snapshot = snapshot;
  static void reset() => _snapshot = null;
}

/// Realtime voices published for one Vidu environment: what the service last
/// delivered when it has, otherwise the bundled catalog for that environment.
/// The hosted service delivers the global catalog (VOICE-01: 以 Vidu 国际站为准).
List<VoiceOption> voicesFor(ViduPlatform platform) {
  final delivered = ActiveVoiceCatalog.installed;
  if (delivered != null) return delivered.voices;
  return switch (platform) {
    ViduPlatform.cn => officialVoices,
    ViduPlatform.intl => intlVoices,
  };
}

VoiceOption? findVoice(
  VoiceProvider provider,
  String id, {
  ViduPlatform? platform,
}) {
  for (final voice in voicesFor(platform ?? buildPlatform)) {
    if (voice.provider == provider && voice.id == id) return voice;
  }
  return null;
}

// Earlier releases offered these Qwen voices. Preserve saved preferences while
// making their absence from the current public catalog visible in the picker.
bool isCompatibleVoice(
  VoiceProvider provider,
  String id, {
  ViduPlatform? platform,
}) =>
    findVoice(provider, id, platform: platform) != null ||
    (provider == VoiceProvider.qwenOmni && {'Cherry', 'Chelsie'}.contains(id));
