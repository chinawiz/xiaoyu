import 'dart:io';
import 'dart:convert';

import 'package:yaml/yaml.dart';

import '../../tool/harness/policy.dart';
import '../../tool/harness/policy_check.dart';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/harness.dart' as harness;

/// A temporary project holding the files inspectProject and policyCheck read.
Directory policyFixture() {
  final dir = Directory.systemTemp.createTempSync('harness-policy-');
  addTearDown(() => dir.deleteSync(recursive: true));
  for (final name in [
    'harness.yaml',
    'analysis_options.yaml',
    'pubspec.yaml',
    'lib/l10n/app_en.arb',
    'lib/l10n/app_zh.arb',
    'ios/Runner/Info.plist',
    'ios/Runner/en.lproj/InfoPlist.strings',
    'ios/Runner/zh-Hans.lproj/InfoPlist.strings',
    'android/app/src/main/AndroidManifest.xml',
  ]) {
    final target = File('${dir.path}/$name');
    target.parent.createSync(recursive: true);
    File(name).copySync(target.path);
  }
  return dir;
}

void main() {
  for (final directive in [
    "import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';",
    "import 'package:liquid_glass_easy/src/widgets/liquid_glass_style.dart';",
    "export 'package:liquid_glass_easy/src/widgets/liquid_glass_style.dart';",
  ]) {
    test('rejects obsolete or private glass API $directive', () {
      expect(inspectDart('lib/ui/example.dart', directive), isNotEmpty);
    });
  }
  for (final expression in [
    'BackdropFilter(filter: filter, child: child)',
    'ImageFiltered(imageFilter: filter, child: child)',
  ]) {
    test('rejects custom glass renderer $expression', () {
      expect(
        inspectDart('lib/ui/example.dart', 'Widget build() => $expression;'),
        isNotEmpty,
      );
    });
  }
  test('permits Flutter controls with public easy components', () {
    expect(
      inspectDart(
        'lib/ui/example.dart',
        "import 'package:liquid_glass_easy/liquid_glass_easy.dart'; Widget build() => Scaffold(body: Column(children: [TextField(), Card(child: ListTile(title: Text('x'))), LiquidGlassButton(label: 'ok', onPressed: action)]));",
      ),
      isEmpty,
    );
  });
  test(
    'new incomplete run blocks older results before platform steps exist',
    () {
      final base = <String, dynamic>{
        'sourceHash': 'current',
        'command': 'build',
        'platform': 'both',
        'unchanged': true,
        'steps': <Object?>[],
      };
      final records = [
        {...base, 'status': 'passed', 'finishedAt': '2026-01-01'},
        {...base, 'status': 'running', 'finishedAt': '2026-01-02'},
      ];
      expect(
        harness.latestReportState(records, 'current', 'build', 'build-ios'),
        'unverified',
      );
      records.last['status'] = 'blocked';
      expect(
        harness.latestReportState(records, 'current', 'build', 'build-ios'),
        'blocked',
      );
      records.last['status'] = 'failed';
      expect(
        harness.latestReportState(records, 'current', 'build', 'build-ios'),
        'failed',
      );
      expect(
        harness.latestReportState(records, 'different', 'build', 'build-ios'),
        'unverified',
      );
    },
  );
  for (final entry in <String, String>{
    'lib/domain/native.dart': "import 'dart:ui';",
    'lib/data/presentation.dart': "import '../presentation/controllers.dart';",
    'lib/domain/illegal.dart': "import 'package:dio/dio.dart';",
    'lib/application/illegal.dart':
        "import '../data/services/hosted_api.dart';",
    'lib/data/illegal.dart': "import '../ui/screens.dart';",
    'lib/ui/illegal.dart': "import '../data/local/database.dart'; void action(dynamic db) {db.select(1);}",
    'test/illegal_test.dart':
        "void main() {test('skipped', () {}, skip: true);}",
  }.entries) {
    test('rejects ${entry.key}', () {
      expect(inspectDart(entry.key, entry.value), isNotEmpty);
    });
  }
  test('permits domain interfaces and presentation controller imports', () {
    expect(
      inspectDart(
        'lib/domain/ports.dart',
        "import 'models.dart'; abstract interface class Port {}",
      ),
      isEmpty,
    );
    expect(
      inspectDart(
        'lib/ui/page.dart',
        "import '../presentation/controllers.dart';",
      ),
      isEmpty,
    );
  });
  test(
    'stale reports, missing artifacts and changed artifact content never pass',
    () {
      expect(
        harness.verifiedReport({
          'sourceHash': 'old',
          'status': 'passed',
          'unchanged': true,
        }, 'new'),
        isFalse,
      );
      expect(
        harness.verifiedReport({
          'sourceHash': 'new',
          'status': 'passed',
          'unchanged': false,
        }, 'new'),
        isFalse,
      );
      final dir = Directory.systemTemp.createTempSync('harness-evidence-');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/result.log')..writeAsStringSync('passed');
      final report = <String, dynamic>{
        'sourceHash': 'new',
        'status': 'passed',
        'unchanged': true,
        'command': 'self-test',
        'steps': [
          {
            'name': 'self-test',
            'status': 'passed',
            'log': file.path,
            'sha256': harness.digest(file.readAsBytesSync()),
          },
        ],
      };
      expect(harness.verifiedReport(report, 'new'), isTrue);
      file.writeAsStringSync('tampered');
      expect(harness.verifiedReport(report, 'new'), isFalse);
      file.deleteSync();
      expect(harness.verifiedReport(report, 'new'), isFalse);
    },
  );
  test('empty, incomplete and failed steps cannot forge success', () {
    final base = <String, dynamic>{
      'sourceHash': 'new',
      'status': 'passed',
      'unchanged': true,
      'command': 'check',
    };
    expect(
      harness.verifiedReport({...base, 'steps': <Object?>[]}, 'new'),
      isFalse,
    );
    expect(
      harness.verifiedReport({
        ...base,
        'steps': [
          {'name': 'tests', 'status': 'passed'},
        ],
      }, 'new'),
      isFalse,
    );
    expect(
      harness.verifiedReport({
        ...base,
        'command': 'device',
        'platform': 'ios',
        'steps': <Object?>[],
      }, 'new'),
      isFalse,
    );
  });
  test('accessibility scaling and hidden skipped tests are violations', () {
    expect(
      inspectDart(
        'lib/ui/a.dart',
        'void build() {MediaQuery(textScaler: TextScaler.noScaling, child: child);}',
      ),
      isNotEmpty,
    );
    expect(
      inspectDart(
        'test/a.dart',
        "void main(){group('x', (){}, skip: 'later');}",
      ),
      isNotEmpty,
    );
  });
  test('local overrides, missing required tests and Pods are rejected', () {
    final dir = policyFixture();
    File('${dir.path}/pubspec.yaml').writeAsStringSync(
      '\ndependency_overrides:\n  permission_handler_apple:\n    path: third_party/permission_handler_apple\n',
      mode: FileMode.append,
    );
    File('${dir.path}/ios/Podfile').writeAsStringSync('platform :ios');
    final config = jsonDecode(
      jsonEncode(loadYaml(File('harness.yaml').readAsStringSync())),
    ) as Map<String, dynamic>;
    final findings = inspectProject(dir, config).map((f) => f.rule).toSet();
    expect(
      findings,
      containsAll(['dependency-override', 'native-stack', 'required-test']),
    );
  });
  test('only the generated API package may be depended on by path', () {
    final config = jsonDecode(
      jsonEncode(loadYaml(File('harness.yaml').readAsStringSync())),
    ) as Map<String, dynamic>;
    Set<String> sourceRules(String dependency) {
      final dir = policyFixture();
      File('${dir.path}/pubspec.yaml').writeAsStringSync('''
name: trial
environment:
  sdk: ^3.13.7
dependencies:
  flutter:
    sdk: flutter
$dependency
''');
      return inspectProject(dir, config)
          .where((f) => f.rule == 'non-hosted-dependency')
          .map((f) => f.rule)
          .toSet();
    }

    // It is this repository's own code, generated from the service's contract.
    expect(
      sourceRules('  wenyan_api:\n    path: packages/wenyan_api\n'),
      isEmpty,
    );
    expect(sourceRules('  wenyan_api: ^1.0.0\n'), isEmpty);

    for (final dependency in [
      // Another package by path.
      '  permission_handler_apple:\n    path: third_party/permission_handler_apple\n',
      '  helper:\n    path: packages/helper\n',
      // The generated package's name, but a source that is not inside the repository.
      '  wenyan_api:\n    path: ../wenyan_api\n',
      '  wenyan_api:\n    path: packages/../../wenyan_api\n',
      '  wenyan_api:\n    path: /Users/someone/wenyan_api\n',
      // A path inside the repository with anything else added to it.
      '  wenyan_api:\n    path: packages/wenyan_api\n    git:\n      url: https://example.com/wenyan_api.git\n',
      // From a repository rather than pub.
      '  wenyan_api:\n    git:\n      url: https://example.com/wenyan_api.git\n',
    ]) {
      expect(sourceRules(dependency), {
        'non-hosted-dependency',
      }, reason: 'depending as\n$dependency');
    }
  });
  test('empty machine output cannot claim tests or matrix execution', () {
    final config = jsonDecode(
      jsonEncode(loadYaml(File('harness.yaml').readAsStringSync())),
    ) as Map<String, dynamic>;
    final result = executionResult(
      '{"type":"done","success":true}',
      Directory.current,
      config,
    );
    expect(result['passed'], isFalse);
    expect(result['matrixCases'], 0);
    expect(result['missingSuites'], isNotEmpty);
  });
  test('missing coverage is a failure, not zero executable lines', () {
    final dir = Directory.systemTemp.createTempSync('harness-coverage-');
    addTearDown(() => dir.deleteSync(recursive: true));
    Directory('${dir.path}/lib/domain').createSync(recursive: true);
    File('${dir.path}/lib/domain/f.dart')
        .writeAsStringSync('int value() => 1;');
    final result = coverageResult('', dir, {
      'roots': ['lib/domain/'],
      'exclude': <String>[],
      'aggregate': 80,
      'per_file': 60,
    });
    expect(result['passed'], isFalse);
    expect(result['missing'], contains('lib/domain/f.dart'));
  });
  test('policy_check reports the project scan and test results as JSON', () {
    final dir = policyFixture();
    File('${dir.path}/ios/Podfile').writeAsStringSync('platform : ios');
    final config = jsonDecode(
      jsonEncode(loadYaml(File('harness.yaml').readAsStringSync())),
    ) as Map<String, dynamic>;
    final reported =
        jsonDecode(policyCheck(['policy', dir.path])) as Map<String, dynamic>;
    expect(reported['findings'], [
      for (final f in inspectProject(dir, config))
        {'file': f.file, 'rule': f.rule, 'message': f.message},
    ]);
    expect(
      (reported['findings'] as List).map((f) => (f as Map)['rule']),
      containsAll(['native-stack', 'required-test']),
    );

    for (final name in ['lib/domain', 'lib/application', 'lib/data']) {
      Directory('${dir.path}/$name').createSync(recursive: true);
    }
    File('${dir.path}/lib/domain/f.dart')
        .writeAsStringSync('int value() => 1;');
    final lcov = File('${dir.path}/lcov.info')
      ..writeAsStringSync('SF:lib/domain/f.dart\nDA:1,3\nend_of_record\n');
    final log = File('${dir.path}/tests.log')
      ..writeAsStringSync('{"type":"done","success":true}\n');
    final results = jsonDecode(
      policyCheck(['results', dir.path, lcov.path, log.path]),
    ) as Map<String, dynamic>;
    expect((results['coverage'] as Map)['files'], {'lib/domain/f.dart': 100.0});
    expect((results['coverage'] as Map)['passed'], isTrue);
    expect((results['execution'] as Map)['completed'], isTrue);
    expect((results['execution'] as Map)['passed'], isFalse);
  });
  test('policy_check rejects incomplete and unknown requests', () {
    expect(() => policyCheck(['policy']), throwsA(isA<ArgumentError>()));
    expect(
      () => policyCheck(['results', Directory.current.path]),
      throwsA(isA<ArgumentError>()),
    );
    expect(
      () => policyCheck(['other', Directory.current.path]),
      throwsA(isA<ArgumentError>()),
    );
  });
  test('only the leading JSON object of a command log is trusted', () {
    expect(harness.firstLineObject('{"findings":[]}\n\n'), {
      'findings': <Object?>[],
    });
    expect(harness.firstLineObject('{"coverage":{}}\nwarning\n'), {
      'coverage': <String, Object?>{},
    });
    expect(harness.firstLineObject('[]\n'), isNull);
    expect(harness.firstLineObject('not json\n'), isNull);
  });
  test('macro arguments are read under either module directory name', () {
    final dir = Directory.systemTemp.createTempSync('harness-xcode-');
    addTearDown(() => dir.deleteSync(recursive: true));
    final target = Directory(
      '${dir.path}/permission_handler_apple.build/Debug-iphoneos',
    );
    for (final module in [
      'permission_handler_apple-t.build',
      'permission_handler_apple.build',
    ]) {
      File('${target.path}/$module/Objects-normal/arm64/args-common-args.resp')
        ..createSync(recursive: true)
        ..writeAsStringSync(
          "'-DPERMISSION_MICROPHONE=1' '-DPERMISSION_CAMERA=0' "
          "'-DPERMISSION_PHOTOS=1' '-DSWIFT_PACKAGE=1'\n",
        );
    }
    File(
      '${target.path}/permission_handler_apple.build/Objects-normal/arm64/note',
    ).writeAsStringSync('PERMISSION_CAMERA=1');
    const flags = [
      'PERMISSION_MICROPHONE=1',
      'PERMISSION_CAMERA=0',
      'PERMISSION_PHOTOS=1',
    ];
    expect(
      harness.macroArguments(target),
      unorderedEquals([...flags, ...flags]),
    );
    expect(harness.macroArguments(Directory('${dir.path}/missing')), isEmpty);
  });
}
