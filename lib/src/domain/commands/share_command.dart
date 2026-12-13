import 'package:zorphy_annotation/zorphy_annotation.dart';

part 'share_command.zorphy.dart';

/// The domain command family for the share seam.
///
/// A platform share is a *payload* (see `SharePayload`); a command is the
/// validated, replay-classified request the application layer executes over
/// the typed port. Keeping the two apart is the contract: platform callbacks
/// never hand a raw payload straight to a widget, they submit a command to a
/// use case.
@ZorphyIntent(replaySafe: true)
abstract class $ShareCommand {
  /// Correlation identity for one submitted command.
  String get commandId;
}

/// Ask for the boot-time initial share (cold start).
@ZorphyIntent(replaySafe: true)
abstract class $ReceiveInitialShareCommand implements $ShareCommand {}

/// Clear the boot-time initial share after it has been handled.
@ZorphyIntent(replaySafe: true)
abstract class $ResetInitialShareCommand implements $ShareCommand {}

/// Subscribe to live shares (warm start).
@ZorphyIntent(replaySafe: true)
abstract class $WatchSharesCommand implements $ShareCommand {}

/// Record a sent message so the OS can suggest the conversation.
@ZorphyIntent(replaySafe: false)
abstract class $RecordSentMessageCommand implements $ShareCommand {
  String get conversationIdentifier;
  String get conversationName;
  String? get conversationImageFilePath;
  String? get serviceName;
}

/// Share plain text (a deep link, a barcode payload, …).
@ZorphyIntent(replaySafe: false)
abstract class $ShareTextCommand implements $ShareCommand {
  String get text;
  String? get subject;
}

/// Share local files.
@ZorphyIntent(replaySafe: false)
abstract class $ShareFilesCommand implements $ShareCommand {
  List<String> get files;
  Map<String, String> get mimeHints;
  String? get subject;
}
