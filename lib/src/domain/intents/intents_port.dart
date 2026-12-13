import 'dart:ui' show Rect;

import 'package:zuraffa_core/runtime.dart';

import '../entities/shared_media/shared_media.dart';
import '../outbound/share_sender_port.dart';

/// Stable machine-readable codes the intents seam attaches to typed
/// failures. They are the contract a caller branches on; the message is
/// for humans.
abstract final class IntentsFailureCodes {
  /// The host platform has no share-intent implementation.
  static const String unsupportedPlatform = 'intents.unsupported_platform';

  /// The platform handed over a payload the wire codec rejected.
  static const String malformedPayload = 'intents.malformed_payload';

  /// The platform channel could not be established.
  static const String channelError = 'intents.channel_error';

  /// A boot-time share was read again after it was already handled.
  static const String duplicateDelivery = 'intents.duplicate_delivery';
}

/// Builds the typed failures of the intents seam.
///
/// [AppFailure] is the kernel's closed vocabulary, so a seam-specific
/// condition is a kernel variant carrying a stable [IntentsFailureCodes]
/// code rather than a new exception type of its own.
abstract final class IntentsFailure {
  /// The host platform cannot deliver share intents.
  static AppFailure unsupportedPlatform([String? platform]) {
    return AppFailure.policyDenied(
      code: IntentsFailureCodes.unsupportedPlatform,
      message: platform == null
          ? 'Share intents are not supported on this platform.'
          : 'Share intents are not supported on $platform.',
    );
  }

  /// A payload failed boundary validation.
  static AppFailure malformedPayload(String detail, {String path = '/'}) {
    return AppFailure.boundaryViolation(
      code: IntentsFailureCodes.malformedPayload,
      message: 'The share payload is malformed: $detail',
      violations: <FieldViolation>[
        FieldViolation(
          path: path,
          expected: 'a share payload the wire codec accepts',
          actual: detail,
        ),
      ],
    );
  }

  /// A channel-level failure (the platform answered with an error).
  static AppFailure channelError(String message, {String? code}) {
    return AppFailure.unexpected(
      code: code ?? IntentsFailureCodes.channelError,
      message: message,
    );
  }

  /// A duplicate delivery of an already-handled boot-time share.
  static AppFailure duplicateDelivery() {
    return AppFailure.conflict(
      code: IntentsFailureCodes.duplicateDelivery,
      message: 'The initial share was already delivered and handled.',
    );
  }
}

/// The typed platform-facing contract of the intents seam.
///
/// Every method takes a trailing [ZfaContext] and answers with a kernel
/// [Result] (or a [Stream]) instead of throwing: cancellation, deadlines and
/// budgets ride the context, and a platform error is normalized into the
/// closed [AppFailure] vocabulary. Implementations are the method-channel
/// driver, the platform adapters, and the deterministic mock.
abstract interface class IntentsPort {
  /// Whether this implementation can deliver shares at all.
  bool get isSupported;

  /// Reads the boot-time initial share exactly once per delivery.
  ///
  /// Repeat reads return the same media until [resetInitialSharedMedia];
  /// a read after the reset is the duplicate-delivery failure.
  Future<Result<SharedMedia?, AppFailure>> getInitialSharedMedia(
    ZfaContext context,
  );

  /// Clears the boot-time share so it is not handled twice. Idempotent.
  Future<Result<void, AppFailure>> resetInitialSharedMedia(ZfaContext context);

  /// Records a sent message so the OS share menu can suggest it.
  Future<Result<void, AppFailure>> recordSentMessage({
    required String conversationIdentifier,
    required String conversationName,
    String? conversationImageFilePath,
    String? serviceName,
    required ZfaContext context,
  });

  /// Live shares while the app runs. The stream stops with a typed error
  /// when [context] is cancelled.
  Stream<SharedMedia> watchSharedMedia(ZfaContext context);

  /// Presents the native share surface for text.
  Future<Result<ShareSendResult, AppFailure>> shareText({
    required String text,
    String? subject,
    Rect? anchor,
    required ZfaContext context,
  });

  /// Presents the native share surface for files.
  Future<Result<ShareSendResult, AppFailure>> shareFiles({
    required List<String> files,
    String? subject,
    Map<String, String>? mimeHints,
    Rect? anchor,
    required ZfaContext context,
  });
}
