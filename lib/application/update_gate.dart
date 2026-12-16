import 'dart:async';

import 'package:xiaoyu/domain/hosted_ports.dart';
import 'package:xiaoyu/domain/models.dart';
import 'package:xiaoyu/domain/version_gate.dart';

/// What the pages show about the version, as the last check of the service's
/// config left it. The thresholds live in the config; this only carries the
/// verdict and what a page needs to present it.
class UpdateGateState {
  const UpdateGateState({
    this.verdict = UpdateVerdict.none,
    this.dismissed = false,
    this.currentVersion = '',
    this.threshold = '',
  });
  final UpdateVerdict verdict;

  /// A suggested update already closed during this run stays closed. A forced
  /// one cannot be closed at all.
  final bool dismissed;

  /// The version of the build in use, and the threshold the verdict came
  /// from, for a page to name them.
  final String currentVersion, threshold;

  /// The business entries stay blocked.
  bool get requiresUpgrade => verdict == UpdateVerdict.forced;

  /// The suggestion is up, as long as it has not been closed.
  bool get suggestsUpgrade => verdict == UpdateVerdict.suggested && !dismissed;

  UpdateGateState copyWith({bool? dismissed}) => UpdateGateState(
    verdict: verdict,
    dismissed: dismissed ?? this.dismissed,
    currentVersion: currentVersion,
    threshold: threshold,
  );

  @override
  bool operator ==(Object other) =>
      other is UpdateGateState &&
      other.verdict == verdict &&
      other.dismissed == dismissed &&
      other.currentVersion == currentVersion &&
      other.threshold == threshold;

  @override
  int get hashCode =>
      Object.hash(verdict, dismissed, currentVersion, threshold);

  @override
  String toString() =>
      'UpdateGateState($verdict of $currentVersion against $threshold,'
      ' dismissed: $dismissed)';
}

/// Judges this build against the version thresholds the service sends with its
/// config (PRD UPD-01), through the login that is already open. The pages ask
/// it what to show; nothing here decides when an update is due.
///
/// A config that cannot be fetched leaves the state as it was: with nothing
/// answered there is no threshold to stand on, and the pages stay usable
/// rather than blocked by a service that cannot be reached (PRD §21). A new
/// signed-in account is judged afresh; letting the login go clears whatever
/// the last account's config demanded, and takes the answer of any check
/// still under way for that login: an answer that lands after the login went
/// speaks for nobody, and is dropped rather than dressed on the cleared state
/// or on whoever signs in next.
class UpdateGate {
  // The names without the underscore are what callers write: `loadConfig:`,
  // `currentVersion:`.
  UpdateGate({required this._loadConfig, required this._currentVersion});

  final Future<AppConfig> Function() _loadConfig;
  final Future<String> Function() _currentVersion;
  final _changes = StreamController<UpdateGateState>.broadcast(sync: true);
  UpdateGateState _state = const UpdateGateState();

  /// The check under way, so that checks asked together wait for one config.
  Future<void>? _checking;

  /// How many logins the state has been cleared for. A check answers only for
  /// the login it was asked under; a reset while it is in flight takes its
  /// answer away, so a late response cannot outlive its login.
  int _logins = 0;

  UpdateGateState get state => _state;

  /// Emits the current state and every change after it.
  Stream<UpdateGateState> get changes => _changes.stream;

  /// Asks the service for its config and judges this build against it.
  /// Checks asked while one is under way share its answer.
  Future<void> refresh() {
    final underWay = _checking;
    if (underWay != null) return underWay;
    final login = _logins;
    // Declared before it is assigned: the completion below clears the turn
    // only while this very check still holds it.
    Future<void>? check;
    check = _refresh(login).whenComplete(() {
      // Only the check that holds the turn clears it: one left behind by a
      // reset must not take the turn of a check that started after it.
      if (identical(_checking, check)) _checking = null;
    });
    _checking = check;
    return check;
  }

  Future<void> _refresh(int login) async {
    final UpdateGateState next;
    try {
      final config = await _loadConfig();
      final version = await _currentVersion();
      final verdict = updateVerdict(
        current: version,
        minVersion: config.minVersion,
        forceUpdateVersion: config.forceUpdateVersion,
      );
      next = UpdateGateState(
        verdict: verdict,
        dismissed: _state.dismissed,
        currentVersion: version,
        threshold: switch (verdict) {
          UpdateVerdict.forced => config.forceUpdateVersion,
          UpdateVerdict.suggested => config.minVersion,
          UpdateVerdict.none => '',
        },
      );
    } on AppFailure {
      // Nothing answered: keep what the last answer said.
      return;
    }
    // The login this check was asked under has gone while the config was on
    // its way: the answer has nobody left to speak for.
    if (login != _logins) return;
    _set(next);
  }

  /// Closes the suggestion a page is showing. Forced verdicts are not closed.
  void dismiss() {
    if (_state.verdict == UpdateVerdict.suggested && !_state.dismissed) {
      _set(_state.copyWith(dismissed: true));
    }
  }

  /// Clears what the last login's config demanded, as when the login goes. A
  /// check still under way for that login loses its turn as well: whenever
  /// its answer lands, it is dropped, and the next check starts over.
  void reset() {
    _logins++;
    _checking = null;
    _set(const UpdateGateState());
  }

  void _set(UpdateGateState state) {
    _state = state;
    // A check can finish after the owner has disposed of the gate.
    if (!_changes.isClosed) _changes.add(state);
  }

  /// Stops notifying. The verdicts themselves stay with the runtime.
  void dispose() {
    _changes.close();
  }
}
