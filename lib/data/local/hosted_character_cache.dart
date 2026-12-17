import 'package:drift/drift.dart';

import '../../domain/hosted_character.dart';
import '../../domain/models.dart';
import '../../domain/voice_catalog.dart';
import 'database.dart';

/// The account-partitioned local cache of the service's characters
/// (PRD §22.2 角色缓存, ID-03). Every row is written from an answer the service
/// confirmed, or from a local draft the user is still preparing; the service's
/// own row is the authority (CHAR-05).
class HostedCharacterCache {
  HostedCharacterCache(this._db);
  final AppDatabase _db;

  Future<List<HostedCharacter>> characters(String accountId) async {
    final rows = await (_db.select(
      _db.hostedCharacters,
    )..where((t) => t.accountId.equals(accountId))).get();
    return rows.map(_of).toList();
  }

  /// The cache rows of one account, as they change.
  Stream<List<HostedCharacter>> watch(String accountId) =>
      (_db.select(_db.hostedCharacters)
            ..where((t) => t.accountId.equals(accountId)))
          .watch()
          .map((rows) => rows.map(_of).toList());

  Future<HostedCharacter?> character(String accountId, String id) async {
    final row =
        await (_db.select(_db.hostedCharacters)
              ..where((t) => t.accountId.equals(accountId) & t.id.equals(id)))
            .getSingleOrNull();
    return row == null ? null : _of(row);
  }

  Future<void> save(String accountId, HostedCharacter c) => _db
      .into(_db.hostedCharacters)
      .insertOnConflictUpdate(
        HostedCharactersCompanion.insert(
          accountId: accountId,
          id: c.id,
          name: c.name,
          summary: c.summary,
          prompt: c.prompt,
          openingPrompt: c.openingPrompt,
          actionStyle: c.actionStyle,
          voiceProvider: c.voice.provider.apiValue,
          voiceId: c.voice.id,
          imageId: c.imageId,
          imagePath: c.imagePath,
          avatarId: c.avatarId,
          assetStatus: c.assetStatus,
          officialCharacterId: c.officialCharacterId,
          revision: c.revision,
          updatedAt: DateTime.now().toUtc(),
        ),
      );

  Future<void> delete(String accountId, String id) async => (_db.delete(
    _db.hostedCharacters,
  )..where((t) => t.accountId.equals(accountId) & t.id.equals(id))).go();

  HostedCharacter _of(HostedCharacterRow row) => HostedCharacter(
    id: row.id,
    revision: row.revision,
    name: row.name,
    summary: row.summary,
    prompt: row.prompt,
    openingPrompt: row.openingPrompt,
    actionStyle: row.actionStyle,
    voice: VoiceSelection(switch (row.voiceProvider) {
      'qwen_omni' => VoiceProvider.qwenOmni,
      'doubao' => VoiceProvider.doubao,
      _ => throw const AppFailure('protocol'),
    }, row.voiceId),
    imageId: row.imageId,
    imagePath: row.imagePath,
    avatarId: row.avatarId,
    assetStatus: row.assetStatus,
    officialCharacterId: row.officialCharacterId,
  );
}
