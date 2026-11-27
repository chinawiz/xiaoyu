/// Vidu runs separate China and global environments. A key, its characters and
/// the realtime voice catalog belong to exactly one of them.
enum ViduPlatform {
  cn('api.vidu.cn', 'service.vidu.cn', doubaoTextChat: false),
  intl('api.vidu.com', 'service.vidu.com', doubaoTextChat: true);

  const ViduPlatform(
    this.apiHost,
    this.catalogHost, {
    required this.doubaoTextChat,
  });
  final String apiHost, catalogHost;

  /// Official capability table: Doubao text dialogue is unsupported in China
  /// and supported in the global environment.
  final bool doubaoTextChat;

  static ViduPlatform named(String name) => switch (name) {
    'cn' => cn,
    'intl' => intl,
    _ => throw ArgumentError.value(name, 'name', 'Unknown Vidu platform'),
  };
}

/// Chosen per build with `--dart-define=VIDU_PLATFORM=intl`; China by default.
/// Unknown values fail at startup instead of silently using the other host.
final ViduPlatform buildPlatform = ViduPlatform.named(
  const String.fromEnvironment('VIDU_PLATFORM', defaultValue: 'cn'),
);
