// GENERATED STUB — hand step (A8: composition deferred; zuraffa#1420 workaround).
//
// behavior_id: A8
// source_criterion: AC-8
library;

import 'dart:io';

/// Subject for behavior A8: the publishability surface under test.
String subjectA8() => File('pubspec.yaml').readAsStringSync();
