import 'dart:io';

import 'package:drift/drift.dart';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models.dart' as domain;
import 'database.dart';

const ids = Uuid();

class LocalRepository {
  LocalRepository(this.db, this.root, {this._downloadClient});
  final Dio Function()? _downloadClient;
  final AppDatabase db;
  final Directory root;
  Future<String?> setting(String key) async => (await (db.select(
    db.settings,
  )..where((t) => t.key.equals(key))).getSingleOrNull())?.value;
  Future<void> setSetting(String key, String value) => db
      .into(db.settings)
      .insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));
  Future<void> deleteSetting(String key) async =>
      (db.delete(db.settings)..where((t) => t.key.equals(key))).go();
  Future<void> clearEditingSessions() async =>
      (db.delete(db.settings)..where(
            (t) =>
                t.key.like('characterEdit.%') |
                t.key.like('hostedCharacterEdit.%'),
          ))
          .go();
  Future<String> profileId() async {
    final existing = await setting('profileId');
    if (existing != null) return existing;
    final value = ids.v4();
    await setSetting('profileId', value);
    return value;
  }

  File image(String relative) => File(p.join(root.path, relative));
  Future<String> importRemoteImage(String url, String characterId) async {
    final uri = Uri.tryParse(url);
    if (uri?.scheme != 'https') throw const domain.AppFailure('imageInvalid');
    final client =
        _downloadClient?.call() ??
        Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 20),
          ),
        );
    final temporary = File(
      p.join(root.path, 'characters', characterId, '${ids.v4()}.tmp'),
    );
    final cancel = CancelToken();
    try {
      await temporary.parent.create(recursive: true);
      final response = await client.download(
        url,
        temporary.path,
        cancelToken: cancel,
        onReceiveProgress: (received, total) {
          if (received >= 20 * 1024 * 1024 || total >= 20 * 1024 * 1024) {
            cancel.cancel();
          }
        },
      );
      final mime = response.headers.value('content-type')?.split(';').first;
      final ext = switch (mime) {
        'image/png' => '.png',
        'image/webp' => '.webp',
        'image/jpeg' => '.jpg',
        _ => throw const domain.AppFailure('imageInvalid'),
      };
      final relative = p.join('characters', characterId, '${ids.v4()}$ext');
      await temporary.rename(image(relative).path);
      return relative;
    } on DioException {
      throw const domain.AppFailure('network');
    } finally {
      client.close();
      if (await temporary.exists()) await temporary.delete();
    }
  }

  Future<String> importImage(XFile picked, String characterId) async {
    final ext = p.extension(picked.path).toLowerCase();
    if (!{'.jpg', '.jpeg', '.png', '.webp'}.contains(ext) ||
        await picked.length() >= 20 * 1024 * 1024) {
      throw const domain.AppFailure('imageInvalid');
    }
    final relative = p.join('characters', characterId, '${ids.v4()}$ext');
    final destination = image(relative);
    await destination.parent.create(recursive: true);
    final temporary = File('${destination.path}.tmp');
    await picked.saveTo(temporary.path);
    await temporary.rename(destination.path);
    return relative;
  }

  Stream<List<Call>> watchCalls() => (db.select(
    db.calls,
  )..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).watch();
  Stream<List<Message>> watchMessages(String callId) =>
      (db.select(db.messages)
            ..where((t) => t.callId.equals(callId))
            ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
          .watch();
  Future<void> addMessage(
    String callId,
    String id,
    String speaker,
    String text, {
    String delivery = 'received',
  }) async => db
      .into(db.messages)
      .insertOnConflictUpdate(
        MessagesCompanion.insert(
          id: id,
          callId: callId,
          speaker: speaker,
          content: text,
          delivery: delivery,
          createdAt: DateTime.now().toUtc(),
        ),
      );
  Future<void> deleteCall(String id) async => db.transaction(() async {
    final record = await (db.select(
      db.calls,
    )..where((t) => t.id.equals(id))).getSingle();
    if (!record.endConfirmed && record.phase != 'failed') {
      throw const domain.AppFailure('pendingCall');
    }
    await (db.delete(db.messages)..where((t) => t.callId.equals(id))).go();
    await (db.delete(db.calls)..where((t) => t.id.equals(id))).go();
  });

  /// Wipes every local mirror of an account's hosted data: the character
  /// cache, the call rows and their conversation content, and any working
  /// copies still open. Called after the service confirmed DELETE /v1/me
  /// (AUTH-10): the service has deleted the data for good, so nothing here may
  /// keep showing it. Interrupted edit records go too. Language and device
  /// settings are not account data and stay — but the adult confirmation
  /// (SAFE-04) goes with the account: whoever registers here next confirms
  /// again before the pages come back.
  Future<void> clearAccountData() async => db.transaction(() async {
    await (db.delete(db.hostedCharacters)).go();
    await (db.delete(db.messages)).go();
    await (db.delete(db.calls)).go();
    await (db.delete(db.settings)..where(
          (t) =>
              t.key.like('characterEdit.%') |
              t.key.like('hostedCharacterEdit.%') |
              t.key.equals('adultConfirmed'),
        ))
        .go();
  });
  static Future<LocalRepository> open() async {
    final root = await getApplicationSupportDirectory();
    final repo = LocalRepository(AppDatabase(), root);
    // Interrupted forms are temporary, never implicitly published as roles.
    await repo.clearEditingSessions();
    await repo.profileId();
    return repo;
  }
}
