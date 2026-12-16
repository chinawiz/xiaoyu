import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xiaoyu/data/services/app_version.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('dev.fluttercommunity.plus/package_info');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  // First: the package keeps one answer per process, so the platform must be
  // asked while nothing is cached yet.
  test('answers with a version nobody can read when the platform does not '
      'answer, instead of throwing', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall methodCall) async {
          throw MissingPluginException();
        });
    expect(await appVersionFromPlatform(), '');
  });

  test('reports the version the platform keeps for this build', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall methodCall) async {
          if (methodCall.method == 'getAll') {
            return <String, dynamic>{
              'appName': 'wenyan',
              'buildNumber': '1',
              'packageName': 'com.example.wenyan',
              'version': '0.1.0',
              'installerStore': null,
            };
          }
          return null;
        });
    expect(await appVersionFromPlatform(), '0.1.0');
  });
}
