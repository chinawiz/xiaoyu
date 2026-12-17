import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:xiaoyu/domain/hosted_character.dart';
import 'package:xiaoyu/domain/models.dart' show AppFailure;
import 'package:xiaoyu/presentation/avatar_status_sync.dart';

const pending = HostedCharacter(
  id: 'role',
  revision: 1,
  name: 'Saved',
  prompt: 'Persona',
  imagePath: 'photo.png',
  avatarId: 'asset',
  assetStatus: AssetStatuses.processing,
);

class _Fixture {
  _Fixture() {
    sync = AvatarStatusSync(
      owner: () => owner,
      refresh: (c) {
        queries.add(c);
        return query(c);
      },
    );
  }
  String? owner = 'user-1';
  final queries = <HostedCharacter>[];
  Future<HostedCharacter> Function(HostedCharacter) query = (c) async => c;
  late final AvatarStatusSync sync;
  Future<void> close() async {
    sync.dispose();
  }
}

void main() {
  _Fixture open() {
    final fixture = _Fixture();
    addTearDown(fixture.close);
    return fixture;
  }

  testWidgets(
    'home polls saved processing assets and stops at success or failure',
    (tester) async {
      final f = open();
      f.sync.update([
        pending,
        pending.copyWith(
          id: 'second',
          avatarId: 'second-asset',
          assetStatus: AssetStatuses.created,
        ),
      ]);
      await tester.pump();
      expect(f.queries, isEmpty);
      f.sync.setActive(true);
      await tester.pump();
      expect(f.queries, hasLength(2));
      f.query = (c) async => c.copyWith(
        assetStatus: c.id == 'role'
            ? AssetStatuses.success
            : AssetStatuses.failed,
      );
      await tester.pump(const Duration(seconds: 3));
      expect(f.queries, hasLength(4));
      await tester.pump(const Duration(minutes: 3));
      expect(f.queries, hasLength(4));
    },
  );

  testWidgets(
    'background cancels polling and returning home queries immediately',
    (tester) async {
      final f = open();
      f.sync.update([pending]);
      f.sync.setActive(true);
      await tester.pump();
      expect(f.queries, hasLength(1));
      f.sync.setActive(false);
      await tester.pump(const Duration(seconds: 30));
      expect(f.queries, hasLength(1));
      f.sync.setActive(true);
      await tester.pump();
      expect(f.queries, hasLength(2));
      f.sync.setActive(true);
      await tester.pump();
      expect(f.queries, hasLength(2));
    },
  );

  testWidgets(
    'slow GETs never overlap and repeated stream updates do not restart them',
    (tester) async {
      final f = open();
      final response = Completer<HostedCharacter>();
      f.query = (_) => response.future;
      f.sync.update([pending]);
      f.sync.setActive(true);
      await tester.pump();
      for (var i = 0; i < 5; i++) {
        f.sync.update([pending.copyWith(name: 'Changed $i')]);
        await tester.pump(const Duration(seconds: 3));
      }
      expect(f.queries, hasLength(1));
      response.complete(pending);
      await tester.pump();
      f.query = (c) async => c.copyWith(assetStatus: AssetStatuses.success);
      await tester.pump(const Duration(seconds: 3));
      expect(f.queries, hasLength(2));
    },
  );

  testWidgets(
    'forty failed GETs exhaust the window; resume starts a new window',
    (tester) async {
      final f = open();
      f.query = (_) async => throw const AppFailure('network');
      f.sync.update([pending]);
      f.sync.setActive(true);
      await tester.pump();
      for (var i = 1; i < 40; i++) {
        f.sync.update([pending.copyWith(name: 'Edit $i')]);
        await tester.pump(const Duration(seconds: 3));
      }
      expect(f.queries, hasLength(40));
      await tester.pump(const Duration(minutes: 10));
      expect(f.queries, hasLength(40));
      f.sync.setActive(false);
      f.sync.setActive(true);
      await tester.pump();
      expect(f.queries, hasLength(41));
    },
  );

  testWidgets(
    'only pending assets with known IDs are queried, and only while signed in',
    (tester) async {
      final f = open();
      f.sync.update([
        pending.copyWith(assetStatus: AssetStatuses.draft, avatarId: ''),
        pending.copyWith(id: 'ready', assetStatus: AssetStatuses.success),
        pending.copyWith(id: 'failed', assetStatus: AssetStatuses.failed),
        pending.copyWith(
          id: 'upload',
          assetStatus: AssetStatuses.uploading,
          avatarId: '',
        ),
        pending,
      ]);
      f.sync.setActive(true);
      await tester.pump();
      expect(f.queries.map((c) => c.id), ['role']);
      // Signed out: nothing is queried, whatever the cache last held.
      f.owner = null;
      await tester.pump(const Duration(seconds: 3));
      expect(f.queries, hasLength(1));
      // The login is back; the loop starts a fresh window for the same asset.
      f.owner = 'user-1';
      f.sync.setActive(false);
      f.sync.setActive(true);
      await tester.pump();
      expect(f.queries.last.id, 'role');
    },
  );

  testWidgets(
    'deletion and photo replacement ignore late progress and stop old polling',
    (tester) async {
      final f = open();
      final response = Completer<HostedCharacter>();
      f.query = (_) => response.future;
      f.sync.update([pending]);
      f.sync.setActive(true);
      await tester.pump();
      f.sync.update([
        pending.copyWith(
          imagePath: 'new.png',
          avatarId: '',
          assetStatus: AssetStatuses.draft,
        ),
      ]);
      response.complete(pending.copyWith(assetStatus: AssetStatuses.success));
      await tester.pump();
      await tester.pump(const Duration(seconds: 9));
      expect(f.queries, hasLength(1));
      f.query = (c) async => c;
      f.sync.update([
        pending.copyWith(
          avatarId: 'new-asset',
          imagePath: 'new.png',
          assetStatus: AssetStatuses.created,
        ),
      ]);
      await tester.pump();
      expect(f.queries, hasLength(2));
      expect(f.queries.last.avatarId, 'new-asset');
      f.sync.update([]);
      await tester.pump(const Duration(seconds: 9));
      expect(f.queries, hasLength(2));
    },
  );

  testWidgets('disposal during GET cancels all future activity', (
    tester,
  ) async {
    final f = open();
    final response = Completer<HostedCharacter>();
    f.query = (_) => response.future;
    f.sync.update([pending]);
    f.sync.setActive(true);
    await tester.pump();
    f.sync.dispose();
    response.complete(pending);
    f.sync.update([pending.copyWith(id: 'new')]);
    f.sync.setActive(true);
    await tester.pump(const Duration(minutes: 5));
    expect(f.queries, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a new saved role wakes the loop; repeated processing does not spin',
    (tester) async {
      final f = open();
      f.sync.setActive(true);
      await tester.pump();
      f.sync.update([pending]);
      await tester.pump();
      for (var i = 0; i < 10; i++) {
        f.sync.update([pending]);
        await tester.pump();
      }
      expect(f.queries, hasLength(1));
      await tester.pump(const Duration(seconds: 3));
      expect(f.queries, hasLength(2));
    },
  );
}
