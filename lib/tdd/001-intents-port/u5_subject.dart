// GENERATED STUB — `zfa tdd gen U5` (spec 044-test-tdd-generation).
//
// behavior_id: U5
// source_criterion: FR-005, SharedMedia
// description: `SharedMedia.copyWith` MUST replace only the given fields
//
// Hand-delta (arrrrny/zuraffa#1420 workaround): implemented against the
// real entity surface — the behavior's observable outcomes live on
// SharedMedia.copyWith/equality.
//
// The subject name is derived from the behavior id (`subjectU5`) and is
// in lowerCamelCase so the generated surface is lint-clean (issue #1035).
library;

import 'package:zuraffa_intents/src/domain/entities/enums/shared_attachment_type.dart';
import 'package:zuraffa_intents/src/domain/entities/shared_attachment/shared_attachment.dart';
import 'package:zuraffa_intents/src/domain/entities/shared_media/shared_media.dart';

/// Subject for behavior U5: the base carrier.
SharedMedia subjectU5() => SharedMedia.fromTrusted(
  attachments: [
    SharedAttachment.fromTrusted(
      path: '/tmp/a.png',
      type: SharedAttachmentType.image,
    ),
  ],
  content: 'original',
  speakableGroupName: 'Mom',
);

/// A vocabulary kind for the replacement list under test.
SharedAttachmentType attachmentType() => SharedAttachmentType.file;
