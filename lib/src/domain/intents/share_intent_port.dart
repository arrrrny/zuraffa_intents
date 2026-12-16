import 'package:zuraffa_core/runtime.dart';

import '../entities/shared_media/shared_media.dart';

/// The incoming-share seam: one interface between the app and whatever
/// delivers share intents (the native plugin side on a device, the
/// pure-Dart [InMemoryShareIntentAdapter] in tests and dev).
///
/// The datasource pattern applied to share receiving — apps consume
/// [SharedMedia] through this contract and stay oblivious to how the
/// platform hands the data over (spec 001: reimplements the
/// `zikzak_share_handler` plugin contract).
///
/// Every call is a typed boundary: it takes the caller's [ZfaContext] and
/// answers a kernel [Result] instead of throwing, so cancellation and
/// deadlines ride the context and a platform error arrives as an
/// [AppFailure] (zuraffa_core#362). The live stream stays a stream; the
/// platform layer above it owns cancellation.
abstract class ShareIntentPort {
  /// Returns the initially stored shared media for single time use on
  /// app boot. Use [sharedMediaStream] to receive shares while the app
  /// is active. Reads are repeatable until [resetInitialSharedMedia]
  /// clears the store — the explicit anti-duplicate-handling reset the
  /// plugin API provides.
  Future<Result<SharedMedia?, AppFailure>> getInitialSharedMedia(
    ZfaContext context,
  );

  /// Records a sent message so the share menu can suggest
  /// recipients/conversations to share to. The plugin's argument
  /// mapping is preserved: [conversationName] surfaces on the wire
  /// carrier as `speakableGroupName`, [conversationImageFilePath] as
  /// `imageFilePath`.
  Future<Result<void, AppFailure>> recordSentMessage({
    required String conversationIdentifier,
    required String conversationName,
    String? conversationImageFilePath,
    String? serviceName,
    required ZfaContext context,
  });

  /// Resets the initial shared media to null to prevent duplicate
  /// handling. Idempotent.
  Future<Result<void, AppFailure>> resetInitialSharedMedia(ZfaContext context);

  /// Stream that can be listened to for shared media when the app is
  /// already running. Broadcast: every listener receives every share
  /// emitted after it subscribed; pre-subscription events are not
  /// replayed.
  Stream<SharedMedia> get sharedMediaStream;
}
