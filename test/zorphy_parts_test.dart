import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The Zorphy part integrity gate: a Zorphy archetype is only reproducible
/// from source when its `.zorphy.dart` part is committed and byte-identical
/// to a fresh build.
///
/// The freshness check runs the real `build_runner` in `--only-check` mode,
/// which writes nothing and exits non-zero when a committed output is
/// incorrect, missing or unexpected.
void main() {
  final root = Directory.current;

  test('every zorphy part directive has a committed part file', () {
    final directives = _zorphyPartDirectives(root);
    expect(
      directives,
      isNotEmpty,
      reason: 'no `part ...zorphy.dart` directive found under lib/ or test/',
    );
    for (final entry in directives.entries) {
      expect(
        File(entry.value).existsSync(),
        isTrue,
        reason:
            '${entry.key} declares part ${entry.value} but the part is not '
            'committed',
      );
    }
  });

  test('every @Zorphy archetype declares a zorphy part', () {
    final archetype = RegExp(r'^\s*@Zorphy\w+\s*\(', multiLine: true);
    final missing = <String>[];
    for (final dir in [
      Directory('${root.path}/lib'),
      Directory('${root.path}/test'),
    ]) {
      if (!dir.existsSync()) continue;
      for (final file in _dartSources(dir)) {
        final source = file.readAsStringSync();
        if (!archetype.hasMatch(source)) continue;
        if (!RegExp(
          r"^\s*part\s+'[^']+\.zorphy\.dart';",
          multiLine: true,
        ).hasMatch(source)) {
          missing.add(file.path);
        }
      }
    }
    expect(
      missing,
      isEmpty,
      reason: 'Zorphy archetypes without a part directive: $missing',
    );
  });

  test('committed parts are byte-identical to a fresh build', () async {
    final result = await Process.run('dart', [
      'run',
      'build_runner',
      'build',
      '--only-check',
    ], workingDirectory: root.path);
    expect(
      result.exitCode,
      0,
      reason:
          'a committed zorphy part drifted from a fresh build '
          '(dart run build_runner build --only-check):\n'
          '${result.stdout}\n${result.stderr}',
    );
  }, timeout: const Timeout(Duration(minutes: 15)));
}

/// Every `part 'x.zorphy.dart';` directive under lib/ and test/, mapped to
/// the absolute part path it declares.
Map<String, String> _zorphyPartDirectives(Directory root) {
  final directive = RegExp(
    r"^\s*part\s+'([^']+\.zorphy\.dart)';",
    multiLine: true,
  );
  final found = <String, String>{};
  for (final dir in [
    Directory('${root.path}/lib'),
    Directory('${root.path}/test'),
  ]) {
    if (!dir.existsSync()) continue;
    for (final file in _dartSources(dir)) {
      for (final match in directive.allMatches(file.readAsStringSync())) {
        final declared = match.group(1)!;
        found['${file.path}:$declared'] = '${file.parent.path}/$declared';
      }
    }
  }
  return found;
}

/// Every non-generated Dart source under [dir].
Iterable<File> _dartSources(Directory dir) => dir
    .listSync(recursive: true)
    .whereType<File>()
    .where(
      (file) =>
          file.path.endsWith('.dart') &&
          !file.path.endsWith('.zorphy.dart') &&
          !file.path.endsWith('.g.dart'),
    );
