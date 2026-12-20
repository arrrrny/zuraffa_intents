// GENERATED STUB — `zfa tdd gen U1` (spec 044-test-tdd-generation).
//
// behavior_id: U1
// source_criterion: FR-001, SharedAttachmentType
// description: `SharedAttachmentType` MUST expose exactly the four share
//
// Hand-delta (arrrrny/zuraffa#1420 workaround): the stub body is
// implemented against the real entity surface — the behavior's
// observable outcome is the vocabulary itself.
//
// The subject name is derived from the behavior id (`subjectU1`) in
// lowerCamelCase so the generated surface is lint-clean without a
// suppression (issue #1035).
library;

import 'package:zuraffa_intents/src/domain/entities/enums/shared_attachment_type.dart';

/// Subject for behavior U1.
List<SharedAttachmentType> subjectU1() => SharedAttachmentType.values;
