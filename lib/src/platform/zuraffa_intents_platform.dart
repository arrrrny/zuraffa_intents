import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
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
///
/// The default lives in a [ZfaPlatformPortRegistry] instead of a hand-rolled
/// mutable global (zuraffa_core#362): one typed slot, a lazy factory, and the
/// lifecycle operations ([reset] for tests, [dispose] for good) every
/// consumer needs. It is also a [PlatformInterface], so `instance =` verifies
/// the assigned value carries this package's token before it is registered.
abstract class ZuraffaIntentsPlatform extends PlatformInterface
    implements IntentsPort, ZfaPlatformPort {
  ZuraffaIntentsPlatform() : super(token: _token);

  static final Object _token = Object();

  static final ZfaPlatformPortRegistry<ZuraffaIntentsPlatform> _platform =
      ZfaPlatformPortRegistry<ZuraffaIntentsPlatform>(
        MethodChannelZuraffaIntentsPlatform.new,
      );

  /// The registered platform, lazily the method-channel driver.
  static ZuraffaIntentsPlatform get instance => _platform.port;

  /// Replaces the registered platform (tests, alternate adapters).
  ///
  /// Throws an [AssertionError] when [value] did not go through this
  /// package's [ZuraffaIntentsPlatform] constructor (the token check).
  static set instance(ZuraffaIntentsPlatform value) {
    PlatformInterface.verifyToken(value, _token);
    _platform.register(value);
  }

  /// Forgets the registered platform so the next read mints a fresh one.
  static Future<void> reset() => _platform.resetForTesting();
}

/// The method-channel platform: the real native share pipeline on the
/// inbound side and the `share_plus` surface on the outbound side, behind
/// the typed port.
///
/// This is the v8 seam over the spec-001/002/1205 drivers: the existing
/// [MethodChannelShareIntentPort] and [SharePlusShareSenderPort] keep owning
/// the wire, and this class owns the boundary policy around them —
/// [ZfaContext] cancellation on the outbound calls and the live stream,
/// [Result] returns, and the normalization of a raw channel error into the
/// closed [AppFailure] vocabulary. The inbound driver guards its own calls
/// (zuraffa_core#362), so its typed results pass through unchanged.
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

  /// Releases whatever this platform holds.
  ///
  /// The platform itself owns no long-lived resource: each watched stream is
  /// owned by the subscription the caller holds (and cancelled through it),
  /// and the drivers are stateless per call. The method is the
  /// [ZfaPlatformPort] contract the registry's reset path calls.
  @override
  Future<void> dispose() async {}

  /// The boundary policy for one thrown platform error: the closed
  /// [AppFailure] vocabulary, shared by the outbound [Result] methods and the
  /// live stream so no raw channel error reaches a caller.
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
    if (!_supported) return Err<T, AppFailure>(IntentsFailure.unsupportedPlatform());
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

  /// The platform-level pre-flight for an inbound call: a context that is
  /// already done answers its abort failure without touching the driver.
  /// The driver guards the call itself (pre-, in- and post-flight); this only
  /// keeps the platform's own contract true for any driver.
  Future<Result<T, AppFailure>> _inboundCall<T>(
    ZfaContext context,
    Future<Result<T, AppFailure>> Function() call,
  ) async {
    final abort = context.abortFailure;
    if (abort != null) return Err<T, AppFailure>(abort);
    if (!_supported) return Err<T, AppFailure>(IntentsFailure.unsupportedPlatform());
    try {
      return await call();
    } catch (error, stackTrace) {
      return Err<T, AppFailure>(_normalize(error, stackTrace));
    }
  }

  @override
  Future<Result<SharedMedia?, AppFailure>> getInitialSharedMedia(
    ZfaContext context,
  ) => _inboundCall<SharedMedia?>(
    context,
    () => _inbound.getInitialSharedMedia(context),
  );

  @override
  Future<Result<void, AppFailure>> resetInitialSharedMedia(
    ZfaContext context,
  ) => _inboundCall<void>(
    context,
    () => _inbound.resetInitialSharedMedia(context),
  );

  @override
  Future<Result<void, AppFailure>> recordSentMessage({
    required String conversationIdentifier,
    required String conversationName,
    String? conversationImageFilePath,
    String? serviceName,
    required ZfaContext context,
  }) {
    return _inboundCall<void>(
      context,
      () => _inbound.recordSentMessage(
        conversationIdentifier: conversationIdentifier,
        conversationName: conversationName,
        conversationImageFilePath: conversationImageFilePath,
        serviceName: serviceName,
        context: context,
      ),
    );
  }

  @override
  Stream<SharedMedia> watchSharedMedia(ZfaContext context) {
    final abort = context.abortFailure;
    if (abort != null) return Stream<SharedMedia>.error(abort);
    if (!_supported) {
      return Stream<SharedMedia>.error(IntentsFailure.unsupportedPlatform());
    }
    return _cancellable(context, _inbound.sharedMediaStream);
  }

  @override
  Future<Result<ShareSendResult, AppFailure>> shareText({
    required String text,
    String? subject,
    Rect? anchor,
    required ZfaContext context,
  }) {
    if (!_supported) {
      return Future<Result<ShareSendResult, AppFailure>>.value(
        Err<ShareSendResult, AppFailure>(IntentsFailure.unsupportedPlatform()),
      );
    }
    return _guard<ShareSendResult>(
      context,
      () => _outbound.shareText(text: text, subject: subject, anchor: anchor),
    ).then(requireSharePresented);
  }

  @override
  Future<Result<ShareSendResult, AppFailure>> shareFiles({
    required List<String> files,
    String? subject,
    Map<String, String>? mimeHints,
    Rect? anchor,
    required ZfaContext context,
  }) {
    if (!_supported) {
      return Future<Result<ShareSendResult, AppFailure>>.value(
        Err<ShareSendResult, AppFailure>(IntentsFailure.unsupportedPlatform()),
      );
    }
    return _guard<ShareSendResult>(
      context,
      () => _outbound.shareFiles(
        files: files,
        subject: subject,
        mimeHints: mimeHints,
        anchor: anchor,
      ),
    ).then(requireSharePresented);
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
