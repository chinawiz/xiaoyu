import 'hosted_account.dart';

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
}
