import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../../tool/api_client/generate.dart';

const header = '// Generated code - do not modify by hand\n';
const fresh = {
  'pubspec.yaml': 'name: wenyan_api\n',
  'lib/wenyan_api.dart': '$header\nexport;\n',
};

/// The files the generator produced, as [generate] hands them back.
Map<String, Uint8List> generated(Map<String, String> files) => {
  for (final entry in files.entries)
    entry.key: Uint8List.fromList(entry.value.codeUnits),
};

/// Writes [files] under [root].
void put(Directory root, Map<String, String> files) {
  for (final entry in files.entries) {
    File(p.join(root.path, entry.key))
      ..createSync(recursive: true)
      ..writeAsStringSync(entry.value);
  }
}

/// A folder holding [files], removed when the test ends.
Directory folder(Map<String, String> files) {
  final root = Directory.systemTemp.createTempSync('api-client-test-');
  addTearDown(() => root.deleteSync(recursive: true));
  put(root, files);
  return root;
}

/// A repository root whose committed package holds [committed].
Directory repository(Map<String, String> committed) {
  final root = Directory.systemTemp.createTempSync('api-client-repository-');
  addTearDown(() => root.deleteSync(recursive: true));
  put(Directory(p.join(root.path, packageFolder)), committed);
  return root;
}

Map<String, String> contents(Directory root) => {
  for (final file in root.listSync(recursive: true).whereType<File>())
    p.relative(file.path, from: root.path).replaceAll('\\', '/'): file
        .readAsStringSync(),
};

void main() {
  group('the committed package against what the contract generates', () {
    test('has nothing to report while the two are the same', () {
      final committed = folder(fresh);

      expect(differences(generated(fresh), committed), isEmpty);
    });

    test('names a missing file, one changed by hand, and one extra', () {
      final committed = folder(
        {
          ...fresh,
          'lib/wenyan_api.dart': '$header\nexport;\n// edited\n',
          'lib/src/stale.dart': '$header\n// from an older contract\n',
        }..remove('pubspec.yaml'),
      );

      final found = differences(
        generated({...fresh, 'lib/src/new.dart': '$header\n'}),
        committed,
      );

      expect(found, [
        'lib/src/new.dart is missing',
        'lib/src/stale.dart is not produced by the contract',
        'lib/wenyan_api.dart differs from what the contract generates',
        'pubspec.yaml is missing',
      ]);
    });

    test("leaves the package's own build files out of it", () {
      final committed = folder({
        ...fresh,
        'pubspec.lock': '# written by pub get inside the package\n',
        '.dart_tool/package_config.json': '{}\n',
      });

      expect(differences(generated(fresh), committed), isEmpty);
    });

    test('reports every file as missing when there is no package', () {
      final absent = folder({});

      expect(differences(generated(fresh), absent), [
        'lib/wenyan_api.dart is missing',
        'pubspec.yaml is missing',
      ]);
    });
  });

  test(
    'regenerating removes stale files of the generator and nothing else',
    () async {
      final handWritten = "// written by hand, without the generator's line\n";
      final committed = folder({
        ...fresh,
        'analysis_options.yaml': 'include: package:lints/recommended.yaml\n',
        'lib/src/stale.dart': '$header\n',
        'lib/src/mine.dart': handWritten,
        'lib/notes.txt': 'kept: not something the generator made\n',
        'pubspec.lock': "# the package's own\n",
      });

      final changed = await replace(generated(fresh), committed);

      expect(changed, [
        'analysis_options.yaml removed',
        'lib/src/stale.dart removed',
      ]);
      expect(contents(committed), {
        ...fresh,
        'lib/src/mine.dart': handWritten,
        'lib/notes.txt': 'kept: not something the generator made\n',
        'pubspec.lock': "# the package's own\n",
      });
    },
  );

  group('the command', () {
    late StringBuffer out, err;

    setUp(() {
      out = StringBuffer();
      err = StringBuffer();
    });

    test('--help explains the command and exits well', () async {
      final code = await runCli(
        ['--help'],
        root: folder({}),
        out: out,
        err: err,
      );

      expect(code, 0);
      expect(out.toString(), contains('--check'));
      expect(err.toString(), isEmpty);
    });

    test('an option it does not know is a usage error', () async {
      final code = await runCli(
        ['--regenerate'],
        root: folder({}),
        out: out,
        err: err,
      );

      expect(code, 64);
      expect(err.toString(), contains('--regenerate'));
      expect(out.toString(), isEmpty);
    });

    test('a word it does not expect is a usage error too', () async {
      final code = await runCli(['now'], root: folder({}), out: out, err: err);

      expect(code, 64);
      expect(err.toString(), contains('now'));
    });

    test(
      '--check passes and writes nothing while the package is as generated',
      () async {
        final root = repository(fresh);

        final code = await runCli(
          ['--check'],
          root: root,
          out: out,
          err: err,
          generate: (_) async => generated(fresh),
        );

        expect(code, 0);
        expect(out.toString(), contains(packageFolder));
        expect(err.toString(), isEmpty);
      },
    );

    test('--check fails and names a file that was changed by hand', () async {
      final root = repository({
        ...fresh,
        'lib/wenyan_api.dart': '$header\n// a fix someone typed\n',
      });

      final code = await runCli(
        ['--check'],
        root: root,
        out: out,
        err: err,
        generate: (_) async => generated(fresh),
      );

      expect(code, 65);
      expect(err.toString(), contains('lib/wenyan_api.dart'));
      expect(
        File(p.join(root.path, packageFolder, 'lib/wenyan_api.dart'))
            .readAsStringSync(),
        '$header\n// a fix someone typed\n',
        reason: 'checking must leave alone what it reports',
      );
    });

    test(
      'without --check it brings the package up to date and says what changed',
      () async {
        final root = repository({...fresh, 'lib/src/stale.dart': '$header\n'});

        final code = await runCli(
          [],
          root: root,
          out: out,
          err: err,
          generate: (_) async =>
              generated({...fresh, 'lib/src/new.dart': '$header\n'}),
        );

        expect(code, 0);
        expect(out.toString(), contains('lib/src/new.dart added'));
        expect(out.toString(), contains('lib/src/stale.dart removed'));
        expect(contents(Directory(p.join(root.path, packageFolder))), {
          ...fresh,
          'lib/src/new.dart': '$header\n',
        });
      },
    );

    test(
      "without --check it leaves a file that is not the generator's in place",
      () async {
        final kept = 'kept: not something the generator made\n';
        final root = repository({...fresh, 'lib/notes.txt': kept});

        final code = await runCli(
          [],
          root: root,
          out: out,
          err: err,
          generate: (_) async => generated(fresh),
        );

        expect(code, 65);
        expect(err.toString(), contains('lib/notes.txt'));
        expect(
          File(p.join(root.path, packageFolder, 'lib/notes.txt'))
              .readAsStringSync(),
          kept,
        );
      },
    );

    test('a contract the generator refuses leaves the package alone', () async {
      final root = repository(fresh);

      final code = await runCli(
        [],
        root: root,
        out: out,
        err: err,
        generate: (_) async => throw GenerationFailed('spec is not valid', 128),
      );

      expect(code, 128);
      expect(err.toString(), contains('spec is not valid'));
      expect(contents(Directory(p.join(root.path, packageFolder))), fresh);
    });
  });

  test(
    'the package in this repository is what its contract generates',
    () async {
      final run = await Process.run('dart', [
        // Started the plain way: `dart run` would first build the native assets of
        // every package in the app's dependency graph.
        'tool/api_client.dart',
        '--check',
      ]);

      expect(run.exitCode, 0, reason: '${run.stdout}\n${run.stderr}');
      expect('${run.stderr}', isEmpty);
    },
    // A cold VM start for the command and another for the generator behind it.
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
