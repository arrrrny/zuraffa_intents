import '../domain/entities/shared_attachment/shared_attachment.dart';
import '../domain/entities/shared_media/shared_media.dart';

/// The serialized, privacy-filtered projection of a shared payload for the UI.
///
/// A widget renders this, never a [SharedMedia]: it carries only display-safe
/// shape (counts, kinds, presence flags) and deliberately drops every private
/// payload field — the shared text, file paths, sender/recipient and
/// conversation identifiers, service names and image paths. [toJson] is
/// deterministic (fixed key order, no timestamps) so a fixture projection can
/// be pinned in a golden test.
final class ShareUiProjection {
  const ShareUiProjection({
    required this.source,
    required this.attachmentCount,
    required this.attachmentKinds,
    required this.hasText,
    required this.hasSubject,
    required this.hasRecipients,
  });

  /// Projects [media] received from the platform.
  factory ShareUiProjection.incoming(SharedMedia media) =>
      _project('incoming', media);

  /// Projects a payload the app is about to send.
  factory ShareUiProjection.outgoing(SharedMedia media) =>
      _project('outgoing', media);

  static ShareUiProjection _project(String source, SharedMedia media) {
    final attachments = media.attachments ?? const <SharedAttachment>[];
    return ShareUiProjection(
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

  /// `incoming` or `outgoing`.
  final String source;

  /// How many attachments the payload carried.
  final int attachmentCount;

  /// The attachment kinds, in payload order, as enum names.
  final List<String> attachmentKinds;

  /// Whether the payload carried text.
  final bool hasText;

  /// Whether the payload carried a subject.
  final bool hasSubject;

  /// Whether the payload named at least one recipient.
  final bool hasRecipients;

  /// The display-safe wire form: shape only, never payload content.
  Map<String, Object?> toJson() => <String, Object?>{
    'source': source,
    'attachmentCount': attachmentCount,
    'attachmentKinds': attachmentKinds,
    'hasText': hasText,
    'hasSubject': hasSubject,
    'hasRecipients': hasRecipients,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ShareUiProjection &&
          other.source == source &&
          other.attachmentCount == attachmentCount &&
          _listEquals(other.attachmentKinds, attachmentKinds) &&
          other.hasText == hasText &&
          other.hasSubject == hasSubject &&
          other.hasRecipients == hasRecipients;

  @override
  int get hashCode => Object.hash(
    source,
    attachmentCount,
    Object.hashAll(attachmentKinds),
    hasText,
    hasSubject,
    hasRecipients,
  );

  @override
  String toString() => 'ShareUiProjection(${toJson()})';

  static bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
