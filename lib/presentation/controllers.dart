import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../app/runtime.dart' as runtime;
import '../application/call_coordinator.dart';
import '../data/call_history_repository.dart';
import '../data/hosted_character_repository.dart';
import '../domain/hosted_call.dart';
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
    required this.ownerId,
    this.serverCallId,
    this.serverStatus,
    this.endReason,
    this.viduEndReason,
    this.liveId,
    this.billedSeconds,
    this.deductedSeconds,
    this.uncoveredSeconds,
    this.creditsCost,
    this.deadlineAt,
  });

  /// The local row id. For a hosted call seen in the server history this is
  /// the service's call id; for a call this device ran it is the attempt's
  /// own id and [serverCallId] names the call.
  final String id, phase, ownerId;
  final Character character;
  final DateTime createdAt;
  final bool endConfirmed;

  /// The service's id for the call and its status word at last sync.
  final String? serverCallId, serverStatus;

  /// Why the call ended, as the service named it (PRD §9 END-01..10), and the
  /// platform's own words for a platform end (END-07).
  final String? endReason, viduEndReason;

  /// A pre-hosted row's platform id; hosted rows leave it empty.
  final String? liveId;

  /// The settlement: the platform's count, what the account paid, and what
  /// the operator covered (QUOTA-05/06). `creditsCost` is a pre-hosted row's
  /// Vidu cost.
  final int? billedSeconds, deductedSeconds, uncoveredSeconds;
  final String? creditsCost;
  final DateTime? deadlineAt;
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

/// How many calls one history page asks of the service (its own default).
const _historyPageSize = 20;

/// What the history page shows: the records loaded so far and whether an
/// older page exists to ask for.
class HistoryView {
  const HistoryView({required this.records, required this.canLoadOlder});
  final List<CallRecord> records;
  final bool canLoadOlder;
}

/// The account's call history, one page of the service's answer at a time
/// (GET /v1/calls), the offline cache behind it. It follows the acting account
/// the way the characters do: a login change re-reads the first page.
final historyControllerProvider =
    AsyncNotifierProvider<HistoryController, HistoryView>(
      HistoryController.new,
    );

class HistoryController extends AsyncNotifier<HistoryView> {
  String? _cursor;
  bool _exhausted = false;

  @override
  Future<HistoryView> build() async {
    // A login change is a different account with a different history.
    ref.watch(runtime.hostedAccountIdProvider);
    _cursor = null;
    _exhausted = false;
    final page = await ref
        .watch(runtime.runtimeProvider)
        .history
        .page(limit: _historyPageSize);
    _cursor = page.nextCursor;
    _exhausted = page.nextCursor == null;
    return HistoryView(
      records: [for (final entry in page.entries) _recordOf(entry)],
      canLoadOlder: page.nextCursor != null,
    );
  }

  /// Fetches the next, older page and appends it. A page that cannot be
  /// reached leaves the list as it is; trying again asks again.
  Future<void> loadOlder() async {
    if (_exhausted || _cursor == null) return;
    final cursor = _cursor;
    _cursor = null;
    final current =
        state.value ?? const HistoryView(records: [], canLoadOlder: false);
    try {
      final page = await ref
          .read(runtime.runtimeProvider)
          .history
          .page(before: cursor, limit: _historyPageSize);
      _cursor = page.nextCursor;
      _exhausted = page.nextCursor == null;
      state = AsyncData(
        HistoryView(
          records: [
            ...current.records,
            for (final entry in page.entries) _recordOf(entry),
          ],
          canLoadOlder: page.nextCursor != null,
        ),
      );
    } on Object {
      // The cursor stays where it was: the next try asks for the same page.
      _cursor = cursor;
      rethrow;
    }
  }

  /// Re-reads the first page: after a settlement lands, a reconcile, or a
  /// local deletion.
  Future<void> refresh() async {
    ref.invalidateSelf();
  }

  CallRecord _recordOf(CallHistoryEntry entry) => CallRecord(
    id: entry.call.callId,
    character: entry.character,
    phase: entry.call.open
        ? 'pending'
        : entry.call.status == CallStatuses.failed
        ? 'failed'
        : 'ended',
    createdAt: entry.call.createdAt,
    endConfirmed: !entry.call.open,
    ownerId: '',
    serverCallId: entry.call.callId,
    serverStatus: entry.call.status,
    endReason: entry.call.endReason,
    viduEndReason: entry.call.viduEndReason,
    billedSeconds: entry.call.billedSeconds,
    deductedSeconds: entry.call.deductedSeconds,
    uncoveredSeconds: entry.call.uncoveredSeconds,
    deadlineAt: entry.call.deadlineAt,
  );
}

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

  /// Whether the pages act for a hosted login. Photos are prepared, characters
  /// saved and calls started only for whoever is signed in.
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

  /// Starts the call for a ready character on the hosted service (M4). The
  /// device checks what it can before asking for a billable creation; the
  /// service re-checks everything and answers by name if it refuses.
  Future<void> start(HostedCharacter c) async {
    final accountId = _runtime.account.accountId;
    if (accountId == null) throw const AppFailure('unauthorized');
    final character = c.toCharacter(ownerId: accountId);
    validateCharacterDetails(character, platform: _runtime.platform);
    if (!character.ready) throw const AppFailure('characterIncomplete');
    await _runtime.calls.start(character, accountId);
  }

  /// Reads one call's state back from the service and records what it says.
  /// Only a hosted call has someone to ask; a pre-hosted row's Vidu key is
  /// never read (PRD D-05), so its record stands as it was written.
  Future<void> reconcile(CallRecord record) async {
    final serverCallId = record.serverCallId;
    if (serverCallId == null) throw const AppFailure('notFound');
    await _runtime.calls.reconcile(record.id, serverCallId);
  }
}
