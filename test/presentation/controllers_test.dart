import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show SizedBox;
import 'package:xiaoyu/domain/models.dart';
import 'package:xiaoyu/presentation/controllers.dart';

import '../support/fixture.dart';
import '../support/offline.dart';
import '../support/spy_calls.dart';

void main() {
  testWidgets(
    'checking an older call never reads the key an older version kept',
    (tester) async {
      final secure = MemorySecure();
      await secure.write(key: 'vidu.old-account', value: 'a-key-left-behind');
      final fixture = Fixture(secure: secure, callsOverride: SpyCalls());
      await fixture.open();
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        await fixture.close();
      });
      final controller = fixture.container.read(controllerProvider);
      secure.reads.clear();

      await expectLater(
        controller.reconcile(
          CallRecord(
            id: 'old-call',
            character: companion,
            phase: 'pending',
            createdAt: DateTime.utc(2026, 1, 1),
            endConfirmed: false,
            credentialId: 'old-account',
            liveId: 'live-old',
          ),
        ),
        throwsA(isA<AppFailure>().having((e) => e.code, 'code', 'missingKey')),
      );

      // The service holds the key now (PRD D-12); nothing here may send one.
      expect(secure.reads, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );
}
