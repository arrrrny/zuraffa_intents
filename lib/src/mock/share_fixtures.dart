import '../domain/commands/share_command.dart';
import '../domain/entities/enums/shared_attachment_type.dart';
import '../domain/entities/shared_attachment/shared_attachment.dart';
import '../domain/entities/shared_media/shared_media.dart';

/// Deterministic share fixtures for tests and demos.
///
/// Every value is a literal: no clock, no random id, no device path that
/// exists on only one machine. Two calls return equal payloads, so a test can
/// pin them and a mock can replay them.
abstract final class ShareFixtures {
  /// A text share (a deep link) with a subject and a named recipient.
  static SharedMedia incomingText() => SharedMedia.fromTrusted(
    content: 'https://go.zuzu.dev/scan/abc',
    speakableGroupName: 'Scan result',
    conversationIdentifier: 'conversation-scan',
    recipientIdentifiers: const <String?>['recipient-1'],
    subject: 'Scan result',
  );

  /// An image share carrying one attachment.
  static SharedMedia incomingImage() => SharedMedia.fromTrusted(
    attachments: <SharedAttachment>[
      SharedAttachment.fromTrusted(
        path: '/fixtures/share/scan.png',
        type: SharedAttachmentType.image,
      ),
    ],
    content: 'Scanned barcode',
    speakableGroupName: 'Camera',
    imageFilePath: '/fixtures/share/avatar.png',
  );

  /// A mixed share: text plus a PDF attachment.
  static SharedMedia incomingDocument() => SharedMedia.fromTrusted(
    attachments: <SharedAttachment>[
      SharedAttachment.fromTrusted(
        path: '/fixtures/share/report.pdf',
        type: SharedAttachmentType.file,
      ),
    ],
    content: 'Quarterly report',
    subject: 'Report',
    serviceName: 'Files',
    senderIdentifier: 'sender-1',
  );

  /// The warm-start sequence, in delivery order.
  static List<SharedMedia> liveShares() => <SharedMedia>[
    incomingText(),
    incomingImage(),
  ];

  /// An outgoing text command.
  static ShareTextCommand outgoingText() => ShareTextCommand(
    commandId: 'command-text-1',
    text: 'https://go.zuzu.dev/scan/abc',
    subject: 'Scan result',
  );

  /// An outgoing file command.
  static ShareFilesCommand outgoingFiles() => ShareFilesCommand(
    commandId: 'command-files-1',
    files: const <String>['/fixtures/share/report.pdf'],
    mimeHints: const <String, String>{
      '/fixtures/share/report.pdf': 'application/pdf',
    },
    subject: 'Report',
  );

  /// A cold-start read command.
  static ReceiveInitialShareCommand receiveInitial() =>
      ReceiveInitialShareCommand(commandId: 'command-initial-1');

  /// A reset command.
  static ResetInitialShareCommand resetInitial() =>
      ResetInitialShareCommand(commandId: 'command-reset-1');

  /// A warm-start subscription command.
  static WatchSharesCommand watch() =>
      WatchSharesCommand(commandId: 'command-watch-1');
}
