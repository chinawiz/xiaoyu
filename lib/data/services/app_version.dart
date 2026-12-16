import 'package:package_info_plus/package_info_plus.dart';

/// The version of the build that is running, as the platform that installed it
/// reports it: the same number the store pages show, which Flutter puts on
/// iOS and Android from pubspec's `version`. An empty string when the platform
/// does not answer, so that no update gate stands on a version nothing could
/// read — a version nobody can read gates nobody.
Future<String> appVersionFromPlatform() async {
  try {
    return (await PackageInfo.fromPlatform()).version;
  } on Object {
    // No plugin answer here (a test, or a platform without it): unusable.
    return '';
  }
}
