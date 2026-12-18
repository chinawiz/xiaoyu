import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xiaoyu/app/app.dart';
import 'package:xiaoyu/app/runtime.dart';
import 'package:xiaoyu/domain/hosted_character.dart';
import 'package:xiaoyu/presentation/controllers.dart';

import 'package:xiaoyu/presentation/adult_gate.dart';

import '../support/fixture.dart';
import '../support/fake_hosted_api.dart';

class _ProcessingController extends ScreenController {
  _ProcessingController(super.runtime);
  var submissions = 0;
  @override
  Future<HostedCharacter> submitCharacter(
    HostedCharacter value, {
    String? editId,
  }) async {
    submissions++;
    // The first save creates the character with its asset; the second patches
    // the words (an asset id rides the creation, as CHAR-10 attaches it).
    final toSave = submissions == 1
        ? value.copyWith(avatarId: 'processing-asset')
        : value;
    await saveCharacter(toSave, editId: editId);
    final published = await character(value.id, editId: editId);
    // The editor's view rides ahead of the cache while the cloud prepares;
    // only the second save is ready to leave by.
    return published!.copyWith(
      assetStatus: submissions == 1
          ? AssetStatuses.processing
          : AssetStatuses.success,
    );
  }
}

void main() {
  testWidgets(
    'submit shows processing and rechecks before leaving the editor',
    (tester) async {
      final fixture = Fixture();
      await fixture.open();
      addTearDown(fixture.close);
      // The cloud prepares the asset across two status queries: the save lands
      // it processing, a later query sees it success.
      (fixture.app.hosted as FakeHostedApi).avatarScripts['processing-asset'] =
          [AssetStatuses.processing, AssetStatuses.success];
      final controller = _ProcessingController(fixture.app);
      final container = ProviderContainer(
        overrides: [
          runtimeProvider.overrideWithValue(fixture.app),
          screenAwakeProvider.overrideWithValue((_) async {}),
          // These suites run on a device that confirmed long ago; the gate has its own suite.
          storedAdultConfirmationProvider.overrideWithValue(true),
          controllerProvider.overrideWithValue(controller),
          officialCatalogProvider.overrideWith(
            (ref) async => const OfficialCharacterCatalog(
              version: 'fake-official-1',
              items: [],
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      tester.platformDispatcher.localesTestValue = [const Locale('zh')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const XiaoyuApp(),
        ),
      );
      await tester.pumpAndSettle();
      final router = container.read(routerProvider);
      router.push<void>('/edit/new').ignore();
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('character-name')),
        '云端处理的形象',
      );
      await tester.enterText(
        find.byKey(const Key('persona-input')),
        'A companion that finishes preparing in the cloud.',
      );
      final submit = find.byKey(const Key('editor-save'));
      await tester.scrollUntilVisible(
        submit,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(controller.submissions, 1);
      expect(router.state.uri.path, '/edit/new');
      expect(find.textContaining('云端形象正在处理中'), findsOneWidget);
      expect(find.textContaining('请补全名称、人设、就绪形象'), findsNothing);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(controller.submissions, 2);
      expect(router.state.uri.path, '/');
      final saved = await tester.runAsync(
        () => fixture.app.hostedCharacters.watch().first,
      );
      final row = saved!.where((c) => c.name == '云端处理的形象').single;
      expect(row.avatarId, 'processing-asset');
      // Leave the page first, then query on the spot: the status call runs in
      // the test's own zone, where the home loop's merges ahead of it in the
      // repository's write chain can always move; a Drift watch afterwards
      // needs a real event-loop turn, so it alone runs detached.
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      final ready = await fixture.app.hostedCharacters.refresh(row);
      expect(ready.assetStatus, AssetStatuses.success);
      expect(
        (await tester.runAsync(
          () => fixture.app.hostedCharacters.watch().first,
        ))!.where((c) => c.name == '云端处理的形象').single.ready,
        isTrue,
      );
    },
  );
}
