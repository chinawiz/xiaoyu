import 'hosted_account.dart';
import 'hosted_call.dart';
import 'hosted_character.dart';
import 'voice_catalog.dart';

/// Keeps the login between runs. Whatever implements it is the only place the tokens may
/// be kept, and the only place allowed to read them back.
abstract class LoginStore {
  Future<HostedTokens?> load();
  Future<void> save(HostedTokens tokens);
  Future<void> clear();
}

/// How much calling credit an account has, in seconds.
class Quota {
  const Quota({required this.availableSeconds, required this.frozenSeconds});
  final int availableSeconds, frozenSeconds;
}

/// The rules and switches the app follows, as the service delivers them.
class AppConfig {
  const AppConfig({
    required this.minVersion,
    required this.forceUpdateVersion,
    required this.purchaseEnabled,
    required this.textChat,
    required this.voiceSwitchInCall,
    required this.maxCallSeconds,
    required this.minBalanceSeconds,
    required this.maxCharacters,
    this.announcementTitle,
    this.announcementBody,
  });
  final String minVersion, forceUpdateVersion;
  final bool purchaseEnabled, textChat, voiceSwitchInCall;
  final int maxCallSeconds, minBalanceSeconds, maxCharacters;

  /// `null` while there is no announcement.
  final String? announcementTitle, announcementBody;
}

/// The hosted service as the app uses it.
abstract class HostedApi {
  /// The address this client talks to. Empty when the build names no service;
  /// the WebSocket control channel joins there.
  String get baseUrl;

  /// Asks the service to send a verification code. It answers the same way whether or not
  /// it sent one, so the caller cannot tell whether the address was invited.
  Future<void> requestCode(String email);

  /// Trades a verification code for a login. Signing up and signing in are the same call.
  Future<HostedTokens> signIn(String email, String code, {String deviceName});

  /// Trades a refresh token for a new pair of tokens. Each refresh token works once.
  Future<HostedTokens> refresh(String refreshToken);

  /// Ends the login `sessionId` stands for. The calls from here on act for whoever holds
  /// `accessToken`.
  Future<void> signOut(String sessionId, String accessToken);

  Future<Account> account(String accessToken);

  Future<AppConfig> config(String accessToken);

  Future<Quota> quota(String accessToken);

  // The characters-and-assets half of the service, as the reviewed contract
  // (contracts/openapi.yaml, 角色 group) spells it. The built-in client talks
  // to the endpoints through the generated client; tests use a fake that plays
  // the same shapes.

  /// The account's characters, the authority the local cache projects (CHAR-05).
  Future<List<HostedCharacter>> characters(String accessToken);

  /// Creates a character and returns it with the id the service minted (ID-02).
  Future<HostedCharacter> createCharacter(
    String accessToken,
    CharacterDraft draft,
  );

  /// Reads one character back (GET /v1/characters/{id}).
  Future<HostedCharacter> character(String accessToken, String id);

  /// Saves an edit; the service confirms the new revision (PRD §13.3).
  Future<HostedCharacter> updateCharacter(
    String accessToken,
    String id,
    CharacterPatch patch,
  );

  /// Deletes a character. Shared assets are not cascade-deleted (CHAR-07).
  Future<void> deleteCharacter(String accessToken, String id);

  /// Keeps an original image with the service, ready for the 90-day rebuild
  /// (CHAR-08). The reviewed contract takes the picture as raw bytes with a
  /// content type the file header names (POST /v1/images); the answer is the
  /// image id the service assigned.
  Future<String> uploadImage(
    String accessToken, {
    required String name,
    required List<int> bytes,
  });

  /// Asks the service to create the Vidu avatar asset for an uploaded image.
  /// The request carries no platform credential — the service holds the key
  /// (PRD §22.1). The answer's status is never taken as readiness (CHAR-03).
  Future<CreatedAvatar> createAvatar(String accessToken, String imageId);

  /// Queries an avatar asset's processing status (GET /v1/avatars/{id}).
  Future<AvatarStatusReport> avatarStatus(String accessToken, String avatarId);

  /// The official recommended characters, pre-built and shared (CHAR-09,
  /// PLAN.md 第 85 行), with the version they were delivered under.
  Future<OfficialCharacterCatalog> officialCharacters(String accessToken);

  /// The realtime voice catalog with its version (VOICE-01, PLAN.md 第 231 行).
  Future<VoiceCatalogSnapshot> voices(String accessToken);

  // The calls half of the service, as the reviewed contract spells it
  // (contracts/openapi.yaml, 通话 group). Creating is billable and is never
  // retried by the client (CALL-15); the idempotency key belongs to whoever
  // submits it.

  /// Creates one call and answers it with its RTC join facts and, on a fresh
  /// creation, the one-time control-channel ticket.
  Future<CallOpening> createCall(
    String accessToken, {
    required String characterId,
    required String idempotencyKey,
  });

  /// Reads one call's state and settlement back (GET /v1/calls/{id}).
  Future<CallStatus> callDetail(String accessToken, String callId);

  /// Hangs the call up (POST /v1/calls/{id}/end, END-01). Idempotent.
  Future<CallStatus> endCall(String accessToken, String callId);

  /// Mints a fresh one-time control-channel ticket (CALL-19). Refuses with
  /// `callEnded` when the call has no channel to come back to.
  Future<CallTicket> callTicket(String accessToken, String callId);

  /// One page of a call's transcript, ascending by sequence (CALL-12).
  Future<List<CallTranscript>> callMessages(
    String accessToken,
    String callId, {
    int? after,
    int? limit,
  });

  /// The account's call history, newest first, one page at a time.
  Future<CallHistoryPage> callHistory(
    String accessToken, {
    DateTime? before,
    int? limit,
  });
}

/// Who the app acts for on the hosted service, and how its calls carry the
/// login. The data layer depends on this instead of touching tokens itself.
abstract class HostedSession {
  /// The account the login acts for, or `null` while nobody is signed in.
  String? get accountId;

  /// Runs `call` with an access token the service will accept (see
  /// `AccountSession.authorized` for the renewal and trade-in rules).
  Future<T> authorized<T>(Future<T> Function(String accessToken) call);
}
