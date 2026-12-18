import 'package:flutter_test/flutter_test.dart';
import 'package:xiaoyu/domain/models.dart';
import 'package:xiaoyu/domain/vidu_platform.dart';
import 'package:xiaoyu/domain/voice_catalog.dart';

const character = Character(
  id: 'role',
  name: 'Role',
  persona: 'Persona',
  avatarId: 'asset',
  assetStatus: 'success',
);
const overseas = 'en_male_adam-imitation_uranus_bigtts';
const mainland = 'zh_female_vv_uranus_bigtts';
const shared = 'en_female_stokie_uranus_bigtts';

List<String> ids(ViduPlatform platform, VoiceProvider provider) =>
    voicesFor(platform)
        .where((v) => v.provider == provider)
        .map((v) => v.id)
        .toList();

void main() {
  test('the build targets China unless VIDU_PLATFORM selects global', () {
    expect(buildPlatform, ViduPlatform.cn);
    expect(ViduPlatform.named('cn'), ViduPlatform.cn);
    expect(ViduPlatform.named('intl'), ViduPlatform.intl);
    expect(() => ViduPlatform.named('overseas'), throwsArgumentError);
  });

  test('each environment owns its hosts and Doubao text dialogue', () {
    expect(ViduPlatform.cn.apiHost, 'api.vidu.cn');
    expect(ViduPlatform.cn.catalogHost, 'service.vidu.cn');
    expect(ViduPlatform.cn.doubaoTextChat, isFalse);
    expect(ViduPlatform.intl.apiHost, 'api.vidu.com');
    expect(ViduPlatform.intl.catalogHost, 'service.vidu.com');
    expect(ViduPlatform.intl.doubaoTextChat, isTrue);
  });

  test('environments share Qwen voices and keep separate Doubao catalogs', () {
    final qwen = ids(ViduPlatform.cn, VoiceProvider.qwenOmni);
    expect(qwen, hasLength(56));
    expect(ids(ViduPlatform.intl, VoiceProvider.qwenOmni), qwen);
    final domestic = ids(ViduPlatform.cn, VoiceProvider.doubao);
    final global = ids(ViduPlatform.intl, VoiceProvider.doubao);
    expect(domestic, hasLength(293));
    expect(global, hasLength(66));
    // Two voices are published in both catalogs; the rest are exclusive.
    expect(domestic.toSet().intersection(global.toSet()), {
      shared,
      'zh_female_liuchangnv_uranus_bigtts',
    });
    expect(findVoice(VoiceProvider.doubao, overseas), isNull);
    expect(
      findVoice(VoiceProvider.doubao, overseas, platform: ViduPlatform.intl),
      isNotNull,
    );
    expect(
      findVoice(VoiceProvider.doubao, mainland, platform: ViduPlatform.intl),
      isNull,
    );
    expect(findVoice(VoiceProvider.doubao, shared), isNotNull);
    expect(
      findVoice(VoiceProvider.doubao, shared, platform: ViduPlatform.intl),
      isNotNull,
    );
    expect(
      findVoice(VoiceProvider.qwenOmni, 'Serena', platform: ViduPlatform.intl),
      isNotNull,
    );
  });

  test('a voice is only valid in its own environment before paid creation', () {
    final global = character.copyWith(
      voiceProvider: VoiceProvider.doubao,
      voice: overseas,
    );
    final domestic = character.copyWith(
      voiceProvider: VoiceProvider.doubao,
      voice: mainland,
    );
    final invalid = isA<AppFailure>().having(
      (e) => e.code,
      'code',
      'voiceInvalid',
    );
    // The call session is the service's to assemble now; what the app owes it
    // is a voice that is valid in its own environment, checked before the
    // paid creation goes out.
    expect(() => validateCharacterDetails(global), throwsA(invalid));
    expect(
      () => validateCharacterDetails(domestic, platform: ViduPlatform.intl),
      throwsA(invalid),
    );
    expect(
      () => validateCharacterDetails(global, platform: ViduPlatform.intl),
      returnsNormally,
      reason: 'a global voice is valid globally',
    );
    expect(() => validateCharacterDetails(domestic), returnsNormally);
    expect(
      isCompatibleVoice(
        VoiceProvider.qwenOmni,
        'Chelsie',
        platform: ViduPlatform.intl,
      ),
      isTrue,
    );
  });
}
