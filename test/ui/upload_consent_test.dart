import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:xiaoyu/app/app.dart';
import 'package:xiaoyu/app/runtime.dart';
import 'package:xiaoyu/data/local/hosted_character_cache.dart';
import 'package:xiaoyu/domain/hosted_character.dart';
import 'package:xiaoyu/presentation/controllers.dart';
import 'package:xiaoyu/presentation/adult_gate.dart';
import 'package:xiaoyu/presentation/upload_consent.dart';

import '../support/fixture.dart';
import '../support/fake_hosted_api.dart';

class _PreparationSpy extends ScreenController {
  _PreparationSpy(super.runtime, Future<XFile?> Function() pickPhoto)
    : super(pickPhoto: pickPhoto);
  final images = <HostedCharacter>[];
  @override
  Stream<HostedCharacter> preparePhoto(
    HostedCharacter image,
    bool Function() isActive, {
    String? editId,
  }) {
    images.add(image);
    return const Stream<HostedCharacter>.empty();
  }
}

Future<void> flush(WidgetTester tester) async {
  for (var i = 0; i < 15; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 2)),
    );
    await tester.pump(const Duration(milliseconds: 20));
  }
  await tester.pumpAndSettle();
}

/// Opens the confirmation with plain pumps: while the sheet is open, its busy
/// spinner keeps every frame scheduled, so no settle exists to wait for until
/// the command is over.
Future<void> openDialog(WidgetTester tester, Finder tap) async {
  await tester.tap(tap);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 300));
}

/// How many photos the picker hands out before it stops.
Future<(Fixture, FakeHostedApi, ProviderContainer)> open(
  WidgetTester tester, {
  int picks = 0,
  ScreenController? controller,
}) async {
  final fixture = Fixture();
  await fixture.open();
  addTearDown(fixture.close);
  final fake = fixture.app.hosted as FakeHostedApi;
  // A draft that owns a photo but no asset yet: saving or re-creating its
  // avatar is what could send the photo to the service. The service lists the
  // same draft, so the start-up pull keeps it in the cache.
  final draft = hostedCompanion.copyWith(
    avatarId: '',
    assetStatus: AssetStatuses.draft,
  );
  fake.charactersById[draft.id] = draft;
  await HostedCharacterCache(fixture.db).save(signedInAccount.id, draft);
  final source = '${fixture.dir.path}/companion.png';
  final effective =
      controller ??
      _PreparationSpy(fixture.app, () async {
        if (picks == 0) return null;
        picks--;
        return XFile(source);
      });
  final container = ProviderContainer(
    overrides: [
      runtimeProvider.overrideWithValue(fixture.app),
      // This suite runs on a device that confirmed long ago; the gate has its
      // own suite.
      storedAdultConfirmationProvider.overrideWithValue(true),
      screenAwakeProvider.overrideWithValue((_) async {}),
      controllerProvider.overrideWithValue(effective),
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
    UncontrolledProviderScope(container: container, child: const XiaoyuApp()),
  );
  await tester.pumpAndSettle();
  unawaited(container.read(routerProvider).push('/edit/fixture-character'));
  await flush(tester);
  return (fixture, fake, container);
}

void main() {
  testWidgets(
    'canceling the upload authorization imports nothing and sends nothing, '
    'and the next photo is asked about again',
    (tester) async {
      final (fixture, fake, container) = await open(tester, picks: 2);
      final spy = container.read(controllerProvider) as _PreparationSpy;
      await tester.tap(find.byKey(const Key('upload-photo')));
      await tester.pumpAndSettle();
      // The confirmation names the permission before anything happens.
      expect(find.byKey(const Key('confirmation')), findsOneWidget);
      expect(find.text('上传照片前确认授权'), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirm-cancel')));
      await tester.pumpAndSettle();
      // Nothing left the device, and nothing was even imported.
      expect(fake.imageUploads, isEmpty);
      expect(spy.images, isEmpty);
      expect(find.byKey(const Key('photo-preparation-status')), findsNothing);
      expect(find.byKey(const Key('confirmation')), findsNothing);
      // The refusal is not remembered as a consent: choosing again asks again.
      await tester.tap(find.byKey(const Key('upload-photo')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('confirmation')), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirm-cancel')));
      await tester.pumpAndSettle();
      expect(fake.imageUploads, isEmpty);
      expect(spy.images, isEmpty);
    },
  );

  testWidgets(
    'confirming the authorization lets the preparation chain start, and a '
    'newly picked photo is a new photo to clear',
    (tester) async {
      final (fixture, fake, container) = await open(tester, picks: 2);
      final spy = container.read(controllerProvider) as _PreparationSpy;
      await tester.tap(find.byKey(const Key('upload-photo')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-accept')));
      await flush(tester);
      // The chain that carries the upload runs; the consent covered this
      // photo's own device copy.
      expect(spy.images, hasLength(1));
      expect(
        container.read(uploadConsentProvider),
        contains(spy.images.single.imagePath),
      );
      expect(find.byKey(const Key('confirmation')), findsNothing);
      // A second pick is a different device copy: asked anew, and canceling
      // that one leaves the first photo's consent untouched.
      await tester.tap(find.byKey(const Key('upload-photo')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('confirmation')), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirm-cancel')));
      await tester.pumpAndSettle();
      expect(spy.images, hasLength(1));
      expect(fake.imageUploads, isEmpty);
    },
  );

  testWidgets(
    're-creating the avatar from the advanced sheet asks first and sends the '
    'photo only after the confirmation',
    (tester) async {
      final (fixture, fake, container) = await open(tester);
      final advanced = find.byKey(const Key('advanced-settings'));
      await tester.scrollUntilVisible(
        advanced,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(advanced);
      await tester.pumpAndSettle();
      await openDialog(tester, find.byKey(const Key('upload-avatar')));
      expect(find.byKey(const Key('confirmation')), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirm-cancel')));
      await tester.pumpAndSettle();
      expect(fake.imageUploads, isEmpty);
      // The same save, confirmed: now the photo goes out, exactly once.
      await openDialog(tester, find.byKey(const Key('upload-avatar')));
      await tester.tap(find.byKey(const Key('confirm-accept')));
      await flush(tester);
      expect(fake.imageUploads, hasLength(1));
      expect(fake.avatarCreations, hasLength(1));
      expect(find.byKey(const Key('confirmation')), findsNothing);
    },
  );

  testWidgets(
    'submitting a photo draft asks first; a refusal sends nothing and the '
    'confirmed save uploads exactly once; the next save of the same photo is '
    'not asked again',
    (tester) async {
      final (fixture, fake, container) = await open(tester);
      final submit = find.byKey(const Key('editor-save'));
      Future<void> reachSubmit() async {
        await tester.scrollUntilVisible(
          submit,
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
      }

      await reachSubmit();
      await openDialog(tester, submit);
      expect(find.byKey(const Key('confirmation')), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirm-cancel')));
      await tester.pumpAndSettle();
      expect(fake.imageUploads, isEmpty);
      expect(find.text('云端形象正在处理中，资料已保存。状态会自动更新，可返回首页查看。'), findsNothing);

      await reachSubmit();
      await openDialog(tester, submit);
      await tester.tap(find.byKey(const Key('confirm-accept')));
      await flush(tester);
      expect(fake.imageUploads, hasLength(1));
      expect(fake.avatarCreations, hasLength(1));
      // The asset is still preparing, so the save says so and stays.
      expect(find.text('云端形象正在处理中，资料已保存。状态会自动更新，可返回首页查看。'), findsOneWidget);

      // The photo is cleared for this run: the next save asks nothing and
      // sends no second upload; it only follows the asset's progress.
      await reachSubmit();
      await tester.tap(submit);
      await flush(tester);
      expect(find.byKey(const Key('confirmation')), findsNothing);
      expect(fake.imageUploads, hasLength(1));
      expect(find.text('云端形象正在处理中，资料已保存。状态会自动更新，可返回首页查看。'), findsOneWidget);
    },
  );
}
