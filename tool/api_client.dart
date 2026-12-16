import 'dart:io';

import 'api_client/generate.dart';

/// Generates the hosted service's client from its contract. See `generate.dart`.
Future<void> main(List<String> arguments) async {
  exitCode = await runCli(
    arguments,
    root: Directory.current,
    out: stdout,
    err: stderr,
  );
}
