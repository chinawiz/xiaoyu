/// The platform runs separate China and global environments. The hosted
/// service talks to the platform on the app's behalf, so no host is named
/// here; what remains is the one distinction the client still owns — which
/// realtime voice catalogs are valid where.
enum ViduPlatform {
  cn(doubaoTextChat: false),
  intl(doubaoTextChat: true);

  const ViduPlatform({required this.doubaoTextChat});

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
/// Unknown values fail at startup instead of silently using the other catalog.
final ViduPlatform buildPlatform = ViduPlatform.named(
  const String.fromEnvironment('VIDU_PLATFORM', defaultValue: 'cn'),
);
