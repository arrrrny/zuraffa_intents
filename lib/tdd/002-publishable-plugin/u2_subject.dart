// GENERATED STUB — hand step (U2:hand, issue #1308 seam).
//
// behavior_id: U2
// source_criterion: FR-002, sharedAttachmentWireMap.sharedAttachmentWireMap, sharedMediaWireMap.sharedMediaWireMap
library;

import 'package:zuraffa_intents/src/domain/entities/enums/shared_attachment_type.dart';
import 'package:zuraffa_intents/src/domain/entities/shared_attachment/shared_attachment.dart';
import 'package:zuraffa_intents/src/domain/entities/shared_media/shared_media.dart';

/// Subject for behavior U2: the attachment wire-map fixture.
SharedAttachment attachmentU2() => SharedAttachment.fromTrusted(
  path: '/tmp/a.png',
  type: SharedAttachmentType.image,
);

/// Subject for behavior U2: the media wire-map fixture.
SharedMedia mediaU2() => SharedMedia.fromTrusted(
  attachments: [
    SharedAttachment.fromTrusted(
      path: '/tmp/a.png',
      type: SharedAttachmentType.image,
    ),
  ],
  recipientIdentifiers: const ['user-1', null],
  content: 'hello',
);

/// Subject for behavior U2: the minimal media fixture.
SharedMedia minimalU2() => SharedMedia.fromTrusted();
