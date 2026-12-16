import 'package:xiaoyu/application/call_coordinator.dart';
import 'package:xiaoyu/domain/models.dart';

import '../application/call_coordinator_test.dart' as fake;

/// The calls as far as a test needs them: it only notes what it is asked, and asks
/// the platform nothing.
class SpyCalls extends CallCoordinator {
  SpyCalls()
    : super(
        api: fake.FakeApi(),
        store: fake.FakeStore(),
        signalFactory: (_, _) => fake.FakeSignal(),
        rtcFactory: fake.FakeRtc.new,
        microphonePermission: () async => true,
      );

  final asked = <String>[];

  @override
  Future<bool> reconcile(
    String callId,
    String liveId,
    Credential credential,
  ) async {
    asked.add('$callId with the key of ${credential.id}');
    return false;
  }
}
