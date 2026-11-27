import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xiaoyu/data/services/vidu_signaling.dart';
import 'package:xiaoyu/domain/models.dart';
import 'package:xiaoyu/domain/vidu_platform.dart';

import '../support/fixture.dart';

void main() {
  for (final platform in ViduPlatform.values) {
    testWidgets('the runtime hands $platform to every service', (tester) async {
      final fixture = Fixture(platform: platform);
      await fixture.open();
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        await fixture.close();
      });
      final app = fixture.app;
      expect(app.platform, platform);
      expect(app.api.platform, platform);
      expect(app.calls.platform, platform);
      // Built but never connected, so the offline test makes no network access.
      final signaling = app.calls.signalFactory(
        const Credential('offline-account', 'test-only-key'),
        'live',
      ) as ViduSignaling;
      expect(signaling.platform, platform);
      await signaling.close();
    });
  }
}
