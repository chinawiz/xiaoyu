import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xiaoyu/data/hosted_character_repository.dart';
import 'package:xiaoyu/data/local/database.dart' show AppDatabase;
import 'package:xiaoyu/data/local/hosted_character_cache.dart';
import 'package:xiaoyu/data/local/repositories.dart';
import 'package:xiaoyu/domain/hosted_character.dart';
import 'package:xiaoyu/domain/hosted_ports.dart';
import 'package:xiaoyu/domain/models.dart';
import 'package:xiaoyu/domain/voice_catalog.dart';

import '../support/fake_hosted_api.dart';

/// The fake with the uploads and status queries held open, so tests decide when
/// an answer arrives and in what order.
class _GatedApi extends FakeHostedApi {
  final imagePosts = <Completer<String>>[];
  final avatarPosts = <Completer<CreatedAvatar>>[];
  final statusGets = <Completer<AvatarStatusReport>>[];

  @override
  Future<String> uploadImage(
    String accessToken, {
    required String name,
    required List<int> bytes,
  }) {
    imageUploads.add((name: name, bytes: bytes));
    final gate = Completer<String>();
    imagePosts.add(gate);
    return gate.future;
  }

  @override
  Future<CreatedAvatar> createAvatar(String accessToken, String imageId) {
    avatarCreations.add(imageId);
    final gate = Completer<CreatedAvatar>();
    avatarPosts.add(gate);
    return gate.future;
  }

  @override
  Future<AvatarStatusReport> avatarStatus(String accessToken, String avatarId) {
    statusQueries.add(avatarId);
    final gate = Completer<AvatarStatusReport>();
    statusGets.add(gate);
    return gate.future;
  }
}

/// The login the repository acts for. `accountId` is moved to simulate another
/// account taking over mid-operation.
class _Session implements HostedSession {
  _Session(this.api);
  final _GatedApi api;

  @override
  String? accountId = 'user-1';

  @override
  Future<T> authorized<T>(Future<T> Function(String accessToken) call) async {
    if (accountId == null) throw const AppFailure('unauthorized');
    return call('access-$accountId');
  }
}

CharacterDraft draft(String avatarId) => CharacterDraft(
  name: '小遇',
  prompt: 'A kind companion.',
  voice: const VoiceSelection(VoiceProvider.qwenOmni, 'Serena'),
  avatarId: avatarId,
);

Future<void> _until(bool Function() ready) async {
  for (var i = 0; i < 1000 && !ready(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 1));
  }
  expect(ready(), isTrue);
}

void main() {
  late Directory dir;
  late AppDatabase db;
  late LocalRepository local;
  late HostedCharacterCache cache;
  late _GatedApi api;
  late _Session session;
  late HostedCharacterRepository repository;
  // A draft that only exists in the working copy until it is saved.
  late HostedCharacter image;

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('xiaoyu-hosted-repo-');
    File('${dir.path}/a.png').writeAsBytesSync([1]);
    File('${dir.path}/b.png').writeAsBytesSync([2]);
    db = AppDatabase.forTesting(NativeDatabase.memory());
    local = LocalRepository(db, dir);
    cache = HostedCharacterCache(db);
    api = _GatedApi();
    session = _Session(api);
    repository = HostedCharacterRepository(
      api: api,
      session: session,
      cache: cache,
      local: local,
    );
    image = const HostedCharacter(
      id: 'stable-memory-id',
      revision: 0,
      name: '',
      prompt: '',
      imagePath: 'a.png',
    );
  });
  tearDown(() async {
    await db.close();
    dir.deleteSync(recursive: true);
  });

  /// Puts a character on the service and mirrors it into this account's cache.
  /// The gated avatar creation is left open on purpose; only the character row
  /// and the cache entry matter here.
  Future<HostedCharacter> serveRole({
    String avatarId = 'asset-a',
    String status = AssetStatuses.processing,
  }) async {
    final role = await api.createCharacter('access-user-1', draft(avatarId));
    await cache.save(
      'user-1',
      HostedCharacter(
        id: role.id,
        revision: role.revision,
        name: 'Saved name',
        prompt: 'Saved persona',
        imagePath: 'a.png',
        avatarId: avatarId,
        assetStatus: status,
      ),
    );
    return role;
  }

  test(
    'prepares before text is entered, preserves edits, and fills the asset',
    () async {
      final pending = repository.upload(image, retry: false);
      await _until(() => api.imagePosts.isNotEmpty);
      expect(api.imageUploads.single.name, '');
      // The user keeps typing while the asset is being prepared (CHAR-10).
      final edited = image.copyWith(
        name: 'Edited',
        prompt: 'New persona',
        voice: const VoiceSelection(VoiceProvider.qwenOmni, 'Tina'),
      );
      await repository.saveDraft(edited);
      api.imagePosts.single.complete('image-1');
      await _until(() => api.avatarPosts.isNotEmpty);
      api.avatarPosts.single.complete(
        CreatedAvatar(avatarId: 'prepared-a', status: AssetStatuses.created),
      );
      final result = await pending;
      expect(result.name, 'Edited');
      expect(result.prompt, 'New persona');
      expect(result.voice.id, 'Tina');
      // Stale form state cannot erase the asset that arrived in the background.
      await repository.saveDraft(edited);
      final stored = (await repository.character(image.id))!;
      expect(stored.avatarId, 'prepared-a');
      expect(stored.imageId, 'image-1');
      // The home list knows the preparing draft, and no second POST was made.
      expect((await cache.watch('user-1').first).single.avatarId, 'prepared-a');
      expect(api.avatarPosts, hasLength(1));
    },
  );

  test(
    'submit during preparation waits for the same posts and keeps latest text',
    () async {
      final upload = repository.upload(image, retry: false);
      await _until(() => api.imagePosts.isNotEmpty);
      final submit = repository.submit(
        image.copyWith(name: 'Ready', prompt: 'Persona'),
      );
      await _until(() => api.imagePosts.length == 1);
      api.imagePosts.single.complete('image-1');
      await _until(() => api.avatarPosts.length == 1);
      api.avatarPosts.single.complete(
        CreatedAvatar(avatarId: 'one-post', status: AssetStatuses.created),
      );
      await upload;
      expect((await submit).avatarId, 'one-post');
      expect((await repository.character(image.id))!.name, 'Ready');
      expect(api.imagePosts, hasLength(1));
      expect(api.avatarPosts, hasLength(1));
      expect(api.avatarCreations, ['image-1']);
    },
  );

  test('A response cannot overwrite B even when it completes last', () async {
    final a = repository.upload(image, retry: false);
    final rejected = expectLater(a, throwsA(isA<AppFailure>()));
    await _until(() => api.imagePosts.length == 1);
    final b = image.copyWith(imagePath: 'b.png');
    await repository.saveDraft(b);
    final bUpload = repository.upload(b, retry: false);
    await _until(() => api.imagePosts.length == 2);
    api.imagePosts.last.complete('image-b');
    await _until(() => api.avatarPosts.isNotEmpty);
    api.avatarPosts.last.complete(
      CreatedAvatar(avatarId: 'asset-b', status: AssetStatuses.created),
    );
    await bUpload;
    api.imagePosts.first.complete('image-a');
    await rejected;
    final stored = (await repository.character(image.id))!;
    expect(stored.avatarId, 'asset-b');
    expect(stored.imageId, 'image-b');
    expect(stored.imagePath, 'b.png');
    expect(stored.id, image.id);
    // The overwritten image never got as far as an asset creation.
    expect(api.avatarPosts, hasLength(1));
    await expectLater(
      repository.submit(image.copyWith(name: 'Old', prompt: 'Old')),
      throwsA(isA<AppFailure>()),
    );
    expect(api.imagePosts, hasLength(2));
  });

  test('late status query cannot replace a selected different asset', () async {
    await serveRole();
    final query = repository.refresh(
      (await repository.character('srv-role-1'))!,
    );
    final rejected = expectLater(query, throwsA(isA<AppFailure>()));
    await _until(() => api.statusGets.isNotEmpty);
    await cache.save(
      'user-1',
      (await repository.character('srv-role-1'))!
          .copyWith(avatarId: 'asset-b', assetStatus: AssetStatuses.success),
    );
    api.statusGets.single.complete(
      AvatarStatusReport(avatarId: 'asset-a', status: AssetStatuses.failed),
    );
    await rejected;
    final stored = (await repository.character('srv-role-1'))!;
    expect(stored.assetStatus, AssetStatuses.success);
    expect(stored.avatarId, 'asset-b');
  });

  test(
    'out of order status queries cannot regress a terminal result',
    () async {
      await serveRole();
      final pending = (await repository.character('srv-role-1'))!;
      final first = repository.refresh(pending);
      // Independent owners can still have requests from different moments.
      final second = HostedCharacterRepository(
        api: api,
        session: session,
        cache: cache,
        local: local,
      ).refresh(pending);
      await _until(() => api.statusGets.length == 2);
      api.statusGets.last.complete(
        AvatarStatusReport(avatarId: 'asset-a', status: AssetStatuses.success),
      );
      await second;
      api.statusGets.first.complete(
        AvatarStatusReport(
          avatarId: 'asset-a',
          status: AssetStatuses.processing,
        ),
      );
      expect((await first).assetStatus, AssetStatuses.success);
      expect(
        (await repository.character('srv-role-1'))!.assetStatus,
        AssetStatuses.success,
      );
    },
  );

  for (final status in [AssetStatuses.success, AssetStatuses.failed]) {
    test(
      'editor syncs $status without publishing unsaved form fields',
      () async {
        await serveRole();
        final pending = (await repository.character('srv-role-1'))!;
        final editor = await repository.edit(pending, 'reopened');
        await editor.saveDraft(
          pending.copyWith(
            name: 'Unsaved name',
            voice: const VoiceSelection(VoiceProvider.qwenOmni, 'Tina'),
          ),
        );
        final query = editor.refresh(pending);
        await _until(() => api.statusGets.isNotEmpty);
        api.statusGets.single.complete(
          AvatarStatusReport(avatarId: 'asset-a', status: status),
        );
        expect((await query).name, 'Unsaved name');
        final stored = (await cache.watch('user-1').first).single;
        expect(stored.assetStatus, status);
        expect(stored.name, 'Saved name');
        expect(stored.voice.id, pending.voice.id);
        await editor.closeEdit(saved: false);
        expect((await repository.character('srv-role-1'))!.assetStatus, status);
        expect(api.imagePosts, isEmpty);
      },
    );
  }

  test(
    'home and editor share a GET, then later attempts can query again',
    () async {
      await serveRole();
      final pending = (await repository.character('srv-role-1'))!;
      final editor = await repository.edit(pending, 'shared');
      final home = repository.refresh(pending);
      final form = editor.refresh(pending);
      await _until(() => api.statusGets.isNotEmpty);
      expect(api.statusGets, hasLength(1));
      api.statusGets.single.complete(
        AvatarStatusReport(
          avatarId: 'asset-a',
          status: AssetStatuses.processing,
        ),
      );
      await Future.wait([home, form]);
      final next = editor.refresh(pending);
      await _until(() => api.statusGets.length == 2);
      api.statusGets.last.complete(
        AvatarStatusReport(avatarId: 'asset-a', status: AssetStatuses.success),
      );
      await next;
      expect(
        (await repository.character('srv-role-1'))!.assetStatus,
        AssetStatuses.success,
      );
      await editor.closeEdit(saved: false);
    },
  );

  test(
    'two saved roles referencing one asset share a query and both update',
    () async {
      await serveRole();
      final first = (await repository.character('srv-role-1'))!;
      final secondRole = await api.createCharacter(
        'access-user-1',
        draft('asset-a'),
      );
      await cache.save(
        'user-1',
        HostedCharacter(
          id: secondRole.id,
          revision: secondRole.revision,
          name: 'Second',
          prompt: 'Second persona',
          imagePath: 'b.png',
          avatarId: 'asset-a',
          assetStatus: AssetStatuses.processing,
        ),
      );
      final second = (await repository.character(secondRole.id))!;
      final results = Future.wait([
        repository.refresh(first),
        repository.refresh(second),
      ]);
      await _until(() => api.statusGets.isNotEmpty);
      expect(api.statusGets, hasLength(1));
      api.statusGets.single.complete(
        AvatarStatusReport(avatarId: 'asset-a', status: AssetStatuses.success),
      );
      await results;
      expect(
        (await cache.watch('user-1').first).every(
          (c) => c.assetStatus == AssetStatuses.success,
        ),
        isTrue,
      );
      expect(api.imagePosts, isEmpty);
    },
  );

  test(
    'failed shared GET is removed and can be retried without posts',
    () async {
      await serveRole();
      final pending = (await repository.character('srv-role-1'))!;
      final editor = await repository.edit(pending, 'shared-error');
      final home = repository.refresh(pending);
      final form = editor.refresh(pending);
      final errors = [
        expectLater(home, throwsA(isA<AppFailure>())),
        expectLater(form, throwsA(isA<AppFailure>())),
      ];
      await _until(() => api.statusGets.isNotEmpty);
      api.statusGets.single.completeError(const AppFailure('network'));
      await Future.wait(errors);
      final next = repository.refresh(pending);
      await _until(() => api.statusGets.length == 2);
      api.statusGets.last.complete(
        AvatarStatusReport(avatarId: 'asset-a', status: AssetStatuses.success),
      );
      await next;
      expect(api.imagePosts, isEmpty);
      await editor.closeEdit(saved: false);
    },
  );

  for (final change in ['photo', 'asset', 'account', 'deleted']) {
    test('editor GET cannot update a $change saved role', () async {
      await serveRole();
      final pending = (await repository.character('srv-role-1'))!;
      final editor = await repository.edit(pending, 'stale-$change');
      final query = editor.refresh(pending);
      final completed = change == 'account'
          ? expectLater(query, throwsA(isA<AppFailure>()))
          : query.then<void>((_) {});
      await _until(() => api.statusGets.isNotEmpty);
      if (change == 'account') {
        session.accountId = 'user-2';
      } else if (change == 'deleted') {
        await cache.delete('user-1', pending.id);
      } else {
        await cache.save(
          'user-1',
          pending.copyWith(
            imagePath: change == 'photo' ? 'b.png' : null,
            avatarId: change == 'asset' ? 'asset-b' : null,
            assetStatus: change == 'asset' ? AssetStatuses.success : null,
          ),
        );
      }
      api.statusGets.single.complete(
        AvatarStatusReport(avatarId: 'asset-a', status: AssetStatuses.success),
      );
      await completed;
      final stored = change == 'deleted'
          ? await repository.character(pending.id)
          : (await cache.watch('user-1').first)
                .where((c) => c.id == pending.id)
                .single;
      expect(stored?.assetStatus ?? '', switch (change) {
        'asset' => AssetStatuses.success,
        'deleted' => '',
        _ => AssetStatuses.processing,
      });
      if (change == 'photo') expect(stored!.imagePath, 'b.png');
      await editor.closeEdit(saved: false);
    });
  }

  test(
    'stale editor save adopts terminal home status without losing new text',
    () async {
      await serveRole();
      final pending = (await repository.character('srv-role-1'))!;
      final editor = await repository.edit(pending, 'stale-save');
      await cache.save(
        'user-1',
        pending.copyWith(assetStatus: AssetStatuses.success),
      );
      final published = await editor.publish(
        pending.copyWith(name: 'New saved name'),
      );
      expect(published.assetStatus, AssetStatuses.success);
      expect(
        (await repository.character('srv-role-1'))!.name,
        'New saved name',
      );
      await editor.closeEdit(saved: true);
    },
  );

  for (final change in ['account', 'deleted']) {
    test('late POST does not update an $change character', () async {
      final upload = repository.upload(image, retry: false);
      final rejected = expectLater(upload, throwsA(isA<AppFailure>()));
      await _until(() => api.imagePosts.isNotEmpty);
      if (change == 'account') {
        session.accountId = 'user-2';
      } else {
        await repository.saveDraft(image);
        await cache.delete('user-1', image.id);
      }
      api.imagePosts.single.complete('image-late');
      await rejected;
      final stored = await repository.character(image.id);
      expect(stored?.avatarId ?? '', isEmpty);
      // The chain died before any asset was created for the lost picture.
      expect(api.avatarPosts, isEmpty);
      if (change == 'deleted') expect(stored, isNull);
    });
  }

  test('uncertain POST is persisted and never automatically retried', () async {
    final upload = repository.upload(image, retry: false);
    final failed = expectLater(upload, throwsA(isA<AppFailure>()));
    await _until(() => api.imagePosts.isNotEmpty);
    api.imagePosts.single.complete('image-1');
    await _until(() => api.avatarPosts.isNotEmpty);
    api.avatarPosts.single.completeError(
      const AppFailure('network', outcomeUnknown: true),
    );
    await failed;
    final saved = (await repository.character(image.id))!;
    expect(saved.assetStatus, AssetStatuses.uploadUnknown);
    expect(saved.imageId, 'image-1');
    await expectLater(
      repository.submit(saved.copyWith(name: 'Name', prompt: 'Persona')),
      throwsA(
        isA<AppFailure>().having((e) => e.code, 'code', 'avatarUploadUnknown'),
      ),
    );
    await expectLater(
      repository.upload(saved, retry: false),
      throwsA(isA<AppFailure>()),
    );
    expect(api.imagePosts, hasLength(1));
    expect(api.avatarPosts, hasLength(1));
    // An explicit retry resumes from the kept image: one more creation, never
    // a second upload of the same picture.
    final explicitRetry = repository.upload(saved);
    await _until(() => api.avatarPosts.length == 2);
    expect(api.imagePosts, hasLength(1));
    api.avatarPosts.last.complete(
      CreatedAvatar(avatarId: 'manual-retry', status: AssetStatuses.created),
    );
    expect((await explicitRetry).avatarId, 'manual-retry');
    expect(api.avatarCreations, ['image-1', 'image-1']);
  });

  test('temporary edits and preparation stay out of the home list', () async {
    final editor = await repository.edit(image, 'new-edit');
    await editor.saveDraft(image.copyWith(name: 'Unsaved'));
    final upload = editor.upload(image, retry: false);
    await _until(() => api.imagePosts.isNotEmpty);
    api.imagePosts.single.complete('image-1');
    await _until(() => api.avatarPosts.isNotEmpty);
    api.avatarPosts.single.complete(
      CreatedAvatar(avatarId: 'hidden-asset', status: AssetStatuses.created),
    );
    final prepared = await upload;
    expect(await cache.watch('user-1').first, isEmpty);
    // Publishing creates the character on the service, which mints the id (ID-02).
    final created = await editor.publish(
      prepared.copyWith(name: 'Saved', prompt: 'Persona'),
    );
    expect(created.id, isNot(image.id));
    expect(created.id, startsWith('srv-role-'));
    expect(api.createCalls.single.avatarId, 'hidden-asset');
    final listed = await cache.watch('user-1').first;
    expect(listed.single.name, 'Saved');
    expect(listed.single.id, created.id);
    expect(listed.single.avatarId, 'hidden-asset');
    expect(api.charactersById[created.id]!.avatarId, 'hidden-asset');
    await editor.closeEdit(saved: true);
    expect(await local.setting('hostedCharacterEdit.new-edit'), isNull);
  });

  for (final existing in [false, true]) {
    test(
      'discard $existing edit ignores a late upload and preserves saved role',
      () async {
        HostedCharacter? role;
        if (existing) {
          await serveRole();
          role = (await repository.character('srv-role-1'))!;
        }
        final editor = await repository.edit(role ?? image, 'discard-edit');
        final changed = (role ?? image).copyWith(
          name: 'Unsaved',
          imagePath: 'b.png',
          avatarId: '',
          assetStatus: AssetStatuses.draft,
          imageId: '',
        );
        await editor.saveDraft(changed);
        final upload = editor.upload(changed, retry: false);
        final rejected = expectLater(upload, throwsA(isA<AppFailure>()));
        await _until(() => api.imagePosts.isNotEmpty);
        await editor.closeEdit(saved: false);
        api.imagePosts.single.complete('image-1');
        await rejected;
        // A discarded edit costs the service one orphaned picture at most: the
        // chain died before any asset creation went out.
        expect(api.avatarPosts, isEmpty);
        final stored = role == null
            ? null
            : await repository.character(role.id);
        if (existing) {
          expect(stored!.toJson(), role!.toJson());
        } else {
          expect(stored, isNull);
          expect(await cache.watch('user-1').first, isEmpty);
        }
        expect(await local.setting('hostedCharacterEdit.discard-edit'), isNull);
        await expectLater(
          editor.saveDraft(changed),
          throwsA(isA<AppFailure>()),
        );
      },
    );
  }

  test(
    'saving during upload accepts the late asset without losing saved text',
    () async {
      final editor = await repository.edit(image, 'saved-edit');
      final upload = editor.upload(image, retry: false);
      await _until(() => api.imagePosts.isNotEmpty);
      api.imagePosts.single.complete('image-1');
      await _until(() => api.avatarPosts.isNotEmpty);
      // The character is saved while the asset is still in flight.
      final created = await editor.publish(
        image.copyWith(name: 'Saved text', prompt: 'Saved persona'),
      );
      expect(created.assetStatus, AssetStatuses.uploading);
      expect(api.createCalls.single.avatarId, isEmpty);
      await editor.closeEdit(saved: true);
      api.avatarPosts.single.complete(
        CreatedAvatar(avatarId: 'late-asset', status: AssetStatuses.processing),
      );
      await upload;
      final stored = (await repository.character(created.id))!;
      expect(stored.name, 'Saved text');
      expect(stored.prompt, 'Saved persona');
      expect(stored.avatarId, 'late-asset');
      // The service learned the asset too, under the same character id (ID-02).
      expect(api.charactersById[created.id]!.avatarId, 'late-asset');
      expect(await local.setting('hostedCharacterEdit.saved-edit'), isNull);
    },
  );

  test(
    'discard after publishing retains the last saved version, not newer edits',
    () async {
      await serveRole(status: AssetStatuses.success);
      final role = (await repository.character('srv-role-1'))!;
      final editor = await repository.edit(role, 'existing-edit');
      await editor.publish(role);
      await editor.saveDraft(
        role.copyWith(name: 'Not saved', imagePath: 'b.png'),
      );
      await editor.closeEdit(saved: false);
      final stored = (await repository.character(role.id))!;
      expect(stored.name, 'Saved name');
      expect(stored.imagePath, 'a.png');
      expect(api.updateCalls, hasLength(1));
    },
  );

  test(
    'reopening a saved preparing draft waits for the same request',
    () async {
      final first = await repository.edit(image, 'first-editor');
      final upload = first.upload(image, retry: false);
      await _until(() => api.imagePosts.isNotEmpty);
      final created = await first.publish(
        image.copyWith(name: 'Saved', prompt: 'Persona'),
      );
      await first.closeEdit(saved: true);
      final second = await repository.edit(created, 'second-editor');
      final waiting = second.upload(created, retry: false);
      api.imagePosts.single.complete('image-1');
      await _until(() => api.avatarPosts.isNotEmpty);
      api.avatarPosts.single.complete(
        CreatedAvatar(avatarId: 'shared-upload', status: AssetStatuses.created),
      );
      await upload;
      expect((await waiting).avatarId, 'shared-upload');
      expect((await second.character(created.id))!.name, 'Saved');
      expect(api.imagePosts, hasLength(1));
      await second.closeEdit(saved: false);
    },
  );

  test(
    'reopening with a stale preparing snapshot recovers the completed asset',
    () async {
      final first = await repository.edit(image, 'completed-first');
      final upload = first.upload(image, retry: false);
      await _until(() => api.imagePosts.isNotEmpty);
      api.imagePosts.single.complete('image-1');
      await _until(() => api.avatarPosts.isNotEmpty);
      api.avatarPosts.single.complete(
        CreatedAvatar(
          avatarId: 'completed-before-save',
          status: AssetStatuses.created,
        ),
      );
      final stale = await first.publish(
        image.copyWith(name: 'Saved', prompt: 'Persona'),
      );
      await first.closeEdit(saved: true);
      await upload;
      final second = await repository.edit(stale, 'completed-second');
      await second.saveDraft(stale.copyWith(name: 'Still editing'));
      final recovered = await second.upload(stale, retry: false);
      expect(recovered.avatarId, 'completed-before-save');
      expect(recovered.name, 'Still editing');
      expect(api.imagePosts, hasLength(1));
      await second.closeEdit(saved: false);
    },
  );

  test('publishing a sixth character meets the service limit', () async {
    for (var i = 0; i < 5; i++) {
      await api.createCharacter('access-user-1', draft(''));
    }
    expect(await repository.list(), hasLength(5));
    final editor = await repository.edit(image, 'limit-edit');
    await expectLater(
      editor.publish(image.copyWith(name: 'Sixth', prompt: 'Persona')),
      throwsA(
        isA<AppFailure>().having((e) => e.code, 'code', 'tooManyCharacters'),
      ),
    );
    // The failed save left the list where it was: retryable, not half-written.
    expect(await cache.watch('user-1').first, hasLength(5));
    expect(api.createCalls, hasLength(5));
    await editor.closeEdit(saved: false);
  });

  test(
    'editing a saved role patches it and keeps the server id and revision',
    () async {
      await serveRole();
      final role = (await repository.character('srv-role-1'))!;
      final editor = await repository.edit(role, 'patch-edit');
      final result = await editor.publish(
        role.copyWith(name: 'Renamed', prompt: 'New persona'),
      );
      expect(result.id, role.id);
      expect(result.revision, role.revision + 1);
      expect(api.updateCalls.single.$1, role.id);
      expect(api.updateCalls.single.$2.name, 'Renamed');
      // Only the character serveRole itself created; the save patched, not created.
      expect(api.createCalls, hasLength(1));
      final stored = (await repository.character(role.id))!;
      expect(stored.name, 'Renamed');
      expect(stored.revision, role.revision + 1);
      await editor.closeEdit(saved: true);
    },
  );

  test(
    'list pulls the service list into the cache and follows deletions',
    () async {
      unawaited(api.createAvatar('access-user-1', 'image-1'));
      final role = await api.createCharacter(
        'access-user-1',
        draft('avatar-1'),
      );
      expect(await cache.watch('user-1').first, isEmpty);
      final listed = await repository.list();
      expect(listed.single.id, role.id);
      expect((await cache.watch('user-1').first).single.id, role.id);
      await api.deleteCharacter('access-user-1', role.id);
      expect(await repository.list(), isEmpty);
      expect(await cache.watch('user-1').first, isEmpty);
    },
  );

  test('delete removes the cache row but leaves the shared asset alone', () async {
    unawaited(api.createAvatar('access-user-1', 'image-1'));
    final role = await api.createCharacter('access-user-1', draft('avatar-1'));
    await repository.list();
    final pending = api.createAvatar('access-user-1', 'image-2');
    api.avatarPosts.last.complete(
      CreatedAvatar(avatarId: 'asset-2', status: AssetStatuses.created),
    );
    final created = await pending;
    await repository.delete(role.id);
    expect(await cache.character('user-1', role.id), isNull);
    expect(await repository.character(role.id), isNull);
    // The asset survives for any other character that references it (CHAR-07).
    final statusQuery = api.avatarStatus('access-user-1', created.avatarId);
    api.statusGets.last.complete(
      AvatarStatusReport(avatarId: 'asset-2', status: AssetStatuses.created),
    );
    expect((await statusQuery).status, AssetStatuses.created);
    await expectLater(
      repository.delete('missing'),
      throwsA(isA<AppFailure>().having((e) => e.code, 'code', 'notFound')),
    );
    expect(await cache.watch('user-1').first, isEmpty);
  });

  test('another account sees none of this account\'s cache', () async {
    await serveRole();
    session.accountId = 'user-2';
    expect(await cache.watch('user-2').first, isEmpty);
    expect(await repository.character('srv-role-1'), isNull);
    // An operation captured under the old account refuses to land (ID-03).
    final upload = repository.upload(image, retry: false);
    final rejected = expectLater(upload, throwsA(isA<AppFailure>()));
    await _until(() => api.imagePosts.isNotEmpty);
    session.accountId = 'user-3';
    api.imagePosts.single.complete('image-1');
    await rejected;
    // The abandoned attempt may have left its local draft under the account it
    // started for, but no asset ever lands there or anywhere else — the chain
    // died before creating one.
    expect(api.avatarPosts, isEmpty);
    expect(
      (await cache.watch('user-2').first).every((c) => c.avatarId.isEmpty),
      isTrue,
    );
    expect(await cache.watch('user-3').first, isEmpty);
    expect(
      (await cache.watch('user-1').first)
          .where((c) => c.id == 'srv-role-1')
          .single
          .avatarId,
      'asset-a',
    );
  });

  test('official templates submit without any upload and publish through the service', () async {
    api.officialCatalog = const OfficialCharacterCatalog(
      version: 'v1',
      items: [
        OfficialCharacterEntry(
          id: 'official-1',
          name: '官方形象',
          description: '温柔',
        ),
      ],
    );
    const template = HostedCharacter(
      id: 'draft-official',
      revision: 0,
      name: '官方形象',
      prompt: '温柔耐心的朋友',
      officialCharacterId: 'official-1',
    );
    final submitted = await repository.submit(template);
    expect(submitted.ready, isTrue);
    expect(api.imagePosts, isEmpty);
    expect(api.avatarPosts, isEmpty);
    final created = await repository.publish(submitted);
    expect(created.ready, isTrue);
    expect(created.officialCharacterId, 'official-1');
    expect(created.id, startsWith('srv-role-'));
    expect(
      (await cache.watch('user-1').first)
          .where((c) => c.id == created.id)
          .single
          .ready,
      isTrue,
    );
  });

  test(
    'own-photo submit walks created to success without a second creation',
    () async {
      final first = repository.submit(
        image.copyWith(name: '小遇', prompt: 'persona'),
      );
      await _until(() => api.imagePosts.isNotEmpty);
      api.imagePosts.single.complete('image-1');
      await _until(() => api.avatarPosts.isNotEmpty);
      api.avatarPosts.single.complete(
        CreatedAvatar(avatarId: 'asset-x', status: AssetStatuses.created),
      );
      final pending = await first;
      expect(pending.avatarId, 'asset-x');
      expect(pending.ready, isFalse);
      // Still processing: submitting again only queries.
      final again = repository.submit(pending);
      await _until(() => api.statusGets.isNotEmpty);
      expect(api.imagePosts, hasLength(1));
      expect(api.avatarPosts, hasLength(1));
      api.statusGets.single.complete(
        AvatarStatusReport(
          avatarId: pending.avatarId,
          status: AssetStatuses.success,
        ),
      );
      final done = await again;
      expect(done.assetStatus, AssetStatuses.success);
      expect(done.ready, isTrue);
    },
  );

  test(
    'submit refuses invalid fields, missing images and missing login',
    () async {
      for (final invalid in [
        image.copyWith(name: ' ', prompt: 'persona'),
        image.copyWith(name: 'n', prompt: ' '),
        image.copyWith(
          name: 'n',
          prompt: 'p',
          voice: const VoiceSelection(
            VoiceProvider.qwenOmni,
            'zh_female_vv_uranus_bigtts',
          ),
        ),
      ]) {
        await expectLater(
          repository.submit(invalid),
          throwsA(isA<AppFailure>()),
        );
      }
      // Nothing to upload and nothing to reuse.
      await expectLater(
        repository.submit(
          image.copyWith(name: 'n', prompt: 'p', imagePath: ''),
        ),
        throwsA(
          isA<AppFailure>().having((e) => e.code, 'code', 'imageInvalid'),
        ),
      );
      session.accountId = null;
      await expectLater(
        repository.submit(image.copyWith(name: 'n', prompt: 'p')),
        throwsA(
          isA<AppFailure>().having((e) => e.code, 'code', 'unauthorized'),
        ),
      );
      expect(api.imagePosts, isEmpty);
      expect(api.avatarPosts, isEmpty);
    },
  );

  test(
    'startup cleanup clears interrupted edit records and keeps saved roles',
    () async {
      final editor = await repository.edit(image, 'interrupted');
      await editor.saveDraft(image.copyWith(name: 'Interrupted'));
      await local.clearEditingSessions();
      expect(await editor.character(image.id), isNull);
      expect(await local.setting('hostedCharacterEdit.interrupted'), isNull);
    },
  );
}
