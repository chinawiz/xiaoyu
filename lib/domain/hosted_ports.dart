import 'hosted_account.dart';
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

  // The characters-and-assets half of the service. The service-side endpoints
  // are still under contract review (docs/BACKEND_CONTRACT_PROPOSAL.md §2), so
  // the built-in client refuses these until the reviewed contract has been
  // copied into contracts/openapi.yaml and the client regenerated; tests use a
  // fake that plays the reviewed sketches. Signatures are 契约落地后复核.

  /// The account's characters, the authority the local cache projects (CHAR-05).
  Future<List<HostedCharacter>> characters(String accessToken);

  /// Creates a character and returns it with the id the service minted (ID-02).
  Future<HostedCharacter> createCharacter(
    String accessToken,
    CharacterDraft draft,
  );

  /// Reads one character back (docs/BACKEND_CONTRACT_PROPOSAL.md §2.3).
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
  /// (CHAR-08). Answers with the image id the service assigned (契约落地后复核：
  /// 提案 §2.6 的上传形态——multipart 或签发直传——由评审定，先按字节上传预写).
  Future<String> uploadImage(
    String accessToken, {
    required String name,
    required List<int> bytes,
  });

  /// Asks the service to create the Vidu avatar asset for an uploaded image.
  /// The request carries no platform credential — the service holds the key
  /// (PRD §22.1). The answer's status is never taken as readiness (CHAR-03).
  Future<CreatedAvatar> createAvatar(String accessToken, String imageId);

  /// Queries an avatar asset's processing status (docs/BACKEND_CONTRACT_PROPOSAL.md §2.8).
  Future<AvatarStatusReport> avatarStatus(String accessToken, String avatarId);

  /// The official recommended characters, pre-built and shared (CHAR-09,
  /// PLAN.md 第 85 行), with the version they were delivered under.
  Future<OfficialCharacterCatalog> officialCharacters(String accessToken);

  /// The realtime voice catalog with its version (VOICE-01, PLAN.md 第 231 行).
  Future<VoiceCatalogSnapshot> voices(String accessToken);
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
