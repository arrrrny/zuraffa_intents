// GENERATED STUB — `zfa tdd gen U8` (spec 044-test-tdd-generation
// + issue #1259 contract derivation).
//
// behavior_id: U8
// source_criterion: FR-008, ShareIntentPort.sharedMediaStream
//
// Hand step (U8:hand): the subject exposes the real in-memory port —
// the behavior's observable outcomes live on the sharedMediaStream
// broadcast/lazy-singleton contract.
//
// The subject name is derived from the behavior id (`subjectU8`) and is
// in lowerCamelCase so the generated surface is lint-clean (issue #1035).
library;

import 'package:zuraffa_intents/src/data/intents/in_memory_share_intent_adapter.dart';

/// Subject for behavior U8.
InMemoryShareIntentAdapter subjectU8() => InMemoryShareIntentAdapter();
