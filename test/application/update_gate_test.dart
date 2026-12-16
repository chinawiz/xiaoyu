import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:xiaoyu/application/update_gate.dart';
import 'package:xiaoyu/domain/hosted_ports.dart';
import 'package:xiaoyu/domain/models.dart';
import 'package:xiaoyu/domain/version_gate.dart';

/// The config the service sends, as a script the test can change between calls.
class ConfigScript {
  int calls = 0;
  Object? failure;
  AppConfig config = const AppConfig(
    minVersion: '0.0.0',
    forceUpdateVersion: '0.0.0',
    purchaseEnabled: false,
    textChat: true,
    voiceSwitchInCall: true,
    maxCallSeconds: 3600,
    minBalanceSeconds: 60,
    maxCharacters: 5,
  );

  /// While set, every call waits for it before answering.
  Completer<AppConfig>? gate;

  Future<AppConfig> call() async {
    calls++;
    final gate = this.gate;
    if (gate != null) return gate.future;
    if (failure case final failure?) throw failure;
    return config;
  }
}

UpdateGate gateOf(ConfigScript script, String version) =>
    UpdateGate(loadConfig: script.call, currentVersion: () async => version);

const noRestriction = UpdateGateState();

void main() {
  group('UpdateGate', () {
    test('starts with nothing demanded and nothing shown', () {
      final gate = gateOf(ConfigScript(), '0.1.0');
      expect(gate.state, noRestriction);
      expect(gate.state.requiresUpgrade, isFalse);
      expect(gate.state.suggestsUpgrade, isFalse);
      gate.dispose();
    });

    test('a build below the forced version is blocked, with both versions '
        'kept for the page to show', () async {
      final script = ConfigScript()
        ..config = const AppConfig(
          minVersion: '9.0.0',
          forceUpdateVersion: '10.0.0',
          purchaseEnabled: false,
          textChat: true,
          voiceSwitchInCall: true,
          maxCallSeconds: 3600,
          minBalanceSeconds: 60,
          maxCharacters: 5,
        );
      final gate = gateOf(script, '0.1.0');
      await gate.refresh();
      expect(gate.state.verdict, UpdateVerdict.forced);
      expect(gate.state.requiresUpgrade, isTrue);
      expect(gate.state.currentVersion, '0.1.0');
      expect(gate.state.threshold, '10.0.0');
      gate.dispose();
    });

    test('a build below only the minimum is a suggestion that can be '
        'closed', () async {
      final script = ConfigScript()
        ..config = const AppConfig(
          minVersion: '9.0.0',
          forceUpdateVersion: '0.0.0',
          purchaseEnabled: false,
          textChat: true,
          voiceSwitchInCall: true,
          maxCallSeconds: 3600,
          minBalanceSeconds: 60,
          maxCharacters: 5,
        );
      final gate = gateOf(script, '0.1.0');
      await gate.refresh();
      expect(gate.state.verdict, UpdateVerdict.suggested);
      expect(gate.state.suggestsUpgrade, isTrue);
      expect(gate.state.threshold, '9.0.0');

      gate.dismiss();
      expect(gate.state.verdict, UpdateVerdict.suggested);
      expect(gate.state.suggestsUpgrade, isFalse);
      gate.dispose();
    });

    test('an unrestricted config leaves the build alone', () async {
      final gate = gateOf(ConfigScript(), '0.1.0');
      await gate.refresh();
      expect(gate.state.verdict, UpdateVerdict.none);
      expect(gate.state.requiresUpgrade, isFalse);
      expect(gate.state.suggestsUpgrade, isFalse);
      gate.dispose();
    });

    test(
      'a config that cannot be fetched leaves the state as it was',
      () async {
        final script = ConfigScript()
          ..config = const AppConfig(
            minVersion: '9.0.0',
            forceUpdateVersion: '10.0.0',
            purchaseEnabled: false,
            textChat: true,
            voiceSwitchInCall: true,
            maxCallSeconds: 3600,
            minBalanceSeconds: 60,
            maxCharacters: 5,
          );
        final gate = gateOf(script, '0.1.0');
        await gate.refresh();
        final forced = gate.state;
        expect(forced.requiresUpgrade, isTrue);

        script.failure = const AppFailure('network');
        await gate.refresh();
        expect(gate.state, same(forced));
        gate.dispose();
      },
    );

    test('a version the device cannot report gates nobody', () async {
      final script = ConfigScript()
        ..config = const AppConfig(
          minVersion: '9.0.0',
          forceUpdateVersion: '10.0.0',
          purchaseEnabled: false,
          textChat: true,
          voiceSwitchInCall: true,
          maxCallSeconds: 3600,
          minBalanceSeconds: 60,
          maxCharacters: 5,
        );
      // The source a build uses answers with a version nobody can read rather
      // than throwing; this is what the gate then does with it.
      final gate = UpdateGate(
        loadConfig: script.call,
        currentVersion: () async => 'beta',
      );
      await gate.refresh();
      expect(gate.state.verdict, UpdateVerdict.none);
      expect(gate.state.requiresUpgrade, isFalse);
      expect(gate.state.currentVersion, 'beta');
      gate.dispose();
    });

    test('a suggestion already closed this run stays closed after another '
        'check', () async {
      final script = ConfigScript()
        ..config = const AppConfig(
          minVersion: '9.0.0',
          forceUpdateVersion: '0.0.0',
          purchaseEnabled: false,
          textChat: true,
          voiceSwitchInCall: true,
          maxCallSeconds: 3600,
          minBalanceSeconds: 60,
          maxCharacters: 5,
        );
      final gate = gateOf(script, '0.1.0');
      await gate.refresh();
      gate.dismiss();
      await gate.refresh();
      expect(gate.state.suggestsUpgrade, isFalse);
      gate.dispose();
    });

    test('a later forced verdict overrides a closed suggestion', () async {
      final script = ConfigScript()
        ..config = const AppConfig(
          minVersion: '9.0.0',
          forceUpdateVersion: '0.0.0',
          purchaseEnabled: false,
          textChat: true,
          voiceSwitchInCall: true,
          maxCallSeconds: 3600,
          minBalanceSeconds: 60,
          maxCharacters: 5,
        );
      final gate = gateOf(script, '0.1.0');
      await gate.refresh();
      gate.dismiss();
      script.config = const AppConfig(
        minVersion: '9.0.0',
        forceUpdateVersion: '9.5.0',
        purchaseEnabled: false,
        textChat: true,
        voiceSwitchInCall: true,
        maxCallSeconds: 3600,
        minBalanceSeconds: 60,
        maxCharacters: 5,
      );
      await gate.refresh();
      expect(gate.state.requiresUpgrade, isTrue);
      gate.dispose();
    });

    test('a check that lifts the restrictions unblocks the build', () async {
      final script = ConfigScript()
        ..config = const AppConfig(
          minVersion: '9.0.0',
          forceUpdateVersion: '10.0.0',
          purchaseEnabled: false,
          textChat: true,
          voiceSwitchInCall: true,
          maxCallSeconds: 3600,
          minBalanceSeconds: 60,
          maxCharacters: 5,
        );
      final gate = gateOf(script, '0.1.0');
      await gate.refresh();
      expect(gate.state.requiresUpgrade, isTrue);
      script.config = const AppConfig(
        minVersion: '0.0.0',
        forceUpdateVersion: '0.0.0',
        purchaseEnabled: false,
        textChat: true,
        voiceSwitchInCall: true,
        maxCallSeconds: 3600,
        minBalanceSeconds: 60,
        maxCharacters: 5,
      );
      await gate.refresh();
      expect(gate.state.requiresUpgrade, isFalse);
      gate.dispose();
    });

    test('checks asked together load the config once', () async {
      final script = ConfigScript()
        ..gate = Completer<AppConfig>()
        ..config = const AppConfig(
          minVersion: '9.0.0',
          forceUpdateVersion: '0.0.0',
          purchaseEnabled: false,
          textChat: true,
          voiceSwitchInCall: true,
          maxCallSeconds: 3600,
          minBalanceSeconds: 60,
          maxCharacters: 5,
        );
      final gate = gateOf(script, '0.1.0');
      final first = gate.refresh();
      final second = gate.refresh();
      script.gate!.complete(script.config);
      await Future.wait([first, second]);
      expect(script.calls, 1);
      expect(gate.state.verdict, UpdateVerdict.suggested);
      gate.dispose();
    });

    test(
      'every change reaches the stream, starting with the current state',
      () async {
        final script = ConfigScript()
          ..config = const AppConfig(
            minVersion: '9.0.0',
            forceUpdateVersion: '0.0.0',
            purchaseEnabled: false,
            textChat: true,
            voiceSwitchInCall: true,
            maxCallSeconds: 3600,
            minBalanceSeconds: 60,
            maxCharacters: 5,
          );
        final gate = gateOf(script, '0.1.0');
        final seen = <UpdateGateState>[];
        final listening = gate.changes.listen(seen.add);
        await gate.refresh();
        gate.dismiss();
        await Future<void>.delayed(Duration.zero);
        await listening.cancel();
        expect(seen, hasLength(2));
        expect(seen[0].suggestsUpgrade, isTrue);
        expect(seen[1].suggestsUpgrade, isFalse);
        gate.dispose();
      },
    );

    test('letting the login go clears whatever was demanded, and a later '
        'check starts over', () async {
      final script = ConfigScript()
        ..config = const AppConfig(
          minVersion: '9.0.0',
          forceUpdateVersion: '10.0.0',
          purchaseEnabled: false,
          textChat: true,
          voiceSwitchInCall: true,
          maxCallSeconds: 3600,
          minBalanceSeconds: 60,
          maxCharacters: 5,
        );
      final gate = gateOf(script, '0.1.0');
      await gate.refresh();
      expect(gate.state.requiresUpgrade, isTrue);

      gate.reset();
      expect(gate.state.verdict, UpdateVerdict.none);
      expect(gate.state.requiresUpgrade, isFalse);
      expect(script.calls, 1);

      await gate.refresh();
      expect(gate.state.requiresUpgrade, isTrue);
      expect(script.calls, 2);
      gate.dispose();
    });

    test(
      'a config that answers after the login went speaks for nobody',
      () async {
        const oldDemand = AppConfig(
          minVersion: '9.0.0',
          forceUpdateVersion: '10.0.0',
          purchaseEnabled: false,
          textChat: true,
          voiceSwitchInCall: true,
          maxCallSeconds: 3600,
          minBalanceSeconds: 60,
          maxCharacters: 5,
        );
        final script = ConfigScript()..config = oldDemand;
        final gate = gateOf(script, '0.1.0');
        final seen = <UpdateGateState>[];
        final listening = gate.changes.listen(seen.add);

        script.gate = Completer<AppConfig>();
        final stale = gate.refresh();
        gate.reset();
        expect(gate.state, noRestriction);

        // The answer for the login that has gone arrives late.
        script.gate!.complete(oldDemand);
        await stale;

        expect(gate.state, noRestriction);
        expect(seen, hasLength(1));
        expect(seen.single, noRestriction);
        await listening.cancel();
        gate.dispose();
      },
    );

    test('a check left behind by a reset does not take the next check\'s '
        'turn, and the next login\'s own answer wins', () async {
      const oldDemand = AppConfig(
        minVersion: '9.0.0',
        forceUpdateVersion: '10.0.0',
        purchaseEnabled: false,
        textChat: true,
        voiceSwitchInCall: true,
        maxCallSeconds: 3600,
        minBalanceSeconds: 60,
        maxCharacters: 5,
      );
      const newDemand = AppConfig(
        minVersion: '9.0.0',
        forceUpdateVersion: '0.0.0',
        purchaseEnabled: false,
        textChat: true,
        voiceSwitchInCall: true,
        maxCallSeconds: 3600,
        minBalanceSeconds: 60,
        maxCharacters: 5,
      );
      final script = ConfigScript()..config = oldDemand;
      final gate = gateOf(script, '0.1.0');

      final oldLogin = Completer<AppConfig>();
      script.gate = oldLogin;
      final stale = gate.refresh();
      gate.reset();
      final newLogin = Completer<AppConfig>();
      script.gate = newLogin;
      final fresh = gate.refresh();
      expect(script.calls, 2);

      // The gone login's answer lands while the new check is still under
      // way: it must neither apply nor take the new check's turn away.
      oldLogin.complete(oldDemand);
      await stale;
      expect(gate.state, noRestriction);

      // A check asked now shares the one under way instead of fetching again.
      final shared = gate.refresh();
      expect(identical(shared, fresh), isTrue);
      expect(script.calls, 2);

      newLogin.complete(newDemand);
      await fresh;
      expect(gate.state.verdict, UpdateVerdict.suggested);
      expect(gate.state.threshold, '9.0.0');
      expect(script.calls, 2);
      gate.dispose();
    });
  });
}
