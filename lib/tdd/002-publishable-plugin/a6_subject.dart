// GENERATED STUB — hand step (A6: composition deferred; zuraffa#1420 workaround).
//
// behavior_id: A6
// source_criterion: AC-6
// ignore_for_file: non_constant_identifier_names
library;

import '../../src/mock/mock_intents_port.dart';
import '../../src/module/intents_module.dart';

/// Subject for behavior A6: a fresh module composition.
IntentsModule subject_a6() => IntentsModule(port: MockIntentsPort());
