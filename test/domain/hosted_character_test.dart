import 'package:flutter_test/flutter_test.dart';
import 'package:xiaoyu/domain/hosted_character.dart';
import 'package:xiaoyu/domain/models.dart';
import 'package:xiaoyu/domain/voice_catalog.dart';

// The wire shape is pre-written from docs/BACKEND_CONTRACT_PROPOSAL.md §2 and is
// re-checked against contracts/openapi.yaml once the service lands it.
Json wire({
  String id = 'srv-role-1',
  int revision = 3,
  String assetStatus = AssetStatuses.success,
  String? avatarId,
  String? officialCharacterId,
}) => {
  'id': id,
  'revision': revision,
  'name': '小遇',
  'summary': 'A quiet moment.',
  'prompt': 'A kind companion.',
  'opening_prompt': 'hello',
  'action_style': 'gentle',
  'voice': {'provider': 'qwen_omni', 'voice_id': 'Serena'},
  'image_id': 'image-1',
  if (avatarId != null) 'avatar_id': avatarId else 'avatar_id': 'asset-1',
  'avatar_status': assetStatus,
  'official_character_id': ?officialCharacterId,
};

void main() {
  const role = HostedCharacter(
    id: 'srv-role-1',
    revision: 3,
    name: '小遇',
    prompt: 'A kind companion.',
    summary: 'A quiet moment.',
    openingPrompt: 'hello',
    actionStyle: 'gentle',
    voice: VoiceSelection(VoiceProvider.qwenOmni, 'Serena'),
    imageId: 'image-1',
    avatarId: 'asset-1',
    assetStatus: AssetStatuses.success,
  );

  group('field limits (PRD §13.1)', () {
    test('accepts every allowed length without truncating user text', () {
      validateHostedCharacter(
        role.copyWith(
          name: 'b' * 30,
          prompt: 'a' * 50000,
          openingPrompt: 'c' * 200,
        ),
      );
      expect(role.copyWith(prompt: 'a' * 50000).prompt.length, 50000);
    });
    test('rejects missing or overlong fields', () {
      for (final bad in [
        role.copyWith(name: ''),
        role.copyWith(name: ' '),
        role.copyWith(name: 'a' * 31),
        role.copyWith(prompt: ''),
        role.copyWith(prompt: 'a' * 50001),
        role.copyWith(openingPrompt: 'a' * 201),
        role.copyWith(voice: const VoiceSelection(VoiceProvider.qwenOmni, '')),
      ]) {
        expect(
          () => validateHostedCharacter(bad),
          throwsA(isA<AppFailure>()),
          reason: bad.name,
        );
      }
    });
    test('rejects an incompatible voice combination', () {
      // A doubao-only voice cannot ride a qwen session (VOICE-01).
      expect(
        () => validateHostedCharacter(
          role.copyWith(
            voice: const VoiceSelection(
              VoiceProvider.qwenOmni,
              'zh_female_vv_uranus_bigtts',
            ),
          ),
        ),
        throwsA(
          isA<AppFailure>().having((e) => e.code, 'code', 'voiceInvalid'),
        ),
      );
      // A compatible pair survives on its own environment and on the catalog
      // the hosted service delivers.
      validateHostedCharacter(
        role.copyWith(
          voice: const VoiceSelection(
            VoiceProvider.doubao,
            'en_female_stokie_uranus_bigtts',
          ),
          avatarId: '',
          officialCharacterId: 'official-1',
          assetStatus: AssetStatuses.success,
        ),
      );
      // Ids earlier releases offered stay valid (see isCompatibleVoice).
      validateHostedCharacter(
        role.copyWith(
          voice: const VoiceSelection(VoiceProvider.qwenOmni, 'Cherry'),
        ),
      );
    });
  });

  group('server identity semantics (PRD ID-01/ID-02)', () {
    test('wire parse demands a non-empty server id and a revision', () {
      expect(HostedCharacter.fromWire(wire()).id, 'srv-role-1');
      for (final bad in [wire(id: ''), wire()..remove('revision')]) {
        expect(
          () => HostedCharacter.fromWire(bad),
          throwsA(isA<AppFailure>().having((e) => e.code, 'code', 'protocol')),
        );
      }
    });
    test('asset rebuilds and voice edits never move the character id', () {
      final rebuilt = role.copyWith(
        imageId: 'image-2',
        avatarId: 'asset-2',
        assetStatus: AssetStatuses.processing,
        voice: const VoiceSelection(VoiceProvider.qwenOmni, 'Tina'),
      );
      expect(rebuilt.id, role.id);
      expect(rebuilt.revision, 3);
    });
    test('a local draft carries no server id until the service answers', () {
      const draft = CharacterDraft(
        name: '小遇',
        prompt: 'A kind companion.',
        voice: VoiceSelection(VoiceProvider.qwenOmni, 'Serena'),
        avatarId: 'asset-1',
      );
      expect(draft.id, isEmpty);
      expect(() => validateCharacterDraft(draft), returnsNormally);
      // The service, not the client, mints the id: a draft can never be sent
      // claiming one.
      expect(draft.toJson().containsKey('id'), isFalse);
    });
    test('an own asset and an official source are exclusive', () {
      expect(
        () => validateCharacterDraft(
          const CharacterDraft(
            name: '小遇',
            prompt: 'p',
            voice: VoiceSelection(VoiceProvider.qwenOmni, 'Serena'),
            avatarId: 'asset-1',
            officialCharacterId: 'official-1',
          ),
        ),
        throwsA(isA<AppFailure>()),
      );
    });
    test(
      'readiness needs saved fields and a ready asset or official source',
      () {
        expect(role.ready, isTrue);
        expect(
          role.copyWith(assetStatus: AssetStatuses.processing).ready,
          isFalse,
        );
        expect(
          role.copyWith(avatarId: '', assetStatus: AssetStatuses.draft).ready,
          isFalse,
        );
        expect(
          role
              .copyWith(
                avatarId: '',
                assetStatus: AssetStatuses.success,
                officialCharacterId: 'official-1',
              )
              .ready,
          isTrue,
        );
      },
    );
  });

  group('wire and cache roundtrip', () {
    test('wire parse maps the catalog fields and official source', () {
      final parsed = HostedCharacter.fromWire(
        wire(
          assetStatus: AssetStatuses.processing,
          officialCharacterId: 'official-1',
          avatarId: '',
        ),
      );
      expect(parsed.openingPrompt, 'hello');
      expect(parsed.actionStyle, 'gentle');
      expect(parsed.summary, 'A quiet moment.');
      expect(parsed.imageId, 'image-1');
      expect(parsed.avatarId, isEmpty);
      expect(parsed.assetStatus, AssetStatuses.processing);
      expect(parsed.officialCharacterId, 'official-1');
      expect(parsed.voice.provider, VoiceProvider.qwenOmni);
      expect(parsed.voice.id, 'Serena');
    });
    test('wire parse refuses a status word the contract has not promised', () {
      expect(
        () => HostedCharacter.fromWire(wire(assetStatus: 'sorta-done')),
        throwsA(isA<AppFailure>().having((e) => e.code, 'code', 'protocol')),
      );
    });
    test('cache roundtrip keeps every field', () {
      expect(HostedCharacter.fromJson(role.toJson()).toJson(), role.toJson());
    });
  });

  group('asset status vocabulary', () {
    test('terminal states end polling, in-flight ones need a query', () {
      expect(AssetStatuses.terminal(AssetStatuses.success), isTrue);
      expect(AssetStatuses.terminal(AssetStatuses.failed), isTrue);
      expect(AssetStatuses.terminal(AssetStatuses.processing), isFalse);
      for (final waiting in [AssetStatuses.created, AssetStatuses.processing]) {
        expect(AssetStatuses.pending(waiting), isTrue);
      }
      for (final local in [
        AssetStatuses.draft,
        AssetStatuses.uploading,
        AssetStatuses.uploadUnknown,
        AssetStatuses.uploadFailed,
        '',
      ]) {
        expect(AssetStatuses.pending(local), isFalse);
        expect(AssetStatuses.terminal(local), isFalse);
      }
      expect(AssetStatuses.uncertain(AssetStatuses.uploadUnknown), isTrue);
      expect(AssetStatuses.uncertain(AssetStatuses.uploading), isTrue);
      expect(AssetStatuses.uncertain(AssetStatuses.uploadFailed), isFalse);
    });
    test('only the server words may arrive from the service', () {
      expect(AssetStatuses.serverWords, {
        AssetStatuses.created,
        AssetStatuses.processing,
        AssetStatuses.success,
        AssetStatuses.failed,
      });
    });
  });
}
