import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xiaoyu/app/app.dart';
import 'package:xiaoyu/app/locale_controller.dart';
import 'package:xiaoyu/domain/models.dart' show AppFailure;
import 'package:xiaoyu/domain/language.dart';
import 'package:xiaoyu/ui/core/controls.dart' show AppButton;

import '../support/fake_hosted_api.dart';
import '../support/fixture.dart';
import '../support/offline.dart';

Future<({Fixture fixture, FakeHostedApi api, MemorySecure secure})> open(
  WidgetTester tester, {
  DateTime Function()? now,
}) async {
  final api = FakeHostedApi();
  final secure = MemorySecure();
  final fixture = Fixture(
    hosted: api,
    secure: secure,
    now: now,
    signedIn: false,
  );
  await fixture.open();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await fixture.close();
  });
  await fixture.pump(tester, route: '/login');
  await tester.pumpAndSettle();
  return (fixture: fixture, api: api, secure: secure);
}

Finder field(String name) => find.byKey(Key('sign-in-$name'));

Future<void> type(WidgetTester tester, String name, String text) =>
    tester.enterText(field(name), text);

String path(Fixture fixture) =>
    fixture.container.read(routerProvider).state.uri.path;

bool enabled(WidgetTester tester, String key) =>
    tester.widget<AppButton>(find.byKey(Key(key))).onPressed != null;

Future<void> choose(
  WidgetTester tester,
  Fixture fixture,
  LanguagePreference preference,
) async {
  await fixture.container
      .read(localeControllerProvider.notifier)
      .select(preference);
}

void main() {
  testWidgets(
    'the sign-in page asks for an invited address and a code, and says '
    'that only invited addresses can sign in',
    (tester) async {
      final opened = await open(tester);
      expect(path(opened.fixture), '/login');
      expect(
        tester.widget<Text>(find.byKey(const Key('sign-in-title'))).data,
        '登录',
      );
      for (final words in ['邮箱', '验证码', '获取验证码']) {
        expect(find.text(words), findsOneWidget);
      }
      expect(find.text('内测期间仅限受邀邮箱，验证码只会发到受邀的邮箱。'), findsOneWidget);
      expect(find.text('收不到验证码？请稍后再试，并确认邮箱在受邀名单里。'), findsOneWidget);
      // Nobody is asked for a key of any kind any more.
      expect(find.textContaining('API Key'), findsNothing);
      expect(find.textContaining('Vidu'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'an address that cannot be one is refused in words, and nothing is '
    'asked of the service',
    (tester) async {
      final opened = await open(tester);
      await type(tester, 'email', 'ada');
      await tester.pump();
      await tester.tap(find.byKey(const Key('sign-in-send')));
      await tester.pump();
      expect(opened.api.codeRequests, isEmpty);
      expect(find.text('邮箱格式不正确，请检查。'), findsOneWidget);
      expect(enabled(tester, 'sign-in-send'), isTrue);
    },
  );

  testWidgets('asking for a code tidies the address, and the page then keeps a '
      'minute by the clock', (tester) async {
    var now = DateTime.utc(2026, 12, 15, 12);
    final opened = await open(tester, now: () => now);
    await type(tester, 'email', '  Ada@Example.com ');
    await tester.pump();

    await tester.tap(find.byKey(const Key('sign-in-send')));
    await tester.pumpAndSettle();

    expect(opened.api.codeRequests, ['ada@example.com']);
    expect(find.text('如果这个邮箱在受邀名单里，验证码已经发出，10 分钟内有效。'), findsOneWidget);
    expect(find.byKey(const Key('sign-in-send')), findsNothing);
    expect(find.byKey(const Key('sign-in-countdown')), findsOneWidget);
    expect(find.text('60 秒后可重发'), findsOneWidget);

    // Thirty-five seconds pass without a tick reaching the page, as while the app
    // is in the background. A rebuild for another reason (here: other words) must
    // already know, without waiting for the next tick.
    now = now.add(const Duration(seconds: 35));
    await choose(tester, opened.fixture, LanguagePreference.en);
    await tester.pump();
    expect(find.text('Resend in 25 seconds'), findsOneWidget);
    await choose(tester, opened.fixture, LanguagePreference.zh);
    await tester.pump();
    expect(find.text('25 秒后可重发'), findsOneWidget);

    // Tapping the countdown asks for nothing.
    await tester.tap(find.byKey(const Key('sign-in-countdown')));
    now = now.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('24 秒后可重发'), findsOneWidget);
    expect(opened.api.codeRequests, ['ada@example.com']);

    // The minute is up: asking is possible again.
    now = now.add(const Duration(seconds: 25));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sign-in-countdown')), findsNothing);
    expect(enabled(tester, 'sign-in-send'), isTrue);
    await tester.tap(find.byKey(const Key('sign-in-send')));
    await tester.pumpAndSettle();
    expect(opened.api.codeRequests, ['ada@example.com', 'ada@example.com']);
  });

  testWidgets('while the countdown runs, only the countdown is redrawn', (
    tester,
  ) async {
    await open(tester);
    await type(tester, 'email', 'ada@example.com');
    await tester.pump();
    await tester.tap(find.byKey(const Key('sign-in-send')));
    await tester.pumpAndSettle();
    final counts = <String, int>{};
    final previous = debugOnRebuildDirtyWidget;
    debugOnRebuildDirtyWidget = (element, _) {
      counts.update(
        element.widget.runtimeType.toString(),
        (n) => n + 1,
        ifAbsent: () => 1,
      );
    };
    try {
      await tester.pump(const Duration(seconds: 1));
    } finally {
      debugOnRebuildDirtyWidget = previous;
    }
    expect(counts['SignInScreen'] ?? 0, 0);
    expect(counts['Scaffold'] ?? 0, 0);
    expect(counts['ResendCountdown'] ?? 0, greaterThan(0));
  });

  testWidgets('the sign-in button waits for an address and six digits', (
    tester,
  ) async {
    final opened = await open(tester);
    expect(enabled(tester, 'sign-in-submit'), isFalse);
    await type(tester, 'email', 'ada@example.com');
    await tester.pump();
    expect(enabled(tester, 'sign-in-submit'), isFalse);
    await type(tester, 'code', '04291');
    await tester.pump();
    expect(enabled(tester, 'sign-in-submit'), isFalse);
    await type(tester, 'code', '042917');
    await tester.pump();
    expect(enabled(tester, 'sign-in-submit'), isTrue);
    expect(opened.api.signInCalls, isEmpty);
  });

  testWidgets('a code the service refuses is said so, and the person can try '
      'again', (tester) async {
    final opened = await open(tester);
    opened.api.signInFailure = const AppFailure('codeRejected', status: 401);
    await type(tester, 'email', 'ada@example.com');
    await type(tester, 'code', '000000');
    await tester.pump();
    await tester.tap(find.byKey(const Key('sign-in-submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(opened.api.signInCalls, [('ada@example.com', '000000')]);
    expect(find.text('验证码不正确或已过期，请重新获取。'), findsOneWidget);
    expect(path(opened.fixture), '/login');
    expect(opened.secure.values, isEmpty);
    expect(enabled(tester, 'sign-in-submit'), isTrue);
    // What was typed is still there.
    expect(
      tester
          .widget<EditableText>(
            find.descendant(
              of: field('email'),
              matching: find.byType(EditableText),
            ),
          )
          .controller
          .text,
      'ada@example.com',
    );
  });

  testWidgets('the right code signs the person in, keeps the login in secure '
      'storage and takes them home', (tester) async {
    final opened = await open(tester);
    await type(tester, 'email', 'Ada@Example.com');
    await type(tester, 'code', '042917');
    await tester.pump();
    await tester.tap(find.byKey(const Key('sign-in-submit')));
    await tester.pumpAndSettle();

    expect(opened.api.signInCalls, [('ada@example.com', '042917')]);
    expect(opened.secure.values['hosted.session'], contains('access-1'));
    expect(path(opened.fixture), '/');
    expect(find.byKey(const Key('tab-0')).hitTestable(), findsOneWidget);
  });

  testWidgets('a service that cannot be reached is said so, and what was typed '
      'stays', (tester) async {
    final opened = await open(tester);
    opened.api.requestCodeFailure = const AppFailure('network');
    await type(tester, 'email', 'ada@example.com');
    await tester.pump();
    await tester.tap(find.byKey(const Key('sign-in-send')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('网络连接不上，请检查网络后重试。'), findsOneWidget);
    expect(
      tester
          .widget<EditableText>(
            find.descendant(
              of: field('email'),
              matching: find.byType(EditableText),
            ),
          )
          .controller
          .text,
      'ada@example.com',
    );
    expect(enabled(tester, 'sign-in-send'), isTrue);
    expect(find.byKey(const Key('sign-in-countdown')), findsNothing);
  });

  testWidgets('another address can be asked for while the first one waits', (
    tester,
  ) async {
    final opened = await open(tester);
    await type(tester, 'email', 'ada@example.com');
    await tester.pump();
    await tester.tap(find.byKey(const Key('sign-in-send')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sign-in-countdown')), findsOneWidget);

    await type(tester, 'email', 'bo@example.com');
    await tester.pump();
    expect(find.byKey(const Key('sign-in-countdown')), findsNothing);
    await tester.tap(find.byKey(const Key('sign-in-send')));
    await tester.pumpAndSettle();
    expect(opened.api.codeRequests, ['ada@example.com', 'bo@example.com']);

    // Back to the first address: its minute is still being kept.
    await type(tester, 'email', 'ada@example.com');
    await tester.pump();
    expect(find.byKey(const Key('sign-in-countdown')), findsOneWidget);
    expect(opened.api.codeRequests, ['ada@example.com', 'bo@example.com']);
  });

  testWidgets(
    'the words can be changed from the sign-in page, without a login',
    (tester) async {
      final opened = await open(tester);
      await tester.tap(find.byKey(const Key('sign-in-language')));
      await tester.pumpAndSettle();
      expect(path(opened.fixture), '/language');
      expect(find.text('English'), findsOneWidget);
      expect(opened.api.codeRequests, isEmpty);
      expect(opened.api.signInCalls, isEmpty);
    },
  );
}
