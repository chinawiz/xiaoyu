import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:args/args.dart';
import 'package:path/path.dart' as p;

/// Where the contract, the generator's settings and the generated package live, each
/// relative to the repository root.
const contract = 'contracts/openapi.yaml';
const settings = 'tool/api_client/tonik.yaml';
const packageFolder = 'packages/wenyan_api';

/// The name the generator gives the package it writes.
const packageName = 'wenyan_api';

/// The first line of every Dart file the generator writes.
const generatedMark = '// Generated code - do not modify by hand';

/// What the generator writes beside its code, without that line.
const _supportingFiles = {'analysis_options.yaml', 'pubspec.yaml'};

// Exit codes as in sysexits.h.
const _success = 0, _usage = 64, _wrongData = 65, _crashed = 70;

/// What the generator said when it would not produce a package.
class GenerationFailed implements Exception {
  const GenerationFailed(this.output, this.exitCode);

  /// The generator's own output, shown to whoever ran the command.
  final String output;
  final int exitCode;

  @override
  String toString() => output;
}

/// Runs the generator on the contract in [root] and hands back what it wrote, by path
/// relative to the package folder. Nothing in the repository is touched.
Future<Map<String, Uint8List>> generatePackage(Directory root) async {
  final scratch = await Directory.systemTemp.createTemp('wenyan-api-');
  try {
    // The generator only writes into an empty folder, so it writes into this one.
    final run = await Process.run('dart', [
      'run',
      'tonik',
      '--config',
      settings,
      '--spec',
      contract,
      '--output-dir',
      scratch.path,
      '--package-name',
      packageName,
      '--log-level',
      'warn',
    ], workingDirectory: root.path);
    if (run.exitCode != 0) {
      throw GenerationFailed('${run.stdout}${run.stderr}', run.exitCode);
    }
    return filesIn(Directory(p.join(scratch.path, packageName)));
  } finally {
    await scratch.delete(recursive: true);
  }
}

/// Every file below [folder], by path relative to it. A folder that isn't there holds
/// nothing.
Map<String, Uint8List> filesIn(Directory folder) {
  if (!folder.existsSync()) return const {};
  return {
    for (final file in folder.listSync(recursive: true).whereType<File>())
      p.relative(file.path, from: folder.path).replaceAll('\\', '/'): file
          .readAsBytesSync(),
  };
}

/// Files that come from working inside the package rather than from the contract, so
/// this command neither reports nor removes them.
bool _isBuildFile(String path) =>
    path == 'pubspec.lock' || path.startsWith('.dart_tool/');

/// Whether a file of the committed package is the generator's to replace or remove:
/// the contract produces it, it carries the generator's line, or the generator writes
/// it beside its code. Anything else in the package was put there by a person, and is
/// left alone.
bool _isGenerators(String path, Uint8List? content) =>
    _supportingFiles.contains(path) ||
    (content != null &&
        latin1.decode(
              content.take(generatedMark.length).toList(),
              allowInvalid: true,
            ) ==
            generatedMark);

bool _sameBytes(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// How the package in [committed] differs from [fresh], the package as the contract
/// generates it: one line per file, in path order. Anything in the package that the
/// contract does not produce counts as a difference, whoever put it there.
List<String> differences(Map<String, Uint8List> fresh, Directory committed) {
  final found = <(String, String)>[];
  for (final entry in fresh.entries) {
    final file = File(p.join(committed.path, entry.key));
    if (!file.existsSync()) {
      found.add((entry.key, 'is missing'));
    } else if (!_sameBytes(file.readAsBytesSync(), entry.value)) {
      found.add((entry.key, 'differs from what the contract generates'));
    }
  }
  for (final path in filesIn(committed).keys) {
    if (!fresh.containsKey(path) && !_isBuildFile(path)) {
      found.add((path, 'is not produced by the contract'));
    }
  }
  found.sort(
    (a, b) => a.$1 == b.$1 ? a.$2.compareTo(b.$2) : a.$1.compareTo(b.$1),
  );
  return [for (final (path, wrong) in found) '$path $wrong'];
}

/// Writes [fresh] over [committed] and removes generated files the contract no longer
/// produces. A file that is neither is left where it is: see [_isGenerators]. Returns
/// what it did, one line per file.
Future<List<String>> replace(
  Map<String, Uint8List> fresh,
  Directory committed,
) async {
  final changes = <String>[];
  for (final entry in fresh.entries) {
    final file = File(p.join(committed.path, entry.key));
    final existed = file.existsSync();
    if (existed && _sameBytes(file.readAsBytesSync(), entry.value)) continue;
    await file.create(recursive: true);
    await file.writeAsBytes(entry.value);
    changes.add('${entry.key} ${existed ? 'changed' : 'added'}');
  }
  for (final entry in filesIn(committed).entries) {
    if (fresh.containsKey(entry.key) ||
        _isBuildFile(entry.key) ||
        !_isGenerators(entry.key, entry.value)) {
      continue;
    }
    await File(p.join(committed.path, entry.key)).delete();
    changes.add('${entry.key} removed');
  }
  return changes..sort();
}

String _help(ArgParser parser) =>
    'Generates $packageFolder from $contract, and checks that nobody edited the\n'
    'package by hand.\n'
    '\n'
    'dart tool/api_client.dart          bring the package up to date with the contract\n'
    'dart tool/api_client.dart --check  report differences; write nothing\n'
    '\n'
    '${parser.usage}';

/// Runs the command for [arguments] inside [root] and returns its exit code. [generate]
/// stands in for the generator; [out] and [err] receive what it has to say.
Future<int> runCli(
  List<String> arguments, {
  required Directory root,
  Future<Map<String, Uint8List>> Function(Directory root)? generate,
  StringSink? out,
  StringSink? err,
}) async {
  final parser = ArgParser()
    ..addFlag(
      'check',
      negatable: false,
      help: 'Only compare the committed package with what the contract generates.',
    )
    ..addFlag('help', abbr: 'h', negatable: false, help: 'Show this message.');
  final ArgResults options;
  try {
    options = parser.parse(arguments);
    if (options.rest.isNotEmpty) {
      throw ArgParserException('Unexpected "${options.rest.first}".', []);
    }
  } on ArgParserException catch (e) {
    err
      ?..writeln(e.message)
      ..writeln(_help(parser));
    return _usage;
  }
  if (options.flag('help')) {
    out?.writeln(_help(parser));
    return _success;
  }

  final Map<String, Uint8List> fresh;
  try {
    fresh = await (generate ?? generatePackage)(root);
  } on GenerationFailed catch (e) {
    err?.write(e.output);
    return e.exitCode == _success ? _crashed : e.exitCode;
  }

  final committed = Directory(p.join(root.path, packageFolder));
  if (options.flag('check')) {
    final different = differences(fresh, committed);
    if (different.isEmpty) {
      out?.writeln('$packageFolder is what $contract generates.');
      return _success;
    }
    err
      ?..writeln('$packageFolder is not what $contract generates:')
      ..writeln(
        different.map((line) => '  $line').join(Platform.lineTerminator),
      );
    return _wrongData;
  }

  final changed = await replace(fresh, committed);
  if (changed.isEmpty) {
    out?.writeln('$packageFolder was already up to date with $contract.');
  } else {
    out
      ?..writeln('Updated $packageFolder from $contract:')
      ..writeln(changed.map((line) => '  $line').join(Platform.lineTerminator));
  }
  // Files that are neither the contract's nor the generator's were kept, so the package
  // may still not be what the contract generates.
  final left = differences(fresh, committed);
  if (left.isEmpty) return _success;
  err
    ?..writeln('$packageFolder still is not what $contract generates:')
    ..writeln(left.map((line) => '  $line').join(Platform.lineTerminator));
  return _wrongData;
}
