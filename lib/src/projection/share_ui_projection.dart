import 'package:zorphy_annotation/zorphy_annotation.dart';

import '../domain/entities/shared_attachment/shared_attachment.dart';
import '../domain/entities/shared_media/shared_media.dart';

part 'share_ui_projection.zorphy.dart';

/// The serialized, privacy-filtered projection of a shared payload for the UI.
///
/// A widget renders this, never a [SharedMedia]: it carries only display-safe
/// shape (counts, kinds, presence flags) and deliberately drops every private
/// payload field — the shared text, file paths, sender/recipient and
/// conversation identifiers, service names and image paths. The generated
/// wire codec is deterministic (fixed field order, no timestamps) so a fixture
/// projection can be pinned in a golden test.
@ZorphyValue()
abstract class $ShareUiProjection {
  /// `incoming` or `outgoing`.
  String get source;

  /// How many attachments the payload carried.
  int get attachmentCount;

  /// The attachment kinds, in payload order, as enum names.
  List<String> get attachmentKinds;

  /// Whether the payload carried text.
  bool get hasText;

  /// Whether the payload carried a subject.
  bool get hasSubject;

  /// Whether the payload named at least one recipient.
  bool get hasRecipients;
}

/// Projects [media] received from the platform.
ShareUiProjection incomingShareUiProjection(SharedMedia media) =>
    _projectShareUi('incoming', media);

/// Projects a payload the app is about to send.
ShareUiProjection outgoingShareUiProjection(SharedMedia media) =>
    _projectShareUi('outgoing', media);

ShareUiProjection _projectShareUi(String source, SharedMedia media) {
  final attachments = media.attachments ?? const <SharedAttachment>[];
  return ShareUiProjection.fromTrusted(
    source: source,
    attachmentCount: attachments.length,
    attachmentKinds: List<String>.unmodifiable(
      attachments.map((attachment) => attachment.type.name),
    ),
    hasText: (media.content ?? '').isNotEmpty,
    hasSubject: (media.subject ?? '').isNotEmpty,
    hasRecipients: (media.recipientIdentifiers ?? const <String?>[]).any(
      (identifier) => identifier != null,
    ),
  );
}
