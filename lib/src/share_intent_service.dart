import 'package:flutter/services.dart';
import 'package:zuraffa_core/runtime.dart';

import 'data/intents/in_memory_share_intent_adapter.dart';
import 'data/outbound/in_memory_share_sender_adapter.dart';
import 'domain/entities/shared_media/shared_media.dart';
import 'domain/intents/share_intent_port.dart';
import 'domain/outbound/share_sender_port.dart';
import 'platform/intents_error_normalizer.dart';
import 'platform/method_channel/method_channel_share_intent_port.dart';
import 'platform/share_plus/share_plus_share_sender_port.dart';

export 'data/intents/in_memory_share_intent_adapter.dart';
export 'data/outbound/in_memory_share_sender_adapter.dart';
export 'domain/intents/share_intent_port.dart';
export 'domain/outbound/share_sender_port.dart';
export 'platform/method_channel/method_channel_share_intent_port.dart';
export 'platform/share_plus/share_plus_share_sender_port.dart';
export 'platform/wire/share_intents_wire.dart';

/// The app-facing share-intent facade: the boot-time initial share, the
/// live share stream, and sent-message share-suggestion recording —
/// over the registered [ShareIntentPort] — plus the outbound send seam
/// ([shareText]/[shareFiles]) over the registered [ShareSenderPort].
///
/// Every method is a typed boundary: it takes the caller's [ZfaContext]
/// and answers a kernel [Result] instead of throwing, so a cancelled or
/// expired context and a platform error are values the caller switches on
/// (zuraffa_core#362). The outbound calls run under [ZfaPlatformCallGuard]
/// here and the inbound delegations through [_inbound], which normalizes a
/// throwing port into an [AppFailure] instead of leaking it.
///
/// ```dart
/// final intents = ShareIntentService.platform();
/// final boot = await intents.getInitialSharedMedia(context);
/// if (boot.valueOrNull != null) await intents.resetInitialSharedMedia(context);
/// intents.sharedMediaStream.listen(handleShare);
/// final sent = await intents.shareText(
///     text: 'go.zuzu.dev/scan/abc',
///     subject: 'Scan result',
///     context: context);
/// ```
class ShareIntentService {
  /// The port this facade delegates to (the
  /// [MethodChannelShareIntentPort] platform driver under [ShareIntentService.platform],
  /// the pure-Dart [InMemoryShareIntentAdapter] when constructed directly —
  /// the test/dev default).
  final ShareIntentPort port;

  /// The port the send methods delegate to (the
  /// [SharePlusShareSenderPort] platform driver under
  /// [ShareIntentService.platform], the pure-Dart
  /// [InMemoryShareSenderAdapter] when constructed directly — the
  /// test/dev default).
  final ShareSenderPort senderPort;

  ShareIntentService({ShareIntentPort? port, ShareSenderPort? senderPort})
    : port = port ?? InMemoryShareIntentAdapter(),
      senderPort = senderPort ?? InMemoryShareSenderAdapter();

  /// The plugin constructor: binds the method-channel platform driver (the
  /// real native share pipeline) and the share_plus-wrapping send driver
  /// (the real outbound share surface). Pass a [BinaryMessenger] to route
  /// the channels over a custom messenger (tests, background isolates).
  factory ShareIntentService.platform({BinaryMessenger? binaryMessenger}) =>
      ShareIntentService(
        port: MethodChannelShareIntentPort(binaryMessenger: binaryMessenger),
        senderPort: SharePlusShareSenderPort(),
      );

  /// The guarded invocation seam the outbound calls run under.
  static const ZfaPlatformCallGuard _guard = ZfaPlatformCallGuard();

  /// Runs one inbound delegation behind a typed boundary: an already-aborted
  /// [context] answers its abort failure without touching the port, and a
  /// port that throws (or a [ZfaContextAbortedException]) is normalized to
  /// an [AppFailure] — the facade's half of the class doc's promise that
  /// every inbound method answers a [Result] instead of throwing.
  Future<Result<T, AppFailure>> _inbound<T>(
    ZfaContext context,
    Future<Result<T, AppFailure>> Function() call,
  ) async {
    final abort = context.abortFailure;
    if (abort != null) return Err<T, AppFailure>(abort);
    try {
      return await call();
    } on ZfaContextAbortedException catch (aborted) {
      return Err<T, AppFailure>(aborted.failure);
    } catch (error, stackTrace) {
      return Err<T, AppFailure>(normalizeIntentsError(error, stackTrace));
    }
  }

  /// Returns the initially stored shared media for single time use on
  /// app boot.
  Future<Result<SharedMedia?, AppFailure>> getInitialSharedMedia(
    ZfaContext context,
  ) => _inbound<SharedMedia?>(
    context,
    () => port.getInitialSharedMedia(context),
  );

  /// Records a sent message so the share menu can suggest
  /// recipients/conversations to share to.
  Future<Result<void, AppFailure>> recordSentMessage({
    required String conversationIdentifier,
    required String conversationName,
    String? conversationImageFilePath,
    String? serviceName,
    required ZfaContext context,
  }) {
    return _inbound<void>(
      context,
      () => port.recordSentMessage(
        conversationIdentifier: conversationIdentifier,
        conversationName: conversationName,
        conversationImageFilePath: conversationImageFilePath,
        serviceName: serviceName,
        context: context,
      ),
    );
  }

  /// Resets the initial shared media to null to prevent duplicate
  /// handling.
  Future<Result<void, AppFailure>> resetInitialSharedMedia(
    ZfaContext context,
  ) => _inbound<void>(context, () => port.resetInitialSharedMedia(context));

  /// Stream that can be listened to for shared media when the app is
  /// already running — the port's stream instance, re-exposed
  /// identically.
  Stream<SharedMedia> get sharedMediaStream => port.sharedMediaStream;

  /// Presents the native share surface for [text] — the outbound seam
  /// over the registered [ShareSenderPort]. The port's outcome is the
  /// value (`ShareSendResult.success` says the surface was presented);
  /// a thrown channel error and a resolved
  /// [ShareSendResult.failure] are both the [Err] path — the facade's
  /// single translation seam applies it once (see [_send]).
  Future<Result<ShareSendResult, AppFailure>> shareText({
    required String text,
    String? subject,
    Rect? anchor,
    required ZfaContext context,
  }) {
    return _send(
      context,
      () => senderPort.shareText(text: text, subject: subject, anchor: anchor),
    );
  }

  /// Presents the native share surface for [files] — the outbound seam
  /// over the registered [ShareSenderPort], with the same typed outcome
  /// as [shareText].
  Future<Result<ShareSendResult, AppFailure>> shareFiles({
    required List<String> files,
    String? subject,
    Map<String, String>? mimeHints,
    Rect? anchor,
    required ZfaContext context,
  }) {
    return _send(
      context,
      () => senderPort.shareFiles(
        files: files,
        subject: subject,
        mimeHints: mimeHints,
        anchor: anchor,
      ),
    );
  }

  /// The facade's one translation seam: runs [body] under the platform
  /// call guard, then turns a resolved [ShareSendResult.failure] into the
  /// kernel [Err] path — the facade owns the [ShareSenderPort] directly,
  /// so this is its single port boundary.
  ///
  /// A thrown sender error is normalized through the repo taxonomy
  /// ([normalizeIntentsError]) and rethrown as an [AppFailure], which the
  /// guard passes through unchanged; without that the core guard would map
  /// a `PlatformException` to `platform_channel_error` instead of the
  /// intents-specific code (zuraffa_core#362). An aborting-context
  /// exception is rethrown untouched so the guard still maps it to its
  /// typed abort failure.
  Future<Result<ShareSendResult, AppFailure>> _send(
    ZfaContext context,
    Future<ShareSendResult> Function() body,
  ) {
    return _guard
        .run(() async {
          try {
            return await body();
          } on ZfaContextAbortedException {
            rethrow;
          } catch (error, stackTrace) {
            throw normalizeIntentsError(error, stackTrace);
          }
        }, context: context)
        .then(requireSharePresented);
  }
}
