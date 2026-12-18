import 'package:xiaoyu/application/call_coordinator.dart';

import '../application/call_coordinator_test.dart' as fake;

/// The calls as far as a test needs them: it only notes what it is asked, and
/// asks the service nothing.
class SpyCalls extends CallCoordinator {
  SpyCalls()
    : super(
        gateway: fake.FakeGateway(),
        store: fake.FakeStore(),
        rtcFactory: fake.FakeRtc.new,
        microphonePermission: () async => true,
      );

  final asked = <String>[];

  @override
  Future<bool> reconcile(String callId, String serverCallId) async {
    asked.add('$callId against $serverCallId');
    return false;
  }
}
