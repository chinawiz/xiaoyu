import '../domain/hosted_ports.dart';
import '../domain/models.dart';
import '../domain/voice_catalog.dart';

/// Keeps the voice catalog the pages see up to date. The service's delivery
/// replaces the bundled fallback while it holds (VOICE-01); a failed or absent
/// delivery leaves the bundled catalog in place (PLAN.md 第 231 行: 目录走独立
/// 接口并带版本号，试听素材仍随 App 打包).
class VoiceCatalogService {
  VoiceCatalogService({required this._api, required this._session});

  final HostedApi _api;
  final HostedSession _session;

  /// Fetches the service's catalog and installs it. Answers what is now
  /// installed, or `null` when the service did not answer — then whatever was
  /// installed before (or the bundled catalog) keeps serving the pages. An
  /// empty delivery counts as absent: it installs nothing, so a service with
  /// no words yet cannot blank the picker.
  Future<VoiceCatalogSnapshot?> refresh() async {
    try {
      final snapshot = await _session.authorized((token) => _api.voices(token));
      if (snapshot.voices.isNotEmpty) ActiveVoiceCatalog.install(snapshot);
      return snapshot;
    } on AppFailure {
      return ActiveVoiceCatalog.installed;
    }
  }

  /// Forgets the delivery, e.g. when the login ends: the pages fall back to
  /// the bundled catalog.
  void reset() => ActiveVoiceCatalog.reset();
}
