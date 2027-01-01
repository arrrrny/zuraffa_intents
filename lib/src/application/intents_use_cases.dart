import 'dart:ui' show Rect;

import 'package:zuraffa_core/runtime.dart';

import '../domain/commands/share_command.dart';
import '../domain/entities/shared_media/shared_media.dart';
import '../domain/intents/intents_port.dart';
import '../domain/outbound/share_sender_port.dart';

/// What a submitted [ShareCommand] produced, in typed rows.
sealed class ShareCommandOutcome {
  const ShareCommandOutcome();
}

/// A command that answered with the boot-time share (or its absence).
final class ShareCommandMedia extends ShareCommandOutcome {
  const ShareCommandMedia(this.media);

  final SharedMedia? media;
}

/// A command that completed with no payload.
final class ShareCommandAcknowledged extends ShareCommandOutcome {
  const ShareCommandAcknowledged();
}

/// A command that answered with the live share stream.
final class ShareCommandShares extends ShareCommandOutcome {
  const ShareCommandShares(this.shares);

  final Stream<SharedMedia> shares;
}

/// The application boundary of the intents seam.
///
/// Platform callbacks submit commands here; no callback is allowed to hand a
/// payload to a widget directly. Every use case takes the port by
/// constructor and the execution context by argument, so the boundary is the
/// only place that decides which platform operation runs.
final class ShareCommandGateway {
  const ShareCommandGateway(this._port);

  final IntentsPort _port;

  /// Executes [command] over the typed port.
  Future<Result<ShareCommandOutcome, AppFailure>> submit(
    ShareCommand command,
    ZfaContext context,
  ) async {
    final abort = context.abortFailure;
    if (abort != null) return Err<ShareCommandOutcome, AppFailure>(abort);
    switch (command) {
      case ReceiveInitialShareCommand():
        final read = await _port.getInitialSharedMedia(context);
        return read.map<ShareCommandOutcome>(ShareCommandMedia.new);
      case ResetInitialShareCommand():
        final reset = await _port.resetInitialSharedMedia(context);
        return reset.map<ShareCommandOutcome>(
          (_) => const ShareCommandAcknowledged(),
        );
      case WatchSharesCommand():
        return Ok<ShareCommandOutcome, AppFailure>(
          ShareCommandShares(_port.watchSharedMedia(context)),
        );
      case RecordSentMessageCommand(
        :final conversationIdentifier,
        :final conversationName,
        :final conversationImageFilePath,
        :final serviceName,
      ):
        final recorded = await _port.recordSentMessage(
          conversationIdentifier: conversationIdentifier,
          conversationName: conversationName,
          conversationImageFilePath: conversationImageFilePath,
          serviceName: serviceName,
          context: context,
        );
        return recorded.map<ShareCommandOutcome>(
          (_) => const ShareCommandAcknowledged(),
        );
      case ShareTextCommand(:final text, :final subject):
        final sent = await _port.shareText(
          text: text,
          subject: subject,
          context: context,
        );
        return requireSharePresented(sent)
            .map<ShareCommandOutcome>((_) => const ShareCommandAcknowledged());
      case ShareFilesCommand(:final files, :final mimeHints, :final subject):
        final sent = await _port.shareFiles(
          files: files,
          mimeHints: mimeHints,
          subject: subject,
          context: context,
        );
        return requireSharePresented(sent)
            .map<ShareCommandOutcome>((_) => const ShareCommandAcknowledged());
    }
  }
}

/// Reads the boot-time initial share (cold start).
final class ReadInitialShareUseCase {
  const ReadInitialShareUseCase(this._port);

  final IntentsPort _port;

  Future<Result<SharedMedia?, AppFailure>> call(ZfaContext context) =>
      _port.getInitialSharedMedia(context);
}

/// Clears the boot-time initial share after handling.
final class ResetInitialShareUseCase {
  const ResetInitialShareUseCase(this._port);

  final IntentsPort _port;

  Future<Result<void, AppFailure>> call(ZfaContext context) =>
      _port.resetInitialSharedMedia(context);
}

/// Subscribes to live shares (warm start).
final class WatchSharesUseCase
    extends ZfaStreamUseCase<WatchSharesCommand, SharedMedia> {
  const WatchSharesUseCase(this._port);

  final IntentsPort _port;

  @override
  Stream<SharedMedia> execute(WatchSharesCommand intent, ZfaContext context) =>
      _port.watchSharedMedia(context);
}

/// Records a sent message for OS share suggestions.
final class RecordSentMessageUseCase {
  const RecordSentMessageUseCase(this._port);

  final IntentsPort _port;

  Future<Result<void, AppFailure>> call({
    required String conversationIdentifier,
    required String conversationName,
    String? conversationImageFilePath,
    String? serviceName,
    required ZfaContext context,
  }) {
    return _port.recordSentMessage(
      conversationIdentifier: conversationIdentifier,
      conversationName: conversationName,
      conversationImageFilePath: conversationImageFilePath,
      serviceName: serviceName,
      context: context,
    );
  }
}

/// Presents the outbound share surface for text.
final class SendTextUseCase {
  const SendTextUseCase(this._port);

  final IntentsPort _port;

  Future<Result<ShareSendResult, AppFailure>> call({
    required String text,
    String? subject,
    Rect? anchor,
    required ZfaContext context,
  }) {
    return _port
        .shareText(
          text: text,
          subject: subject,
          anchor: anchor,
          context: context,
        )
        .then(requireSharePresented);
  }
}

/// Presents the outbound share surface for files.
final class SendFilesUseCase {
  const SendFilesUseCase(this._port);

  final IntentsPort _port;

  Future<Result<ShareSendResult, AppFailure>> call({
    required List<String> files,
    String? subject,
    Map<String, String>? mimeHints,
    Rect? anchor,
    required ZfaContext context,
  }) {
    return _port
        .shareFiles(
          files: files,
          subject: subject,
          mimeHints: mimeHints,
          anchor: anchor,
          context: context,
        )
        .then(requireSharePresented);
  }
}

/// The use cases one started intents module exposes, constructor-injected
/// over one port.
final class IntentsUseCases {
  IntentsUseCases(this.port)
    : readInitialShare = ReadInitialShareUseCase(port),
      resetInitialShare = ResetInitialShareUseCase(port),
      watchShares = WatchSharesUseCase(port),
      recordSentMessage = RecordSentMessageUseCase(port),
      sendText = SendTextUseCase(port),
      sendFiles = SendFilesUseCase(port),
      gateway = ShareCommandGateway(port);

  final IntentsPort port;
  final ReadInitialShareUseCase readInitialShare;
  final ResetInitialShareUseCase resetInitialShare;
  final WatchSharesUseCase watchShares;
  final RecordSentMessageUseCase recordSentMessage;
  final SendTextUseCase sendText;
  final SendFilesUseCase sendFiles;
  final ShareCommandGateway gateway;
}
