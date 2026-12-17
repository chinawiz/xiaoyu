import 'dart:async';
import 'dart:convert';
import 'dart:io' show IOException;

import '../domain/hosted_character.dart';
import '../domain/hosted_ports.dart';
import '../domain/models.dart';
import 'local/hosted_character_cache.dart';
import 'local/repositories.dart';

/// The characters of the login this app acts for. The service is the authority
/// (CHAR-05): saves go to it, and the local cache keeps only what it confirmed
/// — plus local drafts. A photo is prepared into an avatar asset before the
/// character exists on the service (CHAR-10); unsaved edits live in working
/// copies and only an explicit save reaches the service (CHAR-11); a saved
/// role's asset progress merges back without touching unsaved form fields
/// (CHAR-12).
///
/// The guards this class keeps, carried over from the local-authority version:
/// a late answer lands only when the picture, the asset and the account still
/// match; a result that cannot be known is kept and never resent on its own.
class HostedCharacterRepository {
  HostedCharacterRepository({
    required this._api,
    required this._session,
    required this._cache,
    required this._local,
  }) : _editId = null,
       _aliases = {},
       _reverseAliases = {},
       _statusQueries = {},
       _publishedUploads = {};
  HostedCharacterRepository._editing(
    HostedCharacterRepository parent,
    this._editId,
  ) : _api = parent._api,
      _session = parent._session,
      _cache = parent._cache,
      _local = parent._local,
      _aliases = parent._aliases,
      _reverseAliases = parent._reverseAliases,
      _statusQueries = parent._statusQueries,
      _publishedUploads = parent._publishedUploads;

  final HostedApi _api;
  final HostedSession _session;
  final HostedCharacterCache _cache;
  final LocalRepository _local;

  /// Upload chains in flight, deduplicated per draft image and account:
  /// editors and the saved-role synchronizer share one POST pair.
  final _uploads = <(String, String, String), Future<HostedCharacter>>{};

  /// Upload chains that outlive the form that started them, because the
  /// character was saved while the asset was still being created.
  final Map<(String, String, String), Future<HostedCharacter>>
  _publishedUploads;

  /// Status GETs in flight, shared per asset and account (PRD 第 299 行).
  final Map<(String, String), Future<AvatarStatusReport>> _statusQueries;

  /// Working-copy id → the service id minted when the draft was saved (ID-02),
  /// and the way back, so work started under the draft id finds the saved row.
  final Map<String, String> _aliases;
  final Map<String, String> _reverseAliases;
  final String? _editId;
  int _operations = 0;
  bool _closed = false;
  String get _editKey => 'hostedCharacterEdit.$_editId';

  /// The local writes below must not interleave: a merge that read a row must
  /// not be clobbered by a save that started earlier. The service calls stay
  /// outside this chain, so a slow save never holds a status query hostage.
  Future<void> _lock = Future<void>.value();
  Future<T> _locked<T>(Future<T> Function() work) {
    final run = _lock.then((_) => work());
    _lock = run.then<void>((_) {}, onError: (_) {});
    return run;
  }

  /// The account this repository works for (ID-01/ID-03). Without a login
  /// nothing here may act.
  String get _account =>
      _session.accountId ?? (throw const AppFailure('unauthorized'));

  // --- Working copies (CHAR-11) ---

  /// Opens a working copy of `value` under `editId`. Nothing here reaches the
  /// service or the home list until [publish].
  Future<HostedCharacterRepository> edit(
    HostedCharacter value,
    String editId,
  ) async {
    final editor = HostedCharacterRepository._editing(this, editId);
    await editor._writeRecord({
      'character': value.toJson(),
      'draftId': value.id,
      'published': false,
      'account': _session.accountId,
    });
    return editor;
  }

  Future<Json?> _editRecord() async {
    final raw = await _local.setting(_editKey);
    return raw == null ? null : jsonObject(jsonDecode(raw));
  }

  Future<void> _writeRecord(Json record) =>
      _local.setSetting(_editKey, jsonEncode(record));

  /// Closes a working copy. Without a save the record goes now, so answers
  /// still in flight find nothing to land on; with one, the record stays until
  /// the last open operation has finished writing.
  Future<void> closeEdit({required bool saved}) => _locked(() async {
    _closed = true;
    if (!saved || _operations == 0) await _local.deleteSetting(_editKey);
  });

  Future<T> _operation<T>(Future<T> Function() work) async {
    _operations++;
    try {
      return await work();
    } finally {
      _operations--;
      if (_closed && _operations == 0) await _local.deleteSetting(_editKey);
    }
  }

  // --- Reading ---

  /// The character as this instance sees it: a working copy in an editor, the
  /// cache otherwise. A draft saved under an older working-copy id resolves
  /// through the alias the save left behind.
  Future<HostedCharacter?> character(String id) async {
    if (_editId == null) {
      final account = _session.accountId;
      if (account == null) return null;
      return _cache.character(account, _aliases[id] ?? id);
    }
    final record = await _editRecord();
    if (record == null) return null;
    final value = HostedCharacter.fromJson(jsonObject(record['character']));
    return value.id == id || record['draftId'] == id ? value : null;
  }

  /// The account's characters as the service last listed them, with the local
  /// copies of their pictures kept (CHAR-05, ID-03).
  Future<List<HostedCharacter>> list() async {
    final account = _account;
    final rows = await _session.authorized((token) => _api.characters(token));
    final listed = <String>{};
    for (final row in rows) {
      if (row.id.isEmpty) throw const AppFailure('protocol');
      listed.add(row.id);
      final cached = await _cache.character(account, row.id);
      await _cache.save(
        account,
        row.copyWith(imagePath: cached?.imagePath ?? ''),
      );
    }
    // What the service no longer lists is gone from it. Local drafts (which
    // the service has never confirmed, revision 0) are kept for their session.
    for (final cached in await _cache.characters(account)) {
      if (cached.revision > 0 && !listed.contains(cached.id)) {
        await _cache.delete(account, cached.id);
      }
    }
    return rows;
  }

  /// The cache rows of this account, as they change.
  Stream<List<HostedCharacter>> watch() {
    final account = _session.accountId;
    if (account == null) return const Stream.empty();
    return _cache.watch(account);
  }

  // --- Saving (CHAR-11) ---

  /// Persists the working copy without publishing it. A text-only save never
  /// erases an asset that arrived in the background, and an editor save adopts
  /// a terminal status the home list already knows.
  Future<HostedCharacter> saveDraft(
    HostedCharacter c, {
    bool requireImage = false,
  }) => _locked(() => _saveDraftInner(c, requireImage: requireImage));

  Future<HostedCharacter> _saveDraftInner(
    HostedCharacter c, {
    bool requireImage = false,
  }) async {
    if (_closed) throw const AppFailure('avatarImageChanged');
    final saved = await character(c.id);
    if (_editId != null && saved == null) {
      throw const AppFailure('avatarImageChanged');
    }
    if (requireImage && saved != null && !_sameImage(c, saved)) {
      throw const AppFailure('avatarImageChanged');
    }
    if (saved != null &&
        _sameImage(c, saved) &&
        (c.avatarId.isEmpty || c.avatarId == saved.avatarId) &&
        (saved.id.isNotEmpty || saved.avatarId.isNotEmpty)) {
      c = _withAsset(c, saved);
    }
    if (_editId != null) {
      final published = await _publishedRow(c.id);
      if (published != null &&
          _matchesAsset(c, published) &&
          AssetStatuses.terminal(published.assetStatus)) {
        c = c.copyWith(assetStatus: published.assetStatus);
      }
    }
    await _write(c);
    return c;
  }

  /// The explicit save. The service answers first; only its answer is written
  /// to the record and the cache, under the id it minted (ID-02). A character
  /// the service has not confirmed yet (revision 0) is created, an existing
  /// one is patched (契约落地后复核: PATCH shape and concurrent-edit semantics are
  /// contract review items, 提案 §2.4).
  Future<HostedCharacter> publish(HostedCharacter value) => _locked(() async {
    final account = _account;
    final saved = await _saveDraftInner(value);
    final draftId = _editId == null
        ? saved.id
        : ((await _editRecord())?['draftId'] as String? ?? saved.id);
    final key = (account, draftId, saved.imagePath);
    final pending = _uploads[key];
    if (pending != null) _publishedUploads[key] = pending;
    final inFlight = pending != null || _publishedUploads[key] != null;
    if (_editId != null) {
      final record = await _editRecord();
      if (record == null) throw const AppFailure('avatarImageChanged');
      record['published'] = true;
      await _writeRecord(record);
    }
    final server = saved.revision <= 0
        ? await _session.authorized(
            (token) => _api.createCharacter(
              token,
              CharacterDraft(
                name: saved.name,
                summary: saved.summary,
                prompt: saved.prompt,
                openingPrompt: saved.openingPrompt,
                actionStyle: saved.actionStyle,
                voice: saved.voice,
                avatarId: saved.avatarId,
                officialCharacterId: saved.officialCharacterId,
              ),
            ),
          )
        : await _session.authorized(
            (token) => _api.updateCharacter(
              token,
              saved.id,
              CharacterPatch(
                name: saved.name,
                summary: saved.summary,
                prompt: saved.prompt,
                openingPrompt: saved.openingPrompt,
                actionStyle: saved.actionStyle,
                voice: saved.voice,
              ),
            ),
          );
    if (server.id.isEmpty) throw const AppFailure('protocol');
    // The app-private picture and the terminal progress the cache already
    // knows stay on the row; the service never sends the former and the latter
    // never regresses.
    var result = server.copyWith(
      imagePath: saved.imagePath,
      imageId: saved.imageId,
    );
    if (saved.avatarId == result.avatarId &&
        AssetStatuses.terminal(saved.assetStatus)) {
      result = result.copyWith(assetStatus: saved.assetStatus);
    } else if (inFlight && result.avatarId.isEmpty) {
      result = result.copyWith(assetStatus: AssetStatuses.uploading);
    }
    if (_editId != null) {
      final record = await _editRecord();
      if (record == null) throw const AppFailure('avatarImageChanged');
      record['character'] = result.toJson();
      await _writeRecord(record);
    }
    await _cache.save(account, result);
    if (saved.revision <= 0 && draftId.isNotEmpty && result.id != draftId) {
      _aliases[draftId] = result.id;
      _reverseAliases[result.id] = draftId;
    }
    return result;
  });

  /// Deletes on the service, then drops the cache row. Assets other characters
  /// share are left alone (CHAR-07); the service keeps answering for them.
  Future<void> delete(String id) async {
    final account = _account;
    await _session.authorized((token) => _api.deleteCharacter(token, id));
    await _cache.delete(account, id);
    _aliases.removeWhere((_, serverId) => serverId == id);
    _reverseAliases.remove(id);
  }

  // --- Asset preparation (CHAR-10/CHAR-12) ---

  /// Creates (or resumes) the avatar asset for this draft's picture. Editors
  /// and the saved-role synchronizer share one in-flight chain per image.
  Future<HostedCharacter> upload(HostedCharacter c, {bool retry = true}) async {
    final account = _account;
    final key = (account, await _uploadKeyId(c), c.imagePath);
    final pending = _uploads[key];
    if (pending != null) return pending;
    final published = _publishedUploads[key];
    final operation = _operation(() async {
      // A saved upload may finish between opening the form and starting its
      // provider. Recover its asset without issuing a new POST or losing edits.
      if (_editId != null &&
          published == null &&
          c.assetStatus == AssetStatuses.uploading) {
        final completed = await _publishedRow(c.id);
        if (completed != null &&
            _sameImage(c, completed) &&
            completed.avatarId.isNotEmpty) {
          return _mergeIfCurrent(
            c,
            (saved) => _withAsset(saved, completed),
            expectedAvatar: c.avatarId,
            capturedAccount: account,
          );
        }
      }
      if (published == null) return _upload(c, account, retry: retry);
      final asset = await published;
      return _mergeIfCurrent(
        c,
        (saved) => _withAsset(saved, asset),
        expectedAvatar: c.avatarId,
        capturedAccount: account,
      );
    });
    _uploads[key] = operation;
    if (_editId == null) _publishedUploads[key] = operation;
    try {
      return await operation;
    } finally {
      unawaited(_uploads.remove(key));
      if (identical(_publishedUploads[key], operation)) {
        unawaited(_publishedUploads.remove(key));
      }
    }
  }

  /// The id an upload chain is deduplicated under: the working copy's own id,
  /// which stays stable across the save that mints a service id (ID-02). A
  /// character opened after its save resolves its draft id through the alias.
  Future<String> _uploadKeyId(HostedCharacter c) async {
    if (_editId == null) return _reverseAliases[c.id] ?? c.id;
    final record = await _editRecord();
    final own = record?['draftId'] as String?;
    if (own != null && own != c.id) return own;
    return _reverseAliases[c.id] ?? c.id;
  }

  Future<HostedCharacter> _upload(
    HostedCharacter c,
    String account, {
    required bool retry,
  }) async {
    if (!retry && AssetStatuses.uncertain(c.assetStatus)) {
      throw const AppFailure('avatarUploadUnknown', outcomeUnknown: true);
    }
    c = await _saveDraftInner(c, requireImage: !retry);
    if (!retry && AssetStatuses.uncertain(c.assetStatus)) {
      throw const AppFailure('avatarUploadUnknown', outcomeUnknown: true);
    }
    if (!retry && c.avatarId.isNotEmpty) {
      return c.assetStatus == AssetStatuses.success ? c : refresh(c);
    }
    if (c.imagePath.isEmpty) {
      throw const AppFailure('imageInvalid');
    }
    c = await _mergeIfCurrent(
      c,
      (saved) =>
          saved.copyWith(avatarId: '', assetStatus: AssetStatuses.uploading),
      capturedAccount: account,
    );
    final source = c;
    try {
      var imageId = source.imageId;
      if (imageId.isEmpty) {
        final List<int> bytes;
        try {
          bytes = await _local.image(source.imagePath).readAsBytes();
        } on IOException {
          throw const AppFailure('imageInvalid');
        }
        imageId = await _session.authorized(
          (token) => _api.uploadImage(token, name: source.name, bytes: bytes),
        );
        if (imageId.isEmpty) {
          throw const AppFailure('protocol', outcomeUnknown: true);
        }
        // The kept image is never uploaded twice: retries resume from it.
        await _mergeIfCurrent(
          source,
          (saved) => saved.copyWith(imageId: imageId),
          capturedAccount: account,
        );
      }
      final asset = await _session.authorized(
        (token) => _api.createAvatar(token, imageId),
      );
      return await _attachAsset(source, account, asset);
    } on AppFailure catch (error) {
      await _mergeIfCurrent(
        source,
        (saved) => saved.copyWith(
          assetStatus: error.outcomeUnknown
              ? AssetStatuses.uploadUnknown
              : AssetStatuses.uploadFailed,
        ),
        expectedAvatar: '',
        capturedAccount: account,
      );
      rethrow;
    }
  }

  /// Lands a creation answer: the asset id and its first reported state. The
  /// creation response itself is never readiness (CHAR-03) — its status rides
  /// along until a query says more.
  Future<HostedCharacter> _attachAsset(
    HostedCharacter source,
    String account,
    CreatedAvatar asset,
  ) async {
    if (asset.avatarId.isEmpty) {
      throw const AppFailure('protocol', outcomeUnknown: true);
    }
    final savedBefore = await character(source.id);
    final merged = await _mergeIfCurrent(
      source,
      (saved) =>
          saved.copyWith(avatarId: asset.avatarId, assetStatus: asset.status),
      expectedAvatar: '',
      capturedAccount: account,
    );
    // The service must learn an asset that arrived after the character was
    // saved, under the same character id (ID-02). A patch that fails keeps the
    // local state; the next save carries the asset id to the service.
    if (savedBefore != null &&
        savedBefore.id.isNotEmpty &&
        savedBefore.avatarId.isEmpty) {
      try {
        final updated = await _session.authorized(
          (token) => _api.updateCharacter(
            token,
            merged.id,
            CharacterPatch(avatarId: merged.avatarId),
          ),
        );
        await _mergeIfCurrent(
          source,
          (saved) => saved.copyWith(revision: updated.revision),
          capturedAccount: account,
        );
      } on AppFailure {
        // Kept locally; reconciled by the next save or list.
      }
    }
    return merged;
  }

  /// Queries an asset's progress and merges the answer into a matching saved
  /// role. Concurrent askers share one GET per asset and account (PRD 第 299 行).
  Future<HostedCharacter> refresh(HostedCharacter c) => _operation(() async {
    final account = _account;
    if (_editId != null) {
      final record = await _editRecord();
      if (record != null && record['account'] != account) {
        throw const AppFailure('wrongAccount');
      }
    }
    if (c.avatarId.isEmpty) {
      throw const AppFailure('avatarImageChanged');
    }
    final report = await _queryStatus(account, c.avatarId);
    return _mergeIfCurrent(
      c,
      (saved) => AssetStatuses.terminal(saved.assetStatus)
          ? saved
          : saved.copyWith(assetStatus: report.status),
      expectedAvatar: c.avatarId,
      statusOnly: true,
      capturedAccount: account,
    );
  });

  Future<AvatarStatusReport> _queryStatus(
    String account,
    String avatarId,
  ) async {
    final key = (account, avatarId);
    final pending = _statusQueries[key];
    if (pending != null) return pending;
    final query = _session.authorized(
      (token) => _api.avatarStatus(token, avatarId),
    );
    _statusQueries[key] = query;
    try {
      return await query;
    } finally {
      unawaited(_statusQueries.remove(key));
    }
  }

  /// Validation before anything is sent (PRD §13.1: 客户端应在发送前校验，不截断).
  Future<HostedCharacter> submit(HostedCharacter c) async {
    _account;
    validateHostedCharacter(c);
    if (c.officialCharacterId.isNotEmpty) {
      // The official asset belongs to the service; nothing to upload (CHAR-09).
      return saveDraft(c);
    }
    final saved = await character(c.id);
    if (saved != null && !_sameImage(c, saved)) {
      throw const AppFailure('avatarImageChanged');
    }
    if (saved != null &&
        _sameImage(c, saved) &&
        (c.avatarId.isEmpty || c.avatarId == saved.avatarId) &&
        (saved.id.isNotEmpty || saved.avatarId.isNotEmpty)) {
      c = _withAsset(c, saved);
    }
    c = await saveDraft(c);
    if (c.avatarId.isEmpty) return upload(c, retry: false);
    return c.assetStatus == AssetStatuses.success ? c : refresh(c);
  }

  // --- Guards, shared by every merge ---

  bool _sameImage(HostedCharacter a, HostedCharacter b) =>
      a.imagePath.isNotEmpty ? a.imagePath == b.imagePath : b.imagePath.isEmpty;

  HostedCharacter _withAsset(HostedCharacter draft, HostedCharacter asset) =>
      draft.copyWith(
        avatarId: asset.avatarId,
        assetStatus: asset.assetStatus,
        imageId: asset.imageId,
        imagePath: asset.imagePath,
      );

  bool _matchesAsset(HostedCharacter a, HostedCharacter b) =>
      a.avatarId.isNotEmpty && a.avatarId == b.avatarId && _sameImage(a, b);

  Future<HostedCharacter?> _publishedRow(String id) async {
    final account = _session.accountId;
    if (account == null) return null;
    return _cache.character(account, _aliases[id] ?? id);
  }

  Future<void> _write(HostedCharacter value) async {
    if (_editId == null) {
      return _cache.save(_account, value);
    }
    final record = await _editRecord();
    if (record == null) throw const AppFailure('avatarImageChanged');
    record['character'] = value.toJson();
    await _writeRecord(record);
  }

  /// Applies `update` to the character only while the picture, the asset and
  /// the account still match what `source` was captured against. Everything a
  /// merge writes is guarded by these checks — an answer that outlived its
  /// subject changes nothing (CHAR-10/CHAR-12).
  Future<HostedCharacter> _mergeIfCurrent(
    HostedCharacter source,
    HostedCharacter Function(HostedCharacter) update, {
    String? expectedAvatar,
    bool statusOnly = false,
    required String capturedAccount,
  }) => _locked(() async {
    final saved = await character(source.id);
    if (saved == null ||
        !_sameImage(source, saved) ||
        _session.accountId != capturedAccount ||
        (expectedAvatar != null && saved.avatarId != expectedAvatar)) {
      throw const AppFailure('avatarImageChanged');
    }
    var result = update(saved);
    final published = _editId == null ? null : await _publishedRow(source.id);
    if (statusOnly &&
        published != null &&
        _matchesAsset(result, published) &&
        AssetStatuses.terminal(published.assetStatus)) {
      result = result.copyWith(assetStatus: published.assetStatus);
    }
    if (!statusOnly || saved.assetStatus != result.assetStatus) {
      await _write(result);
    }
    if (_editId != null &&
        (statusOnly || ((await _editRecord())?['published'] == true))) {
      if (published != null &&
          _sameImage(published, source) &&
          (expectedAvatar == null || published.avatarId == expectedAvatar)) {
        // Background asset progress never publishes unsaved form fields.
        if (!statusOnly || published.assetStatus != result.assetStatus) {
          await _cache.save(
            capturedAccount,
            statusOnly
                ? published.copyWith(assetStatus: result.assetStatus)
                : _withAsset(published, result),
          );
        }
      }
    }
    return result;
  });
}
