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

      // A pre-hosted row names no call of the service's: there is nothing to
      // ask, and no Vidu key is read to ask with (PRD D-12).
      await expectLater(
        controller.reconcile(
          CallRecord(
            id: 'old-call',
            character: companion,
            phase: 'pending',
            createdAt: DateTime.utc(2026, 1, 1),
            endConfirmed: false,
            ownerId: 'old-account',
            liveId: 'live-old',
          ),
        ),
        throwsA(isA<AppFailure>().having((e) => e.code, 'code', 'notFound')),
      );

      expect(secure.reads, isEmpty);
      // A hosted record does reach the service, through its call id.
      await controller.reconcile(
        CallRecord(
          id: 'srv-call-1',
          character: companion,
          phase: 'pending',
          createdAt: DateTime.utc(2026, 1, 1),
          endConfirmed: false,
          ownerId: 'user-1',
          serverCallId: 'srv-call-1',
        ),
      );
      expect(
        (fixture.app.calls as SpyCalls).asked.single,
        'srv-call-1 against srv-call-1',
      );
      expect(tester.takeException(), isNull);
    },
  );
}
