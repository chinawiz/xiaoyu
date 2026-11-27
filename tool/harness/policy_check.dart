import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import 'policy.dart';

/// The analyzer-based checks run in their own process. `package:analyzer` is
/// imported here instead of tool/harness.dart, so starting any other harness
/// command does not compile it first.
///
/// Usage: dart tool/harness/policy_check.dart policy PROJECT
///        dart tool/harness/policy_check.dart results PROJECT LCOV TEST_LOG
String policyCheck(List<String> arguments) {
  if (arguments.length < 2) {
    throw ArgumentError('Use policy|results PROJECT [LCOV TEST_LOG]');
  }
  final project = Directory(arguments[1]).absolute;
  final config = jsonDecode(
    jsonEncode(
      loadYaml(File(p.join(project.path, 'harness.yaml')).readAsStringSync()),
    ),
  ) as Map<String, dynamic>;
  switch (arguments[0]) {
    case 'policy':
      return jsonEncode({
        'findings': [
          for (final f in inspectProject(project, config))
            {'file': f.file, 'rule': f.rule, 'message': f.message},
        ],
      });
    case 'results':
      if (arguments.length != 4) {
        throw ArgumentError('results needs the LCOV and TEST_LOG files');
      }
      return jsonEncode({
        'coverage': coverageResult(
          File(arguments[2]).readAsStringSync(),
          project,
          Map<String, dynamic>.from(config['coverage'] as Map),
        ),
        'execution': executionResult(
          File(arguments[3]).readAsStringSync(),
          project,
          config,
        ),
      });
    default:
      throw ArgumentError.value(arguments[0], 'check', 'Unknown policy check');
  }
}

void main(List<String> arguments) {
  stdout.writeln(policyCheck(arguments));
}
