// GENERATED STUB — hand step (U1:hand, issue #1308 seam).
//
// behavior_id: U1
// source_criterion: FR-001, publishability
library;

import 'dart:io';

/// Subject for behavior U1: the publish metadata.
Map<String, String> subjectU1() => {
  'pubspec': File('pubspec.yaml').readAsStringSync(),
  'changelog': File('CHANGELOG.md').readAsStringSync(),
  'license': File('LICENSE').readAsStringSync(),
};
