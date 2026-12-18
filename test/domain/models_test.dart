import 'package:flutter_test/flutter_test.dart';
import 'package:xiaoyu/domain/models.dart';

void main() {
  const c = Character(
    id: 'c',
    name: '小遇',
    persona: ' original\ntext ',
    avatarId: 'a',
    assetStatus: 'success',
  );
  test('character roundtrip retains stable IDs and original persona', () {
    final changed = c.copyWith(
      summary: 'intro',
      imagePath: 'photo.png',
      voice: 'Cherry',
      greeting: 'hello',
      memory: true,
      sourceImageUrl: 'https://example.invalid/a.png',
      officialRoleId: 'official',
    );
    expect(Character.fromJson(changed.toJson()).toJson(), changed.toJson());
    // A snapshot an older version wrote keeps reading: keys this version no
    // longer writes are ignored, never guessed at.
    expect(
      Character.fromJson({
        ...changed.toJson(),
        'credentialId': 'old-credential',
        'unknownKey': true,
      }).toJson(),
      changed.toJson(),
    );
    // The session body itself is the service's to assemble now; what the app
    // owes it is a character whose fields survive the round trip whole.
    validateCharacterDetails(changed);
    expect(changed.greeting, 'hello');
    expect(changed.id, c.id);
    expect(changed.persona, c.persona);
  });
  test('invalid lengths reject without truncating user data', () {
    for (final bad in [
      c.copyWith(name: ''),
      c.copyWith(name: 'a' * 31),
      c.copyWith(persona: 'a' * 50001),
      c.copyWith(greeting: 'a' * 201),
      c.copyWith(voice: ''),
    ]) {
      expect(() => validateCharacterDetails(bad), throwsA(isA<AppFailure>()));
    }
    // A 50,000-character persona is accepted as written, never trimmed.
    validateCharacterDetails(c.copyWith(persona: 'a' * 50000));
  });
  test('call snapshots preserve readiness and identity when updating', () {
    final s =
        CallSnapshot(
          callId: 'call',
          character: c,
          phase: CallPhase.joining,
        ).copyWith(
          phase: CallPhase.connected,
          serverCallId: 'srv-call',
          controlReady: true,
          joined: true,
          published: true,
          audioReady: true,
          firstFrame: true,
          video: const RemoteVideo('room', 1),
          muted: true,
          route: 'earpiece',
          error: 'network',
          readyAt: DateTime.utc(2026),
          voice: 'Cherry',
          endReason: 'user_end',
        );
    final copy = s.copyWith();
    expect(copy.active && copy.interactive, isTrue);
    expect(copy.callId, 'call');
    expect(copy.serverCallId, 'srv-call');
    expect(copy.endReason, 'user_end');
    expect(copy.video!.uid, 1);
    expect(copy.voice, 'Cherry');
    expect(copy.muted, isTrue);
    expect(copy.readyAt, s.readyAt);
    expect(() => jsonObject('bad'), throwsA(isA<AppFailure>()));
    expect(const AppFailure('network').toString(), 'AppFailure(network)');
  });
}
