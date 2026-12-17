import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../app/runtime.dart' as runtime;
import '../application/call_coordinator.dart';
import '../data/hosted_character_repository.dart';
import '../domain/hosted_character.dart';
import '../domain/models.dart';
import '../domain/official_character.dart';
import '../domain/vidu_platform.dart';

export '../app/runtime.dart'
    show callProvider, charactersProvider, officialCatalogProvider;

class CallRecord {
  const CallRecord({
    required this.id,
    required this.character,
    required this.phase,
    required this.createdAt,
    required this.endConfirmed,
    required this.credentialId,
    this.liveId,
    this.billedSeconds,
    this.creditsCost,
  });
  final String id, phase, credentialId;
  final Character character;
  final DateTime createdAt;
  final bool endConfirmed;
  final String? liveId, creditsCost;
  final int? billedSeconds;
}

class ChatMessage {
  const ChatMessage(this.speaker, this.content, this.delivery);
  final String speaker, content, delivery;
}

final controllerProvider = Provider(
  (ref) => ScreenController(ref.watch(runtime.runtimeProvider)),
);

// The selected image is a stable key while text and voice continue to change.
// Disposing the page stops polling; a POST already sent can still persist its ID.
final avatarPreparationProvider = StreamProvider.autoDispose
    .family<HostedCharacter, (HostedCharacter, String)>((ref, selection) {
      var active = true;
      ref.onDispose(() => active = false);
      return ref
          .read(controllerProvider)
          .preparePhoto(selection.$1, () => active, editId: selection.$2);
    }, retry: (_, _) => null);
final historyProvider = StreamProvider(
  (ref) => ref
      .watch(runtime.runtimeProvider)
      .local
      .watchCalls()
      .map(
        (rows) => rows
            .map(
              (r) => CallRecord(
                id: r.id,
                character: Character.fromJson(
                  jsonObject(jsonDecode(r.characterSnapshot)),
                ),
                phase: r.phase,
                createdAt: r.createdAt,
                endConfirmed: r.endConfirmed,
                credentialId: r.credentialId,
                liveId: r.liveId,
                billedSeconds: r.billedSeconds,
                creditsCost: r.creditsCost,
              ),
            )
            .toList(),
      ),
);
final messagesProvider = StreamProvider.family(
  (ref, String id) => ref
      .watch(runtime.runtimeProvider)
      .local
      .watchMessages(id)
      .map(
        (rows) => rows
            .map((r) => ChatMessage(r.speaker, r.content, r.delivery))
            .toList(),
      ),
);

/// Presentation commands are the only entry to business operations from pages.
/// Characters live on the hosted service (CHAR-05): saves go to it through the
/// repository, which also owns the asset guards (CHAR-10/11/12) — nothing here
/// re-implements them.
class ScreenController {
  ScreenController(this._runtime, {Future<XFile?> Function()? pickPhoto})
    : _pickPhoto =
          pickPhoto ??
          (() => ImagePicker().pickImage(source: ImageSource.gallery));
  final runtime.AppRuntime _runtime;
  final Future<XFile?> Function() _pickPhoto;
  final _edits = <String, HostedCharacterRepository>{};
  final _templates = <String, HostedCharacter>{};
  HostedCharacterRepository _characters(String? editId) => editId == null
      ? _runtime.hostedCharacters
      : _edits[editId] ?? (throw const AppFailure('avatarImageChanged'));
  CallCoordinator get calls => _runtime.calls;

  /// Whether a call could reach the platform with a key of the user's own.
  /// Nothing in this version enters a key, so for everybody it is false until
  /// calls move to the service; character data needs no key, only a login.
  bool get hasCredential => _runtime.credentials.current != null;

  /// Whether the pages act for a hosted login. Photos are prepared and
  /// characters saved only for whoever is signed in.
  bool get signedIn => _runtime.account.state.signedIn;
  String get profileId => _runtime.profileId;
  ViduPlatform get platform => _runtime.platform;
  File image(String path) => _runtime.local.image(path);
  Future<HostedCharacter?> character(String id, {String? editId}) async =>
      editId == null && _templates.containsKey(id)
      ? _templates[id]
      : _characters(editId).character(id);
  Future<String> beginCharacterEdit(HostedCharacter value) async {
    final id = const Uuid().v4();
    _edits[id] = await _runtime.hostedCharacters.edit(value, id);
    _templates.remove(value.id);
    return id;
  }

  Future<void> endCharacterEdit(String editId, {required bool saved}) async {
    await _edits.remove(editId)?.closeEdit(saved: saved);
  }

  /// A draft the service has never seen: it has no service id (ID-02), and the
  /// save mints one under this working copy's own id.
  HostedCharacter newCharacter() =>
      HostedCharacter(id: const Uuid().v4(), revision: 0, name: '', prompt: '');

  /// The template of a recommended role (CHAR-09): the service owns the
  /// asset, so the draft only carries the official source and the prefilled
  /// words. Nothing is saved until the form says so (CHAR-11).
  Future<HostedCharacter> createOfficialCharacter(Json role) async {
    final template = OfficialCharacter(role);
    final character = HostedCharacter(
      id: const Uuid().v4(),
      revision: 0,
      name: template.name,
      prompt: template.persona,
      summary: template.description,
      officialCharacterId: template.id,
    );
    _templates[character.id] = character;
    return character;
  }

  Future<void> saveCharacter(HostedCharacter value, {String? editId}) async {
    await _characters(editId).publish(value);
  }

  Future<void> deleteCharacter(String id) =>
      _runtime.hostedCharacters.delete(id);
  Future<void> deleteCall(String id) => _runtime.local.deleteCall(id);
  Future<HostedCharacter> upload(HostedCharacter c, {String? editId}) =>
      _characters(editId).upload(c);
  Future<HostedCharacter> submitCharacter(
    HostedCharacter c, {
    String? editId,
  }) async {
    final repository = _characters(editId);
    final result = await repository.submit(c);
    return repository.publish(result);
  }

  Future<HostedCharacter> refresh(HostedCharacter c, {String? editId}) =>
      _characters(editId).refresh(c);

  Future<HostedCharacter> choosePhoto(
    HostedCharacter c, {
    String? editId,
  }) async {
    final file = await _pickPhoto();
    if (file == null) {
      // A canceled picker returns what is saved now, so an asset that arrived
      // in the background is not clobbered by the form's older copy.
      final current = await character(c.id, editId: editId);
      return current == null || current.imagePath != c.imagePath
          ? c
          : c.copyWith(
              avatarId: current.avatarId,
              assetStatus: current.assetStatus,
              imageId: current.imageId,
            );
    }
    final path = await _runtime.local.importImage(file, c.id);
    // An own photo replaces whatever the character rode on, including an
    // official source (CHAR-09).
    final updated = c.copyWith(
      imagePath: path,
      avatarId: '',
      assetStatus: AssetStatuses.draft,
      imageId: '',
      officialCharacterId: '',
    );
    await _characters(editId).saveDraft(updated);
    return updated;
  }

  Stream<HostedCharacter> preparePhoto(
    HostedCharacter image,
    bool Function() active, {
    String? editId,
  }) async* {
    if (!signedIn || !active()) return;
    final repository = _characters(editId);
    var current = await repository.character(image.id);
    if (!active() || current == null || current.imagePath != image.imagePath) {
      return;
    }
    if (current.assetStatus == AssetStatuses.uploadFailed) {
      throw const AppFailure('avatarUploadFailed');
    }
    if (current.avatarId.isEmpty) {
      current = await repository.upload(current, retry: false);
    }
    if (!active()) return;
    yield current;
    // Bound foreground polling; Submit can query again after the window ends.
    for (
      var i = 0;
      i < 40 && AssetStatuses.pending(current!.assetStatus);
      i++
    ) {
      await Future<void>.delayed(const Duration(seconds: 3));
      if (!active()) return;
      final saved = await repository.character(image.id);
      if (saved == null ||
          saved.imagePath != image.imagePath ||
          saved.avatarId != current.avatarId ||
          !signedIn) {
        return;
      }
      current = await repository.refresh(saved);
      if (!active()) return;
      yield current;
    }
  }

  /// Starts the call for a ready character. No call can start yet: calls still
  /// speak to the platform with a key of the user's own, and nothing in this
  /// version enters one (the getter [hasCredential] is false for everybody).
  /// M4 moves calls to the service, which is where this command gains its real
  /// body over the hosted character.
  Future<void> start(HostedCharacter c) async {
    throw const AppFailure('missingKey');
  }

  Future<void> reconcile(CallRecord record) async {
    // Only with the key the app holds; one kept by an older version is never read.
    final credential = _runtime.credentials.current;
    if (credential == null || credential.id != record.credentialId) {
      throw const AppFailure('missingKey');
    }
    if (record.liveId != null) {
      await calls.reconcile(record.id, record.liveId!, credential);
    }
  }
}
