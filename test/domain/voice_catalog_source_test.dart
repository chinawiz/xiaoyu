import 'package:flutter_test/flutter_test.dart';
import 'package:xiaoyu/domain/vidu_platform.dart';
import 'package:xiaoyu/domain/voice_catalog.dart';

const delivered = VoiceOption(
  provider: VoiceProvider.doubao,
  id: 'delivered-doubao-voice',
  name: '新豆包',
  description: '服务端新下发的豆包音色',
  languages: '英语, 西班牙语',
  languageSummary: '英语',
);

void main() {
  tearDown(ActiveVoiceCatalog.reset);

  test(
    'without a delivery the bundled catalog answers per environment',
    () async {
      expect(voicesFor(ViduPlatform.intl), same(intlVoices));
      expect(voicesFor(ViduPlatform.cn), same(officialVoices));
      expect(ActiveVoiceCatalog.installed, isNull);
      final bundled = await const BundledVoiceCatalogSource(ViduPlatform.intl)
          .load();
      expect(bundled.version, bundledCatalogVersion);
      expect(bundled.voices, same(intlVoices));
    },
  );

  test('the delivered catalog stands in for the bundled one until reset', () {
    ActiveVoiceCatalog.install(
      const VoiceCatalogSnapshot(version: 'v2', voices: [delivered]),
    );
    // VOICE-01: what the service delivers is the catalog, on every platform.
    expect(voicesFor(ViduPlatform.intl), [delivered]);
    expect(voicesFor(ViduPlatform.cn), [delivered]);
    expect(
      findVoice(VoiceProvider.doubao, 'delivered-doubao-voice'),
      delivered,
    );
    // A voice only the bundle knows is gone from the picker while the delivery
    // holds.
    expect(findVoice(VoiceProvider.qwenOmni, 'Serena'), isNull);
    ActiveVoiceCatalog.reset();
    expect(voicesFor(ViduPlatform.intl), same(intlVoices));
  });

  test('search and compatibility keep working on delivered entries', () {
    ActiveVoiceCatalog.install(
      const VoiceCatalogSnapshot(version: 'v2', voices: [delivered]),
    );
    expect(delivered.matches('豆包'), isTrue);
    expect(delivered.matches('英语'), isTrue);
    expect(delivered.matches('德语'), isFalse);
    // A delivered pair is compatible; a bundled doubao id cannot ride qwen.
    expect(
      isCompatibleVoice(VoiceProvider.doubao, 'delivered-doubao-voice'),
      isTrue,
    );
    expect(
      isCompatibleVoice(
        VoiceProvider.qwenOmni,
        'zh_female_vv_uranus_bigtts',
        platform: ViduPlatform.intl,
      ),
      isFalse,
    );
    // Earlier releases' qwen ids stay valid even when the delivery omits them.
    expect(isCompatibleVoice(VoiceProvider.qwenOmni, 'Cherry'), isTrue);
  });
}
