// GENERATED IMPLEMENTATION — `zfa tdd compose A5` (issue
// #642; spec 052-acceptance-make-composition: the acceptance subject is
// composed against the feature's green / entity-wired unit subjects by a
// generation-pipeline step, never by a wrapper or by hand).
//
// behavior_id: A5
// source_criterion: AC-5
// composed against: U1 (/Users/arrrrny/Developer/zuraffa_intents/lib/tdd/001-intents-port/u1_subject.dart)
// description: exactly two records exist in call order and the second carries
//
// This replaces the `zfa tdd gen` stub with the minimal composed
// implementation (spec 047 FR-005): the feature's unit subjects are the
// implementation anchors. An anchor marked [entity-wired] carries only
// the `zfa tdd wire` wiring so far (issue #923) — the composed scenario's
// real green transition lands when those unit subjects are filled with
// business logic in later cycles. Extend the body with real behavior in
// later cycles — the paired test file is immutable (044 ownership).
//
// The subject name is derived from the behavior id (`subjectA5`) in
// lowerCamelCase so the generated surface is lint-clean without a
// suppression (issue #1035).
library;

import 'package:zuraffa_intents/tdd/001-intents-port/u1_subject.dart'
    as anchor0;

/// Subject for behavior A5, composed against the
/// feature's unit subject anchors by the generation pipeline.
void subjectA5() {
  // Composition anchor: references the feature's green / entity-wired unit
  // subjects this behavior builds on.
  final composedUnitAnchors = <Function>[anchor0.subjectU1];
  assert(
    composedUnitAnchors.isNotEmpty,
    'A5 composes at least one unit anchor',
  );
}
