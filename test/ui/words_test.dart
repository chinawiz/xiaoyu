import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show SizedBox;

import '../support/fixture.dart';

void main() {
  for (final file in ['app_zh.arb', 'app_en.arb']) {
    test('the words in $file never ask for a key', () {
      final words = (jsonDecode(
        File('lib/l10n/$file').readAsStringSync(),
      ) as Map).cast<String, Object?>();
      final asking = [
        for (final MapEntry(key: name, value: value) in words.entries)
          if (!name.startsWith('@') &&
              '$value'.contains(RegExp('API Key|Vidu Key|API 密钥')))
            name,
      ];
      expect(asking, isEmpty);
    });
  }

  testWidgets('settings says where things are kept, in words of this version', (
    tester,
  ) async {
    final fixture = Fixture();
    await fixture.open();
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await fixture.close();
    });
    await fixture.pump(tester, route: '/settings');
    await tester.pumpAndSettle();

    expect(find.textContaining('只保存在本机'), findsOneWidget);
    expect(find.textContaining('API Key'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('about calls this version a beta', (tester) async {
    final fixture = Fixture();
    await fixture.open();
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await fixture.close();
    });
    await fixture.pump(tester, route: '/settings');
    await tester.pumpAndSettle();

    expect(find.text('温言 · 内测版'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('about says so in English too', (tester) async {
    final fixture = Fixture(locale: 'en');
    await fixture.open();
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await fixture.close();
    });
    await fixture.pump(tester, route: '/settings');
    await tester.pumpAndSettle();

    expect(find.text('Wenyan · Beta'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
