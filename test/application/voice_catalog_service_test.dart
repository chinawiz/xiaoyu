import 'package:flutter_test/flutter_test.dart';
import 'package:xiaoyu/application/voice_catalog.dart';
import 'package:xiaoyu/domain/hosted_character.dart';
import 'package:xiaoyu/domain/hosted_ports.dart';
import 'package:xiaoyu/domain/models.dart';
import 'package:xiaoyu/domain/vidu_platform.dart';
import 'package:xiaoyu/domain/voice_catalog.dart';

import '../support/fake_hosted_api.dart';

class _Session implements HostedSession {
  _Session(this.api);
  final FakeHostedApi api;
  @override
  String? accountId = 'user-1';
  @override
  Future<T> authorized<T>(Future<T> Function(String accessToken) call) async {
    if (accountId == null) throw const AppFailure('unauthorized');
    return call('access-$accountId');
  }
}

void main() {
  late FakeHostedApi api;
  late _Session session;
  late VoiceCatalogService service;
  setUp(() {
    ActiveVoiceCatalog.reset();
    api = FakeHostedApi();
    session = _Session(api);
    service = VoiceCatalogService(api: api, session: session);
  });
  tearDown(ActiveVoiceCatalog.reset);

  test(
    'a delivery installs the versioned catalog the pages then see',
    () async {
      api.voiceCatalog = const VoiceCatalogSnapshot(
        version: '2026-12',
        voices: [
          VoiceOption(
            provider: VoiceProvider.doubao,
            id: 'delivered-1',
            name: '新声',
            description: '下发',
            languages: '英语',
            languageSummary: '英语',
          ),
        ],
      );
      final installed = await service.refresh();
      expect(installed!.version, '2026-12');
      expect(voicesFor(ViduPlatform.intl).single.id, 'delivered-1');
      expect(findVoice(VoiceProvider.doubao, 'delivered-1'), isNotNull);
      expect(api.voicesQueries, ['access-user-1']);
    },
  );

  test('a failed or refused delivery keeps the bundled fallback', () async {
    api.voicesFailure = const AppFailure('network');
    expect(await service.refresh(), isNull);
    expect(voicesFor(ViduPlatform.intl), same(intlVoices));
    expect(voicesFor(ViduPlatform.cn), same(officialVoices));
    // And being signed out never installs anything either.
    session.accountId = null;
    expect(await service.refresh(), isNull);
    expect(ActiveVoiceCatalog.installed, isNull);
  });

  test(
    'an earlier delivery survives a later failure and reset clears it',
    () async {
      api.voiceCatalog = VoiceCatalogSnapshot(
        version: 'v1',
        voices: const [
          VoiceOption(
            provider: VoiceProvider.doubao,
            id: 'delivered-1',
            name: '新声',
            description: '下发',
            languages: '英语',
            languageSummary: '英语',
          ),
        ],
      );
      expect((await service.refresh())!.version, 'v1');
      api.voicesFailure = const AppFailure('network');
      expect((await service.refresh())!.version, 'v1');
      service.reset();
      expect(ActiveVoiceCatalog.installed, isNull);
      expect(voicesFor(ViduPlatform.intl), same(intlVoices));
    },
  );

  test(
    'an empty delivery counts as absent; the bundled catalog keeps serving',
    () async {
      // A service with no words yet must not blank the picker (VOICE-01: the
      // bundled fallback stands until a delivery holds).
      api.voiceCatalog = const VoiceCatalogSnapshot(version: 'v0', voices: []);
      expect((await service.refresh())!.version, 'v0');
      expect(ActiveVoiceCatalog.installed, isNull);
      expect(voicesFor(ViduPlatform.intl), same(intlVoices));
      expect(voicesFor(ViduPlatform.cn), same(officialVoices));
    },
  );

  test('official characters stay behind the same port seam', () async {
    api.officialCatalog = const OfficialCharacterCatalog(
      version: 'ov',
      items: [OfficialCharacterEntry(id: 'official-1', name: '官方形象')],
    );
    // The catalog service carries the login for its API; the official catalog
    // is fetched by whatever page needs it, through the same fake.
    final catalog = await session.authorized(
      (token) => api.officialCharacters(token),
    );
    expect(catalog.version, 'ov');
    expect(catalog.items.single.name, '官方形象');
  });
}
