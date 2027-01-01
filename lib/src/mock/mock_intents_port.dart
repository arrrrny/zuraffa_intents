import 'dart:async';
import 'dart:ui' show Rect;

import 'package:zuraffa_core/runtime.dart';
import 'package:zuraffa_core/testing.dart';

import '../data/outbound/in_memory_share_sender_adapter.dart';
import '../domain/entities/shared_media/shared_media.dart';
import '../domain/intents/intents_port.dart';
import '../domain/outbound/share_sender_port.dart';
import 'share_fixtures.dart';

/// The sentinel that distinguishes an omitted [initial] from an explicit
/// `initial: null`: omitting it seeds [ShareFixtures.incomingText], passing
/// null explicitly leaves the boot-time share absent while [liveShares] still
/// emit.
const Object _unsetInitial = Object();

/// The deterministic mock of [IntentsPort].
///
/// It plays the platform role in tests: [policy] selects the outcome shape
/// ([MockScenarioPolicy] from `package:zuraffa_core/testing.dart`), the
/// fixtures are the [ShareFixtures] literals, and every call is recorded so a
/// test can assert the exact traffic. It never touches a channel.
///
/// Omitting `initial` seeds [ShareFixtures.incomingText]; passing
/// `initial: null` explicitly leaves the boot-time share absent while
/// [liveShares] still emit.
final class MockIntentsPort implements IntentsPort {
  MockIntentsPort({
    this.policy = MockScenarioPolicy.happyPath,
    Object? initial = _unsetInitial,
    List<SharedMedia>? liveShares,
    this.supported = true,
  }) : _pending = identical(initial, _unsetInitial)
           ? ShareFixtures.incomingText()
           : initial as SharedMedia?,
       _live = List<SharedMedia>.of(liveShares ?? ShareFixtures.liveShares()) {
    _controller = StreamController<SharedMedia>.broadcast(
      onListen: () {
        // The real adapter is a non-replaying broadcast stream: the seeded
        // fixtures are emitted once, for the first listener, and never
        // replayed to a later subscriber.
        if (_replayed) return;
        _replayed = true;
        for (final share in _live) {
          _controller.add(share);
        }
      },
    );
  }

  /// The scenario the mock answers with.
  MockScenarioPolicy policy;

  /// Whether the mock claims platform support.
  final bool supported;

  SharedMedia? _pending;
  SharedMedia? _lastDelivered;
  bool _resetSinceDelivery = false;
  final List<SharedMedia> _live;
  bool _replayed = false;
  final List<SharedMedia> _sentMessageRecords = [];
  final List<ShareSendRecord> _sendRecords = [];
  late final StreamController<SharedMedia> _controller;

  /// How many boot-time reads were served.
  int initialReads = 0;

  /// How many resets were served.
  int resetCount = 0;

  /// How many post-reset reads were suppressed as duplicate deliveries.
  int suppressedDuplicates = 0;

  /// Everything recorded through [recordSentMessage], in call order.
  List<SharedMedia> get sentMessageRecords =>
      List<SharedMedia>.unmodifiable(_sentMessageRecords);

  /// Everything sent through [shareText] / [shareFiles], in call order.
  List<ShareSendRecord> get sendRecords =>
      List<ShareSendRecord>.unmodifiable(_sendRecords);

  /// Pushes one live share onto the warm-start stream.
  void emit(SharedMedia media) => _controller.add(media);

  /// Closes the warm-start stream.
  Future<void> close() => _controller.close();

  /// The typed failure [policy] selects, or null for the nominal policies.
  AppFailure? get _policyFailure => switch (policy) {
    MockScenarioPolicy.happyPath || MockScenarioPolicy.empty => null,
    MockScenarioPolicy.failure => AppFailure.unexpected(
      code: 'mock.failure',
      message: 'The mock was scripted to fail.',
    ),
    MockScenarioPolicy.timeout => AppFailure.timeout(
      code: 'mock.timeout',
      message: 'The mock was scripted to time out.',
    ),
    MockScenarioPolicy.cancelled => AppFailure.cancelled(
      code: 'mock.cancelled',
      message: 'The mock was scripted to be cancelled.',
    ),
  };

  Future<Result<T, AppFailure>> _answer<T>(
    ZfaContext context,
    T Function() body,
  ) async {
    final abort = context.abortFailure;
    if (abort != null) return Err<T, AppFailure>(abort);
    if (!supported) {
      return Err<T, AppFailure>(IntentsFailure.unsupportedPlatform());
    }
    final failure = _policyFailure;
    if (failure != null) return Err<T, AppFailure>(failure);
    return Ok<T, AppFailure>(body());
  }

  @override
  bool get isSupported => supported;

  @override
  Future<Result<SharedMedia?, AppFailure>> getInitialSharedMedia(
    ZfaContext context,
  ) {
    return _answer<SharedMedia?>(context, () {
      initialReads++;
      if (policy == MockScenarioPolicy.empty) return null;
      if (_pending != null) {
        _lastDelivered = _pending;
        return _pending;
      }
      if (_resetSinceDelivery) {
        // The boot share was already handled and reset: a second delivery of
        // the same payload is suppressed, never handed to the app again.
        _resetSinceDelivery = false;
        suppressedDuplicates++;
      }
      return null;
    });
  }

  @override
  Future<Result<void, AppFailure>> resetInitialSharedMedia(ZfaContext context) {
    return _answer<void>(context, () {
      resetCount++;
      _pending = null;
      _resetSinceDelivery = _lastDelivered != null;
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
    return _answer<void>(context, () {
      _sentMessageRecords.add(
        SharedMedia.fromTrusted(
          conversationIdentifier: conversationIdentifier,
          speakableGroupName: conversationName,
          serviceName: serviceName,
          imageFilePath: conversationImageFilePath,
        ),
      );
    });
  }

  @override
  Stream<SharedMedia> watchSharedMedia(ZfaContext context) {
    final abort = context.abortFailure;
    if (abort != null) return Stream<SharedMedia>.error(abort);
    if (!supported) {
      return Stream<SharedMedia>.error(IntentsFailure.unsupportedPlatform());
    }
    final failure = _policyFailure;
    if (failure != null) return Stream<SharedMedia>.error(failure);
    if (policy == MockScenarioPolicy.empty) {
      return const Stream<SharedMedia>.empty();
    }
    return _controller.stream;
  }

  @override
  Future<Result<ShareSendResult, AppFailure>> shareText({
    required String text,
    String? subject,
    Rect? anchor,
    required ZfaContext context,
  }) {
    return _answer<ShareSendResult>(context, () {
      _sendRecords.add(
        ShareSendRecord(text: text, subject: subject, anchor: anchor),
      );
      return ShareSendResult.success;
    });
  }

  @override
  Future<Result<ShareSendResult, AppFailure>> shareFiles({
    required List<String> files,
    String? subject,
    Map<String, String>? mimeHints,
    Rect? anchor,
    required ZfaContext context,
  }) {
    return _answer<ShareSendResult>(context, () {
      _sendRecords.add(
        ShareSendRecord(
          files: List<String>.unmodifiable(files),
          mimeHints: mimeHints == null
              ? const <String, String>{}
              : Map<String, String>.unmodifiable(mimeHints),
          subject: subject,
          anchor: anchor,
        ),
      );
      return ShareSendResult.success;
    });
  }
}
