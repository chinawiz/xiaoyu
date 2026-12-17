import 'package:flutter_test/flutter_test.dart';
import 'package:xiaoyu/domain/hosted_character.dart';
import 'package:xiaoyu/domain/models.dart';
import 'package:xiaoyu/domain/voice_catalog.dart';

import 'fake_hosted_api.dart';

const voice = VoiceSelection(VoiceProvider.qwenOmni, 'Serena');

CharacterDraft draft([String avatarId = '']) => CharacterDraft(
  name: '小遇',
  prompt: 'A kind companion.',
  voice: voice,
  avatarId: avatarId,
);

void main() {
  late FakeHostedApi fake;
  setUp(() => fake = FakeHostedApi());

  test(
    'avatar state walks created → processing → success, shared by all askers',
    () async {
      final created = await fake.createAvatar('access-1', 'image-1');
      // The creation response itself is not readiness (CHAR-03).
      expect(created.status, AssetStatuses.created);
      final statuses = [
        await fake.avatarStatus('access-1', created.avatarId),
        await fake.avatarStatus('access-1', created.avatarId),
        await fake.avatarStatus('access-1', created.avatarId),
        // Past the end the answer stays at the terminal word.
        await fake.avatarStatus('access-1', created.avatarId),
      ];
      expect(statuses.map((s) => s.status), [
        AssetStatuses.created,
        AssetStatuses.processing,
        AssetStatuses.success,
        AssetStatuses.success,
      ]);
      expect(fake.statusQueries, everyElement(created.avatarId));
    },
  );

  test(
    'a created character rides its asset script and gains a revision',
    () async {
      final asset = await fake.createAvatar('access-1', 'image-1');
      final character = await fake.createCharacter(
        'access-1',
        draft(asset.avatarId),
      );
      expect(character.id, 'srv-role-1');
      expect(character.avatarId, asset.avatarId);
      expect(character.assetStatus, AssetStatuses.created);
      expect(character.revision, 1);
      expect((await fake.characters('access-1')).single.id, character.id);

      final updated = await fake.updateCharacter(
        'access-1',
        character.id,
        const CharacterPatch(name: 'Renamed'),
      );
      expect(updated.name, 'Renamed');
      expect(updated.revision, 2);
      expect(fake.updateCalls.single.$1, character.id);
    },
  );

  test('a sixth character is refused; five is the configured limit', () async {
    expect(fake.maxCharacters, 5);
    for (var i = 0; i < fake.maxCharacters; i++) {
      await fake.createCharacter('access-1', draft());
    }
    await expectLater(
      fake.createCharacter('access-1', draft()),
      throwsA(
        isA<AppFailure>().having((e) => e.code, 'code', 'tooManyCharacters'),
      ),
    );
    expect(fake.charactersById, hasLength(5));
    // Raising the configured ceiling lifts the refusal, as the service would.
    fake.maxCharacters = 6;
    expect((await fake.createCharacter('access-1', draft())).id, isNotEmpty);
  });

  test('deleting a character leaves shared assets queryable', () async {
    final asset = await fake.createAvatar('access-1', 'image-1');
    final character = await fake.createCharacter(
      'access-1',
      draft(asset.avatarId),
    );
    await fake.deleteCharacter('access-1', character.id);
    expect(await fake.characters('access-1'), isEmpty);
    // The asset itself was not cascade-deleted (CHAR-07).
    expect(
      (await fake.avatarStatus('access-1', asset.avatarId)).status,
      AssetStatuses.created,
    );
    expect(fake.deleteCalls, [character.id]);
    await expectLater(
      fake.deleteCharacter('access-1', character.id),
      throwsA(isA<AppFailure>().having((e) => e.code, 'code', 'notFound')),
    );
  });

  test('each scripted failure reaches its own call', () async {
    fake.charactersFailure = const AppFailure('network', outcomeUnknown: true);
    fake.createFailure = const AppFailure('tooManyCharacters');
    fake.updateFailure = const AppFailure('invalidRequest');
    fake.deleteFailure = const AppFailure('network');
    fake.uploadImageFailure = const AppFailure('imageInvalid');
    fake.createAvatarFailure = const AppFailure(
      'network',
      outcomeUnknown: true,
    );
    fake.statusFailure = const AppFailure('network');
    fake.voicesFailure = const AppFailure('unauthorized');
    fake.officialFailure = const AppFailure('network');
    await expectLater(fake.characters('t'), throwsA(isA<AppFailure>()));
    await expectLater(
      fake.createCharacter('t', draft()),
      throwsA(isA<AppFailure>()),
    );
    await expectLater(
      fake.updateCharacter('t', 'x', const CharacterPatch()),
      throwsA(isA<AppFailure>()),
    );
    await expectLater(
      fake.deleteCharacter('t', 'x'),
      throwsA(isA<AppFailure>()),
    );
    await expectLater(
      fake.uploadImage('t', name: 'a', bytes: [1]),
      throwsA(isA<AppFailure>()),
    );
    await expectLater(fake.createAvatar('t', 'i'), throwsA(isA<AppFailure>()));
    await expectLater(fake.avatarStatus('t', 'a'), throwsA(isA<AppFailure>()));
    await expectLater(fake.voices('t'), throwsA(isA<AppFailure>()));
    await expectLater(fake.officialCharacters('t'), throwsA(isA<AppFailure>()));
    // The recorded requests survive the failures, so a test can assert on what
    // was attempted, not only what came back.
    expect(fake.statusQueries, ['a']);
    expect(fake.voiceCatalog.version, 'fake-voices-1');
  });

  test('unknown ids are refused, scripted shapes are delivered', () async {
    await expectLater(
      fake.character('t', 'missing'),
      throwsA(isA<AppFailure>().having((e) => e.code, 'code', 'notFound')),
    );
    await expectLater(
      fake.avatarStatus('t', 'missing'),
      throwsA(isA<AppFailure>().having((e) => e.code, 'code', 'notFound')),
    );
    fake.voiceCatalog = const VoiceCatalogSnapshot(version: 'v9', voices: []);
    fake.officialCatalog = const OfficialCharacterCatalog(
      version: 'v9',
      items: [OfficialCharacterEntry(id: 'official-1', name: '官方形象')],
    );
    expect((await fake.voices('t')).version, 'v9');
    expect((await fake.officialCharacters('t')).items.single.id, 'official-1');
    expect(fake.voicesQueries, ['t']);
  });

  test('the fake validates drafts like the service would', () async {
    await expectLater(
      fake.createCharacter(
        't',
        CharacterDraft(
          name: 'a' * 31,
          prompt: 'p',
          voice: voice,
          avatarId: 'a',
        ),
      ),
      throwsA(
        isA<AppFailure>().having(
          (e) => e.code,
          'code',
          'characterFieldsIncomplete',
        ),
      ),
    );
    await expectLater(
      fake.createCharacter(
        't',
        CharacterDraft(
          name: 'n',
          prompt: 'p',
          voice: const VoiceSelection(
            VoiceProvider.qwenOmni,
            'zh_female_vv_uranus_bigtts',
          ),
          avatarId: 'a',
        ),
      ),
      throwsA(isA<AppFailure>().having((e) => e.code, 'code', 'voiceInvalid')),
    );
    await expectLater(
      fake.updateCharacter('t', 'x', const CharacterPatch(prompt: '')),
      throwsA(isA<AppFailure>()),
    );
    expect(fake.charactersById, isEmpty);
  });

  test('uploads and creations are recorded with their access token', () async {
    await fake.uploadImage('access-7', name: 'photo', bytes: [1, 2, 3]);
    await fake.createAvatar('access-7', 'image-1');
    await fake.officialCharacters('access-7');
    expect(fake.imageUploads.single.name, 'photo');
    expect(fake.imageUploads.single.bytes, [1, 2, 3]);
    expect(fake.avatarCreations, ['image-1']);
    // Every authorized M3 call recorded the token it carried.
    expect(fake.authorizedCalls.take(2), ['access-7', 'access-7']);
  });
}
