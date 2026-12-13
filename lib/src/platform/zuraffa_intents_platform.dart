import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';
import 'package:zuraffa_core/runtime.dart';

import '../domain/entities/shared_media/shared_media.dart';
import '../domain/intents/intents_port.dart';
import '../domain/intents/share_intent_port.dart';
import '../domain/outbound/share_sender_port.dart';
import 'method_channel/method_channel_share_intent_port.dart';
import 'share_plus/share_plus_share_sender_port.dart';

/// The platform family of the intents seam.
///
/// It is the typed [IntentsPort] plus the process-wide default instance a
/// plugin host registers. The default is the method-channel driver; tests
/// and alternate platforms set [instance] (and [reset] it in teardown).
abstract class ZuraffaIntentsPlatform implements IntentsPort {
  ZuraffaIntentsPlatform();

  static ZuraffaIntentsPlatform? _instance;

  /// The registered platform, lazily the method-channel driver.
  static ZuraffaIntentsPlatform get instance =>
      _instance ??= MethodChannelZuraffaIntentsPlatform();

  /// Replaces the registered platform (tests, alternate adapters).
  static set instance(ZuraffaIntentsPlatform value) => _instance = value;

  /// Forgets the registered platform so the next read mints a fresh one.
  static void reset() => _instance = null;
}

/// The method-channel platform: the real native share pipeline on the
/// inbound side and the `share_plus` surface on the outbound side, behind
/// the typed port.
///
/// This is the v8 seam over the spec-001/002/1205 drivers: the existing
/// [MethodChannelShareIntentPort] and [SharePlusShareSenderPort] keep owning
/// the wire, and this class owns the boundary policy instead of them —
/// [ZfaContext] cancellation, [Result] returns, and the normalization of a
/// raw channel error into the closed [AppFailure] vocabulary.
final class MethodChannelZuraffaIntentsPlatform extends ZuraffaIntentsPlatform {
  MethodChannelZuraffaIntentsPlatform({
    BinaryMessenger? binaryMessenger,
    ShareIntentPort? inbound,
    ShareSenderPort? outbound,
    bool Function()? isAppleLikeUriPath,
    bool? supported,
  }) : _inbound =
           inbound ??
           MethodChannelShareIntentPort(
             binaryMessenger: binaryMessenger,
             isAppleLikeUriPath: isAppleLikeUriPath,
           ),
       _outbound = outbound ?? SharePlusShareSenderPort(),
       _supported =
           supported ??
           (!kIsWeb &&
               (defaultTargetPlatform == TargetPlatform.android ||
                   defaultTargetPlatform == TargetPlatform.iOS ||
                   defaultTargetPlatform == TargetPlatform.macOS));

  final ShareIntentPort _inbound;
  final ShareSenderPort _outbound;
  final bool _supported;

  @override
  bool get isSupported => _supported;

  /// The boundary policy for one thrown platform error: the closed
  /// [AppFailure] vocabulary, shared by the [Result] methods and the live
  /// stream so no raw channel error reaches a caller.
  static AppFailure _normalize(Object error, [StackTrace? stackTrace]) {
    if (error is AppFailure) return error;
    if (error is MissingPluginException) {
      return IntentsFailure.unsupportedPlatform('$error');
    }
    if (error is PlatformException) {
      if (error.code == 'channel-error') {
        return IntentsFailure.channelError(
          error.message ?? 'Unable to establish connection on channel.',
        );
      }
      return AppFailure.unexpected(
        code: error.code,
        message: error.message ?? error.code,
      );
    }
    if (error is TypeError || error is FormatException || error is RangeError) {
      return IntentsFailure.malformedPayload('$error');
    }
    return AppFailure.from(error, stackTrace ?? StackTrace.current);
  }

  Future<Result<T, AppFailure>> _guard<T>(
    ZfaContext context,
    Future<T> Function() body,
  ) async {
    final before = context.abortFailure;
    if (before != null) return Err<T, AppFailure>(before);
    try {
      final value = await body();
      final after = context.abortFailure;
      if (after != null) return Err<T, AppFailure>(after);
      return Ok<T, AppFailure>(value);
    } on ZfaContextAbortedException catch (aborted) {
      return Err<T, AppFailure>(aborted.failure);
    } catch (error, stackTrace) {
      return Err<T, AppFailure>(_normalize(error, stackTrace));
    }
  }

  @override
  Future<Result<SharedMedia?, AppFailure>> getInitialSharedMedia(
    ZfaContext context,
  ) => _guard<SharedMedia?>(context, _inbound.getInitialSharedMedia);

  @override
  Future<Result<void, AppFailure>> resetInitialSharedMedia(
    ZfaContext context,
  ) => _guard<void>(context, _inbound.resetInitialSharedMedia);

  @override
  Future<Result<void, AppFailure>> recordSentMessage({
    required String conversationIdentifier,
    required String conversationName,
    String? conversationImageFilePath,
    String? serviceName,
    required ZfaContext context,
  }) {
    return _guard<void>(
      context,
      () => _inbound.recordSentMessage(
        conversationIdentifier: conversationIdentifier,
        conversationName: conversationName,
        conversationImageFilePath: conversationImageFilePath,
        serviceName: serviceName,
      ),
    );
  }

  @override
  Stream<SharedMedia> watchSharedMedia(ZfaContext context) {
    return _cancellable(context, _inbound.sharedMediaStream);
  }

  @override
  Future<Result<ShareSendResult, AppFailure>> shareText({
    required String text,
    String? subject,
    Rect? anchor,
    required ZfaContext context,
  }) {
    return _guard<ShareSendResult>(
      context,
      () => _outbound.shareText(text: text, subject: subject, anchor: anchor),
    ).then(_requirePresented);
  }

  @override
  Future<Result<ShareSendResult, AppFailure>> shareFiles({
    required List<String> files,
    String? subject,
    Map<String, String>? mimeHints,
    Rect? anchor,
    required ZfaContext context,
  }) {
    return _guard<ShareSendResult>(
      context,
      () => _outbound.shareFiles(
        files: files,
        subject: subject,
        mimeHints: mimeHints,
        anchor: anchor,
      ),
    ).then(_requirePresented);
  }

  /// The port's [ShareSendResult.failure] is an error in the [Result]
  /// vocabulary: the share surface was not presented.
  static Result<ShareSendResult, AppFailure> _requirePresented(
    Result<ShareSendResult, AppFailure> result,
  ) {
    return switch (result) {
      Ok<ShareSendResult, AppFailure>(:final value) =>
        value == ShareSendResult.success
            ? result
            : Err<ShareSendResult, AppFailure>(
                IntentsFailure.channelError(
                  'The native share surface could not be presented.',
                ),
              ),
      Err<ShareSendResult, AppFailure>() => result,
    };
  }

  /// Wraps [source] so a cancelled [context] ends the stream with the typed
  /// cancellation failure and detaches from the source.
  Stream<SharedMedia> _cancellable(
    ZfaContext context,
    Stream<SharedMedia> source,
  ) {
    final abort = context.abortFailure;
    if (abort != null) return Stream<SharedMedia>.error(abort);
    late final StreamController<SharedMedia> controller;
    StreamSubscription<SharedMedia>? subscription;
    var closed = false;
    void finish([Object? error]) {
      if (closed) return;
      closed = true;
      if (error != null) controller.addError(error);
      unawaited(subscription?.cancel());
      unawaited(controller.close());
    }

    controller = StreamController<SharedMedia>(
      onListen: () {
        subscription = source.listen(
          (media) {
            final failure = context.abortFailure;
            if (failure != null) {
              finish(failure);
            } else {
              controller.add(media);
            }
          },
          onError: (Object error, StackTrace stackTrace) {
            if (closed) return;
            controller.addError(_normalize(error, stackTrace), stackTrace);
          },
          onDone: finish,
        );
        unawaited(
          context.cancellation.onCancel.then((_) {
            finish(
              AppFailure.cancelled(
                message:
                    context.cancellation.reason?.toString() ??
                    'Share subscription cancelled',
              ),
            );
          }),
        );
      },
      onCancel: () {
        closed = true;
        return subscription?.cancel();
      },
    );
    return controller.stream;
  }
}
