import 'dart:async';

import 'package:xiaoyu/domain/hosted_account.dart';
import 'package:xiaoyu/domain/hosted_call.dart';
import 'package:xiaoyu/domain/hosted_character.dart';
import 'package:xiaoyu/domain/hosted_ports.dart';
import 'package:xiaoyu/domain/models.dart';
import 'package:xiaoyu/domain/voice_catalog.dart';

/// A hosted service that answers from a script and records what the app asked of it.
/// Tokens here are made up and only ever meet fakes.
class FakeHostedApi implements HostedApi {
  @override
  final String baseUrl = 'https://service.test';

  final codeRequests = <String>[];
  final signInCalls = <(String, String)>[];
  final refreshCalls = <String>[];
  final signOutCalls = <(String, String)>[];

  /// The access token presented by each call that needs one, in order.
  final authorizedCalls = <String>[];

  /// What `signIn` and `refresh` hand out. The default expiry is what a
  /// healthy service gives: good for a while, so a kept login does not renew
  /// on every call.
  HostedTokens tokens = HostedTokens(
    accessToken: 'access-1',
    refreshToken: 'refresh-1',
    sessionId: 'session-1',
    expiresAt: DateTime.now().toUtc().add(const Duration(minutes: 15)),
    account: const Account(id: 'user-1', email: 'ada@example.com'),
  );

  /// What a call fails with, once set.
  Object? requestCodeFailure, signInFailure, refreshFailure, signOutFailure;

  /// What `quota` answers: the account's balance.
  Quota balance = const Quota(availableSeconds: 0, frozenSeconds: 0);

  /// What `config` answers: the service's settings, changeable between calls.
  final configCalls = <String>[];
  AppConfig configAnswer = const AppConfig(
    minVersion: '0.0.0',
    forceUpdateVersion: '0.0.0',
    purchaseEnabled: false,
    textChat: true,
    voiceSwitchInCall: true,
    maxCallSeconds: 3600,
    minBalanceSeconds: 60,
    maxCharacters: 5,
  );

  /// What calls that need a token answer in order, one each. Once empty they succeed.
  /// The config calls stand outside this queue; see [configFailure].
  final authorizedFailures = <Object>[];

  /// What `config` answers with when it fails, once set.
  Object? configFailure;

  /// While set, `refresh` waits for it before answering.
  Completer<HostedTokens>? refreshGate;

  /// While set, `quota` waits for it before answering.
  Completer<void>? quotaGate;

  // The characters-and-assets half (M3). The fake plays the service against the
  // reviewed sketches: it validates like the service would, mints its own ids,
  // and advances each avatar through created → processing → success, one word
  // per status query, shared by every caller that asks (PLAN.md 第 110 行).
  final charactersById = <String, HostedCharacter>{};
  final createCalls = <CharacterDraft>[];
  final updateCalls = <(String, CharacterPatch)>[];
  final deleteCalls = <String>[];
  final imageUploads = <({String name, List<int> bytes})>[];
  final avatarCreations = <String>[];

  /// The asset ids the fake minted for those creations, in order. A character
  /// references the asset by this id, not by the picture it came from.
  final createdAvatarIds = <String>[];
  final statusQueries = <String>[];
  final voicesQueries = <String>[];
  final officialQueries = <String>[];

  /// The per-avatar status words, one query apart. Deleteing a character never
  /// removes these: shared assets are not cascade-deleted (CHAR-07).
  final avatarScripts = <String, List<String>>{};

  /// What each call fails with, once set. Unknown characters and avatars fail
  /// with `notFound`; creating past [maxCharacters] fails with
  /// `tooManyCharacters` (the contract's word for the service limit).
  Object? charactersFailure, createFailure, updateFailure, deleteFailure;
  Object? uploadImageFailure, createAvatarFailure, statusFailure;
  Object? voicesFailure, officialFailure;

  /// The largest character count this fake accepts (the config's max_characters;
  /// PLAN.md 第 41 行 makes five the default).
  int maxCharacters = 5;

  /// What `voices` and `officialCharacters` answer: versioned catalogs. The
  /// empty voice catalog is the fake's "the service has nothing to deliver":
  /// the application layer keeps the bundled words in that case (VOICE-01).
  VoiceCatalogSnapshot voiceCatalog = const VoiceCatalogSnapshot(
    version: 'fake-voices-1',
    voices: [],
  );
  OfficialCharacterCatalog officialCatalog = const OfficialCharacterCatalog(
    version: 'fake-official-1',
    items: [],
  );

  int _charactersMinted = 0, _imagesMinted = 0, _avatarsMinted = 0;

  @override
  Future<void> requestCode(String email) async {
    codeRequests.add(email);
    if (requestCodeFailure case final failure?) throw failure;
  }

  @override
  Future<HostedTokens> signIn(
    String email,
    String code, {
    String deviceName = '',
  }) async {
    signInCalls.add((email, code));
    if (signInFailure case final failure?) throw failure;
    return tokens;
  }

  @override
  Future<HostedTokens> refresh(String refreshToken) async {
    refreshCalls.add(refreshToken);
    if (refreshFailure case final failure?) throw failure;
    return await refreshGate?.future ?? tokens;
  }

  @override
  Future<void> signOut(String sessionId, String accessToken) async {
    signOutCalls.add((sessionId, accessToken));
    if (signOutFailure case final failure?) throw failure;
  }

  @override
  Future<Account> account(String accessToken) async {
    authorizedCalls.add(accessToken);
    if (authorizedFailures.isNotEmpty) throw authorizedFailures.removeAt(0);
    return tokens.account;
  }

  @override
  Future<AppConfig> config(String accessToken) async {
    configCalls.add(accessToken);
    authorizedCalls.add(accessToken);
    // The gate asks for the config as soon as a login is open, so a queued
    // answer meant for the quota an account page shows must not be spent on
    // it. What a config call fails with is its own to say.
    if (configFailure case final failure?) throw failure;
    return configAnswer;
  }

  @override
  Future<Quota> quota(String accessToken) async {
    authorizedCalls.add(accessToken);
    await quotaGate?.future;
    if (authorizedFailures.isNotEmpty) throw authorizedFailures.removeAt(0);
    return balance;
  }

  // The account half (M5): the profile, the way out and the quota ledger.
  // The fake keeps the account it hands out in [tokens], so a nickname edit
  // changes what the session sees from here on, exactly as the service keeps
  // one account row.

  final updateAccountCalls = <String?>[];

  /// What a profile update fails with, once set.
  Object? updateAccountFailure;

  /// The quota movements `quotaEntries` answers, newest first.
  List<QuotaEntry> quotaEntryScript = const [];

  /// What quota entry pages fail with, once set.
  Object? quotaEntriesFailure;
  final quotaEntriesRequests = <(String?, int)>[];
  final deleteAccountCalls = <String>[];

  /// Whether the account has been deleted: a later call with the same token
  /// is refused with `unauthorized`, as the contract promises.
  bool accountDeleted = false;

  void _checkDeleted(String accessToken) {
    if (accountDeleted) {
      throw const AppFailure('unauthorized');
    }
  }

  @override
  Future<Account> updateAccount(String accessToken, {String? nickname}) async {
    authorizedCalls.add(accessToken);
    updateAccountCalls.add(nickname);
    if (updateAccountFailure case final failure?) throw failure;
    _checkDeleted(accessToken);
    // The service trims and bounds the nickname; an empty word clears it.
    final trimmed = nickname?.trim() ?? '';
    final kept = trimmed.isEmpty ? null : trimmed;
    if (kept != null && kept.runes.length > 40) {
      throw const AppFailure('invalidRequest');
    }
    final account = Account(
      id: tokens.account.id,
      email: tokens.account.email,
      nickname: kept,
    );
    tokens = HostedTokens(
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
      sessionId: tokens.sessionId,
      expiresAt: tokens.expiresAt,
      account: account,
    );
    return account;
  }

  @override
  Future<void> deleteAccount(String accessToken) async {
    authorizedCalls.add(accessToken);
    deleteAccountCalls.add(accessToken);
    if (authorizedFailures.isNotEmpty) throw authorizedFailures.removeAt(0);
    _checkDeleted(accessToken);
    accountDeleted = true;
  }

  @override
  Future<QuotaEntryPage> quotaEntries(
    String accessToken, {
    String? before,
    int limit = 20,
  }) async {
    authorizedCalls.add(accessToken);
    quotaEntriesRequests.add((before, limit));
    if (quotaEntriesFailure case final failure?) throw failure;
    _checkDeleted(accessToken);
    // The service pages newest first by entry id: `before` resumes just after
    // the entry it names, and the next cursor is the current page's last id
    // while any older entry remains.
    var start = 0;
    if (before != null) {
      final found = quotaEntryScript.indexWhere((e) => '${e.id}' == before);
      if (found < 0) throw const AppFailure('invalidRequest');
      start = found + 1;
    }
    final page = quotaEntryScript.skip(start).take(limit).toList();
    final more = start + page.length < quotaEntryScript.length;
    return QuotaEntryPage(
      entries: page,
      nextCursor: page.isNotEmpty && more ? '${page.last.id}' : null,
    );
  }

  @override
  Future<List<HostedCharacter>> characters(String accessToken) async {
    authorizedCalls.add(accessToken);
    if (charactersFailure case final failure?) throw failure;
    return charactersById.values.toList();
  }

  @override
  Future<HostedCharacter> character(String accessToken, String id) async {
    authorizedCalls.add(accessToken);
    final found = charactersById[id];
    if (found == null) throw const AppFailure('notFound');
    return found;
  }

  @override
  Future<HostedCharacter> createCharacter(
    String accessToken,
    CharacterDraft draft,
  ) async {
    authorizedCalls.add(accessToken);
    if (createFailure case final failure?) throw failure;
    // The service rejects what the client should have checked before sending.
    validateCharacterDraft(draft);
    if (charactersById.length >= maxCharacters) {
      throw const AppFailure('tooManyCharacters');
    }
    // An own asset rides the state its script is at right now; a character from
    // an official source is ready through the asset the service owns (CHAR-09).
    final status = switch (draft) {
      _ when draft.officialCharacterId.isNotEmpty => AssetStatuses.success,
      _ when draft.avatarId.isEmpty => AssetStatuses.draft,
      _ => avatarScripts[draft.avatarId]?.first ?? AssetStatuses.processing,
    };
    final character = HostedCharacter(
      id: 'srv-role-${++_charactersMinted}',
      revision: _charactersMinted,
      name: draft.name,
      summary: draft.summary,
      prompt: draft.prompt,
      openingPrompt: draft.openingPrompt,
      actionStyle: draft.actionStyle,
      voice: draft.voice,
      avatarId: draft.avatarId,
      assetStatus: status,
      officialCharacterId: draft.officialCharacterId,
    );
    createCalls.add(draft);
    charactersById[character.id] = character;
    return character;
  }

  @override
  Future<HostedCharacter> updateCharacter(
    String accessToken,
    String id,
    CharacterPatch patch,
  ) async {
    authorizedCalls.add(accessToken);
    if (updateFailure case final failure?) throw failure;
    final current = charactersById[id];
    if (current == null) throw const AppFailure('notFound');
    if (patch.prompt != null &&
        (patch.prompt!.isEmpty || patch.prompt!.runes.length > 50000)) {
      throw const AppFailure('characterFieldsIncomplete');
    }
    final updated = current.copyWith(
      name: patch.name,
      summary: patch.summary,
      prompt: patch.prompt,
      openingPrompt: patch.openingPrompt,
      actionStyle: patch.actionStyle,
      voice: patch.voice,
      avatarId: patch.avatarId,
      officialCharacterId: patch.officialCharacterId,
      revision: current.revision + 1,
    );
    charactersById[id] = updated;
    updateCalls.add((id, patch));
    return updated;
  }

  @override
  Future<void> deleteCharacter(String accessToken, String id) async {
    authorizedCalls.add(accessToken);
    if (deleteFailure case final failure?) throw failure;
    if (charactersById.remove(id) == null) {
      throw const AppFailure('notFound');
    }
    deleteCalls.add(id);
  }

  @override
  Future<String> uploadImage(
    String accessToken, {
    required String name,
    required List<int> bytes,
  }) async {
    authorizedCalls.add(accessToken);
    imageUploads.add((name: name, bytes: bytes));
    if (uploadImageFailure case final failure?) throw failure;
    return 'image-${++_imagesMinted}';
  }

  @override
  Future<CreatedAvatar> createAvatar(String accessToken, String imageId) async {
    authorizedCalls.add(accessToken);
    avatarCreations.add(imageId);
    if (createAvatarFailure case final failure?) throw failure;
    final avatarId = 'avatar-${++_avatarsMinted}';
    createdAvatarIds.add(avatarId);
    // The creation response itself is never readiness (CHAR-03): the first
    // query reports `created`.
    avatarScripts[avatarId] = [
      AssetStatuses.created,
      AssetStatuses.processing,
      AssetStatuses.success,
    ];
    return CreatedAvatar(avatarId: avatarId, status: AssetStatuses.created);
  }

  @override
  Future<AvatarStatusReport> avatarStatus(
    String accessToken,
    String avatarId,
  ) async {
    authorizedCalls.add(accessToken);
    statusQueries.add(avatarId);
    if (statusFailure case final failure?) throw failure;
    final script = avatarScripts[avatarId];
    if (script == null) throw const AppFailure('notFound');
    final status = script.first;
    if (script.length > 1) script.removeAt(0);
    return AvatarStatusReport(avatarId: avatarId, status: status);
  }

  @override
  Future<OfficialCharacterCatalog> officialCharacters(
    String accessToken,
  ) async {
    authorizedCalls.add(accessToken);
    officialQueries.add(accessToken);
    if (officialFailure case final failure?) throw failure;
    return officialCatalog;
  }

  @override
  Future<VoiceCatalogSnapshot> voices(String accessToken) async {
    authorizedCalls.add(accessToken);
    voicesQueries.add(accessToken);
    if (voicesFailure case final failure?) throw failure;
    return voiceCatalog;
  }

  // The calls half (M4). The fake answers from the scripted fields below and
  // records what was asked, so a test can see the idempotency key that went out
  // and hand back whichever refusal or replay it needs.

  /// What `createCall` was asked, in order: character id and idempotency key.
  final createCallRequests = <(String, String)>[];

  /// What `createCall` answers once set; cleared after one call.
  Object? createCallFailure;

  /// The opening `createCall` answers with.
  CallOpening opening = CallOpening(
    callId: 'call-1',
    status: CallStatuses.prepared,
    rtc: const {
      'app_id': 'fake-app',
      'channel_id': 'fake-channel',
      'user_id': 'fake-user',
      'token': 'fake-rtc-token',
    },
    ticket: 'fake-ticket',
    ticketExpiresAt: DateTime.now().toUtc().add(const Duration(seconds: 60)),
    deadlineAt: null,
    createdAt: DateTime.now().toUtc(),
    repeated: false,
  );

  /// What `callDetail` and `endCall` answer with.
  CallStatus callStatus = CallStatus(
    callId: 'call-1',
    characterId: 'srv-role-1',
    status: CallStatuses.settled,
    createdAt: DateTime.now().toUtc(),
    endReason: 'user_end',
    billedSeconds: 30,
    deductedSeconds: 30,
    uncoveredSeconds: 0,
  );

  /// What the detail and end calls fail with, once set.
  Object? callStatusFailure;

  /// The call ids the detail and end calls were asked about, in order.
  final statusCalls = <String>[];
  final finishCalls = <String>[];

  /// What `callTicket` answers with, and what it fails with once set.
  CallTicket ticket = CallTicket(
    ticket: 'fake-ticket-2',
    expiresAt: DateTime.now().toUtc().add(const Duration(seconds: 60)),
  );
  Object? ticketFailure;
  final ticketRequests = <String>[];

  /// What `callMessages` answers with, and what it fails with once set.
  List<CallTranscript> transcripts = const [];
  Object? messagesFailure;
  final messageRequests = <(String, int?, int?)>[];

  /// What `callHistory` answers with, and what it fails with once set.
  CallHistoryPage historyPage = const CallHistoryPage(
    calls: [],
    nextCursor: null,
  );
  Object? historyFailure;
  final historyRequests = <(DateTime?, int?)>[];

  @override
  Future<CallOpening> createCall(
    String accessToken, {
    required String characterId,
    required String idempotencyKey,
  }) async {
    authorizedCalls.add(accessToken);
    createCallRequests.add((characterId, idempotencyKey));
    if (createCallFailure case final failure?) {
      createCallFailure = null;
      throw failure;
    }
    return opening;
  }

  @override
  Future<CallStatus> callDetail(String accessToken, String callId) async {
    authorizedCalls.add(accessToken);
    statusCalls.add(callId);
    if (callStatusFailure case final failure?) throw failure;
    return callStatus;
  }

  @override
  Future<CallStatus> endCall(String accessToken, String callId) async {
    authorizedCalls.add(accessToken);
    finishCalls.add(callId);
    if (callStatusFailure case final failure?) {
      callStatusFailure = null;
      throw failure;
    }
    return callStatus;
  }

  final deleteCallRequests = <String>[];

  /// What `deleteCall` fails with, once set.
  Object? deleteCallFailure;

  @override
  Future<void> deleteCall(String accessToken, String callId) async {
    authorizedCalls.add(accessToken);
    deleteCallRequests.add(callId);
    if (deleteCallFailure case final failure?) throw failure;
  }

  @override
  Future<CallTicket> callTicket(String accessToken, String callId) async {
    authorizedCalls.add(accessToken);
    ticketRequests.add(callId);
    if (ticketFailure case final failure?) {
      ticketFailure = null;
      throw failure;
    }
    return ticket;
  }

  @override
  Future<List<CallTranscript>> callMessages(
    String accessToken,
    String callId, {
    int? after,
    int? limit,
  }) async {
    authorizedCalls.add(accessToken);
    messageRequests.add((callId, after, limit));
    if (messagesFailure case final failure?) throw failure;
    // The service pages ascending by sequence: only what lies past `after`,
    // never more than `limit`.
    final window = transcripts
        .where((line) => after == null || line.seq > after)
        .toList();
    return limit == null ? window : window.take(limit).toList();
  }

  @override
  Future<CallHistoryPage> callHistory(
    String accessToken, {
    DateTime? before,
    int? limit,
  }) async {
    authorizedCalls.add(accessToken);
    historyRequests.add((before, limit));
    if (historyFailure case final failure?) throw failure;
    return historyPage;
  }
}
