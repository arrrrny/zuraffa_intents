import 'dart:async';

import 'package:flutter/services.dart';
import 'package:zuraffa_core/runtime.dart';

import '../../domain/entities/shared_media/shared_media.dart';
import '../../domain/intents/intents_port.dart';
import '../../domain/intents/share_intent_port.dart';
import '../wire/share_intents_wire.dart';
import '../intents_error_normalizer.dart';

/// The platform driver for [ShareIntentPort] — the method-channel
/// implementation that talks to the ported native plugins (Android/iOS/
/// macOS native; desktop stubs; web registration).
///
/// This is the real replacement for the source plugin's
/// `MethodChannelShareHandler`: the three Pigeon `BasicMessageChannel`s
/// with result/error/channel-error semantics, and the
/// `sharedMediaStream` [EventChannel] behind a lazy-singleton stream —
/// the `_sharedMediaStream ??=` contract, driver edition.
///
/// Every call is a typed boundary (zuraffa_core#362): the invocation runs
/// under [ZfaPlatformCallGuard], so the caller's [ZfaContext] is checked
/// before and after the channel round-trip and nothing is ever thrown
/// across it. The wire shapes the seam knows how to name keep the seam's
/// own [IntentsFailureCodes] taxonomy; anything unexpected leaves through
/// the kernel's [ZfaPlatformFailureMapper].
class MethodChannelShareIntentPort implements ShareIntentPort {
  MethodChannelShareIntentPort({this.binaryMessenger, this.isAppleLikeUriPath});

  /// The messenger the API channels ride (null → the default messenger).
  /// Scopes to the pigeon `BasicMessageChannel`s and the `EventChannel` alike
  /// (Flutter's `EventChannel` accepts a `BinaryMessenger`).
  final BinaryMessenger? binaryMessenger;

  /// Overrides the apple-like attachment-path predicate (tests, custom
  /// platform routing). Null → [defaultIsAppleLikeUriPath].
  final bool Function()? isAppleLikeUriPath;

  static const ShareIntentsApiCodec _codec = ShareIntentsApiCodec();

  /// The one guarded invocation seam every channel call runs under.
  static const ZfaPlatformCallGuard _guard = ZfaPlatformCallGuard();

  /// The API is Pigeon-shaped: each operation owns a `BasicMessageChannel`
  /// whose replies are `{result: …}` / `{error: {code, message, details}}`
  /// envelopes; a null reply means the channel could not be established.
  Future<Map<Object?, Object?>?> _send(
    String channelName,
    Object? message,
  ) async {
    final channel = BasicMessageChannel<Object?>(
      channelName,
      _codec,
      binaryMessenger: binaryMessenger,
    );
    return await channel.send(message) as Map<Object?, Object?>?;
  }

  /// The canonical failure for a channel that answered nothing.
  AppFailure _channelError() =>
      IntentsFailure.channelError('Unable to establish connection on channel.');

  /// The typed failure for an `{error: …}` reply: the native code stays the
  /// failure's code, and the native details (when present) stay in its
  /// message so nothing the platform said is lost.
  AppFailure _wireError(Map<Object?, Object?> reply) {
    final error = reply['error']! as Map<Object?, Object?>;
    final code = error['code']! as String;
    final message = error['message'] as String?;
    final details = error['details'];
    return AppFailure.unexpected(
      code: code,
      message: details == null
          ? (message ?? code)
          : '${message ?? code} ($details)',
    );
  }

  /// Rejects a null reply (no channel) or an `{error: …}` envelope.
  void _ensureSuccess(Map<Object?, Object?>? reply) {
    if (reply == null) throw _channelError();
    if (reply['error'] != null) throw _wireError(reply);
  }

  /// Runs [body] under the guard, naming the wire shapes this seam owns.
  Future<Result<T, AppFailure>> _guarded<T>(
    ZfaContext context,
    Future<T> Function() body,
  ) {
    return _guard.run<T>(() async {
      try {
        return await body();
      } on MissingPluginException catch (error) {
        throw IntentsFailure.unsupportedPlatform('$error');
      } on TypeError catch (error) {
        throw IntentsFailure.malformedPayload('$error');
      } on RangeError catch (error) {
        throw IntentsFailure.malformedPayload('$error');
      } on FormatException catch (error) {
        throw IntentsFailure.malformedPayload('$error');
      } on PlatformException catch (error, stackTrace) {
        throw normalizeIntentsError(error, stackTrace);
      }
    }, context: context);
  }

  @override
  Future<Result<SharedMedia?, AppFailure>> getInitialSharedMedia(
    ZfaContext context,
  ) {
    return _guarded<SharedMedia?>(context, () async {
      final reply = await _send(kGetInitialSharedMediaChannel, null);
      if (reply == null) throw _channelError();
      if (reply['error'] != null) throw _wireError(reply);
      final result = reply['result'];
      if (result == null) return null;
      if (result is SharedMedia) return result;
      return decodeSharedMedia(result, isAppleLikeUriPath: isAppleLikeUriPath);
    });
  }

  @override
  Future<Result<void, AppFailure>> recordSentMessage({
    required String conversationIdentifier,
    required String conversationName,
    String? conversationImageFilePath,
    String? serviceName,
    required ZfaContext context,
  }) {
    // The spec-001 argument mapping into the wire carrier — the pigeon
    // native handlers cast argument 0, so the single-element entity
    // envelope is mandatory.
    final media = SharedMedia.fromTrusted(
      conversationIdentifier: conversationIdentifier,
      speakableGroupName: conversationName,
      serviceName: serviceName,
      imageFilePath: conversationImageFilePath,
    );
    return _guarded<void>(context, () async {
      final reply = await _send(kRecordSentMessageChannel, <Object?>[media]);
      _ensureSuccess(reply);
    });
  }

  @override
  Future<Result<void, AppFailure>> resetInitialSharedMedia(ZfaContext context) {
    return _guarded<void>(context, () async {
      final reply = await _send(kResetInitialSharedMediaChannel, null);
      _ensureSuccess(reply);
    });
  }

  Stream<SharedMedia>? _sharedMediaStream;

  @override
  Stream<SharedMedia> get sharedMediaStream {
    return _sharedMediaStream ??=
        EventChannel(
          kSharedMediaStreamChannel,
          const StandardMethodCodec(),
          binaryMessenger,
        ).receiveBroadcastStream().map<SharedMedia>((event) {
          try {
            return decodeSharedMedia(
              event,
              isAppleLikeUriPath: isAppleLikeUriPath,
            );
          } catch (error, stackTrace) {
            throw normalizeIntentsError(error, stackTrace);
          }
        });
  }
}
