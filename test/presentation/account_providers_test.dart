import 'dart:async';

import 'package:material_ui/material_ui.dart' show SizedBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:xiaoyu/application/account_session.dart';
import 'package:xiaoyu/presentation/account_providers.dart';

import '../support/fake_hosted_api.dart';
import '../support/fixture.dart';
import '../support/offline.dart';

Future<void> closeWith(Fixture fixture, WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await fixture.close();
}

void main() {
  testWidgets(
    'the login is one object for the whole app, and its shown state follows it',
    (tester) async {
      final api = FakeHostedApi();
      final fixture = Fixture(
        hosted: api,
        secure: MemorySecure(),
        signedIn: false,
      );
      await fixture.open();
      addTearDown(() => closeWith(fixture, tester));
      final container = fixture.container;

      final session = container.read(accountSessionProvider);
      expect(container.read(accountSessionProvider), same(session));

      final signedIn = Completer<AccountState>();
      final shown = container.listen(accountStateProvider, (_, next) {
        if (next.signedIn && !signedIn.isCompleted) signedIn.complete(next);
      }, fireImmediately: true);
      addTearDown(shown.close);
      expect(container.read(accountStateProvider).signedIn, isFalse);

      await session.signIn('ada@example.com', '042917');

      expect((await signedIn.future).account?.id, 'user-1');
      await session.authorized(api.quota);
      expect(api.authorizedCalls, ['access-1']);
    },
  );

  testWidgets('letting go of the app stops the login object from notifying', (
    tester,
  ) async {
    final api = FakeHostedApi();
    final fixture = Fixture(
      hosted: api,
      secure: MemorySecure(),
      signedIn: false,
    );
    await fixture.open();
    final session = fixture.container.read(accountSessionProvider);

    await closeWith(fixture, tester);

    // Nothing is listening any more, and nothing complains that something was missed.
    await session.signIn('ada@example.com', '042917');
  });
}
