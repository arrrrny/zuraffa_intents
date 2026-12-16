import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_core/runtime.dart';
import 'package:zuraffa_intents/testing.dart';
import 'package:zuraffa_intents/zuraffa_intents.dart';

/// A scripted legacy inbound port: the platform side of the seam without a
/// channel, so the v8 boundary policy can be exercised in pure Dart.
final class _ScriptedInbound implements ShareIntentPort {
  _ScriptedInbound({this.failure, SharedMedia? initial})
    : _initial = initial ?? ShareFixtures.incomingText();

  final AppFailure? failure;
  SharedMedia? _initial;
  final StreamController<SharedMedia> controller =
      StreamController<SharedMedia>.broadcast();

  int reads = 0;
  int resets = 0;

  @override
  Future<Result<SharedMedia?, AppFailure>> getInitialSharedMedia(
    ZfaContext context,
  ) async {
    reads++;
    final scripted = failure;
    if (scripted != null) return Err<SharedMedia?, AppFailure>(scripted);
    return Ok<SharedMedia?, AppFailure>(_initial);
  }

  @override
  Future<Result<void, AppFailure>> resetInitialSharedMedia(
    ZfaContext context,
  ) async {
    resets++;
    _initial = null;
    return const Ok<void, AppFailure>(null);
  }

  @override
  Future<Result<void, AppFailure>> recordSentMessage({
    required String conversationIdentifier,
    required String conversationName,
    String? conversationImageFilePath,
    String? serviceName,
    required ZfaContext context,
  }) async {
    final scripted = failure;
    if (scripted != null) return Err<void, AppFailure>(scripted);
    return const Ok<void, AppFailure>(null);
  }

  @override
  Stream<SharedMedia> get sharedMediaStream => controller.stream;
}

/// The outbound driver as a no-op recorder.
final class _RecordingOutbound implements ShareSenderPort {
  final List<String> texts = <String>[];

  @override
  Future<ShareSendResult> shareText({
    required String text,
    String? subject,
    Rect? anchor,
  }) async {
    texts.add(text);
    return ShareSendResult.success;
  }

  @override
  Future<ShareSendResult> shareFiles({
    required List<String> files,
    String? subject,
    Map<String, String>? mimeHints,
    Rect? anchor,
  }) async {
    return ShareSendResult.success;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('cold start', () {
    test('the initial share is read through the UseCase boundary, '
        'repeatably until reset', () async {
      final port = MockIntentsPort();
      final gateway = ShareCommandGateway(port);
      final context = ZfaContext.root();

      final first = await gateway.submit(
        ShareFixtures.receiveInitial(),
        context,
      );
      final second = await gateway.submit(
        ShareFixtures.receiveInitial(),
        context,
      );
      expect(first, isA<Ok<ShareCommandOutcome, AppFailure>>());
      expect(
        (first as Ok<ShareCommandOutcome, AppFailure>).value,
        isA<ShareCommandMedia>(),
      );
      expect(
        ((second as Ok<ShareCommandOutcome, AppFailure>).value
                as ShareCommandMedia)
            .media,
        ShareFixtures.incomingText(),
        reason: 'repeat reads return the identical payload until reset',
      );

      final reset = await gateway.submit(ShareFixtures.resetInitial(), context);
      expect(reset, isA<Ok<ShareCommandOutcome, AppFailure>>());
      expect(port.resetCount, 1);
    });

    test(
      'a duplicate delivery after reset is suppressed, not re-delivered',
      () async {
        final port = MockIntentsPort();
        final context = ZfaContext.root();

        await port.getInitialSharedMedia(context);
        await port.resetInitialSharedMedia(context);
        final second = await port.getInitialSharedMedia(context);

        expect(second.valueOrNull, isNull);
        expect(port.suppressedDuplicates, 1);
      },
    );
  });

  group('warm start', () {
    test('live shares arrive on the typed stream', () async {
      final port = MockIntentsPort();
      final gateway = ShareCommandGateway(port);
      final outcome = await gateway.submit(
        ShareFixtures.watch(),
        ZfaContext.root(),
      );
      final shares =
          (outcome as Ok<ShareCommandOutcome, AppFailure>).value
              as ShareCommandShares;

      final received = await shares.shares.take(2).toList();
      expect(received, ShareFixtures.liveShares());
    });

    test('seeded live shares are not replayed to a later subscriber', () async {
      final port = MockIntentsPort();
      final first = await port
          .watchSharedMedia(ZfaContext.root())
          .take(2)
          .toList();
      expect(first, ShareFixtures.liveShares());

      final later = <SharedMedia>[];
      final subscription = port
          .watchSharedMedia(ZfaContext.root())
          .listen(later.add);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await subscription.cancel();

      expect(later, isEmpty);
    });
  });

  group('typed inbound boundary', () {
    test(
      'the inbound driver\'s typed failure passes through unchanged',
      () async {
        final scripted = IntentsFailure.malformedPayload('bad wire map');
        final platform = MethodChannelZuraffaIntentsPlatform(
          inbound: _ScriptedInbound(failure: scripted),
          outbound: _RecordingOutbound(),
        );
        final result = await platform.getInitialSharedMedia(ZfaContext.root());

        expect(result.isErr, isTrue);
        expect(result.errorOrNull, same(scripted));
        expect(result.errorOrNull?.code, IntentsFailureCodes.malformedPayload);
      },
    );

    test('a channel error keeps the seam\'s channel code', () async {
      final scripted = IntentsFailure.channelError('no channel');
      final platform = MethodChannelZuraffaIntentsPlatform(
        inbound: _ScriptedInbound(failure: scripted),
        outbound: _RecordingOutbound(),
      );
      final result = await platform.getInitialSharedMedia(ZfaContext.root());

      expect(result.isErr, isTrue);
      expect(result.errorOrNull?.code, IntentsFailureCodes.channelError);
    });
  });

  group('cancellation', () {
    test('a cancelled context never reaches the platform', () async {
      final inbound = _ScriptedInbound();
      final platform = MethodChannelZuraffaIntentsPlatform(
        inbound: inbound,
        outbound: _RecordingOutbound(),
      );
      final context = ZfaContext.root();
      context.cancellation.cancel('user left');

      final result = await platform.getInitialSharedMedia(context);

      expect(result.isErr, isTrue);
      expect(result.errorOrNull, isA<AppFailure>());
      expect(result.errorOrNull?.message, contains('user left'));
      expect(inbound.reads, 0, reason: 'the port is not touched');
    });

    test('cancelling mid-flight ends the share stream with the typed '
        'failure and detaches', () async {
      final inbound = _ScriptedInbound();
      final platform = MethodChannelZuraffaIntentsPlatform(
        inbound: inbound,
        outbound: _RecordingOutbound(),
      );
      final context = ZfaContext.root();
      final events = <SharedMedia>[];
      final errors = <Object>[];
      final done = Completer<void>();

      final subscription = platform
          .watchSharedMedia(context)
          .listen(events.add, onError: errors.add, onDone: done.complete);
      inbound.controller.add(ShareFixtures.incomingText());
      await Future<void>.delayed(Duration.zero);
      context.cancellation.cancel('closed');
      await done.future.timeout(const Duration(seconds: 2));
      await subscription.cancel();

      expect(events, <SharedMedia>[ShareFixtures.incomingText()]);
      expect(errors, hasLength(1));
      expect(errors.single, isA<AppFailure>());
    });

    test(
      'a live-stream channel error is normalized, not forwarded raw',
      () async {
        final inbound = _ScriptedInbound();
        final platform = MethodChannelZuraffaIntentsPlatform(
          inbound: inbound,
          outbound: _RecordingOutbound(),
        );
        final errors = <Object>[];
        final subscription = platform
            .watchSharedMedia(ZfaContext.root())
            .listen((_) {}, onError: errors.add);

        inbound.controller.addError(
          PlatformException(code: 'channel-error', message: 'boom'),
        );
        await Future<void>.delayed(Duration.zero);
        await subscription.cancel();

        expect(errors, hasLength(1));
        expect(errors.single, isA<AppFailure>());
        expect(
          (errors.single as AppFailure).code,
          IntentsFailureCodes.channelError,
        );
      },
    );
  });

  group('unsupported platform', () {
    test('the port answers a typed unsupported-platform failure', () async {
      final port = MockIntentsPort(supported: false);
      final result = await port.getInitialSharedMedia(ZfaContext.root());

      expect(result.isErr, isTrue);
      expect(result.errorOrNull?.code, IntentsFailureCodes.unsupportedPlatform);
      expect(port.isSupported, isFalse);
    });

    test('a missing plugin is normalized to unsupported platform', () async {
      final platform = MethodChannelZuraffaIntentsPlatform(
        inbound: _ScriptedInbound(
          failure: IntentsFailure.unsupportedPlatform('no impl'),
        ),
        outbound: _RecordingOutbound(),
      );
      final result = await platform.getInitialSharedMedia(ZfaContext.root());

      expect(result.isErr, isTrue);
      expect(result.errorOrNull?.code, IntentsFailureCodes.unsupportedPlatform);
    });
  });

  group('mock scenario policy', () {
    test('every MockScenarioPolicy answers its documented shape', () async {
      final context = ZfaContext.root();
      for (final policy in MockScenarioPolicy.values) {
        final port = MockIntentsPort(policy: policy);
        final result = await port.getInitialSharedMedia(context);
        switch (policy) {
          case MockScenarioPolicy.happyPath:
            expect(result.valueOrNull, ShareFixtures.incomingText());
          case MockScenarioPolicy.empty:
            expect(result.valueOrNull, isNull);
          case MockScenarioPolicy.failure:
            expect(result.errorOrNull, isA<AppFailure>());
          case MockScenarioPolicy.timeout:
            expect(result.errorOrNull?.code, 'mock.timeout');
          case MockScenarioPolicy.cancelled:
            expect(result.errorOrNull?.code, 'mock.cancelled');
        }
      }
    });

    test('fixtures are deterministic', () {
      expect(ShareFixtures.incomingText(), ShareFixtures.incomingText());
      expect(ShareFixtures.incomingImage(), ShareFixtures.incomingImage());
      expect(ShareFixtures.liveShares(), ShareFixtures.liveShares());
    });
  });

  group('UI projection', () {
    test('serializes display-safe shape and excludes private payload data', () {
      final media = SharedMedia.fromTrusted(
        attachments: <SharedAttachment>[
          SharedAttachment.fromTrusted(
            path: '/private/scan.png',
            type: SharedAttachmentType.image,
          ),
        ],
        content: 'private-text',
        conversationIdentifier: 'private-conversation',
        senderIdentifier: 'private-sender',
        speakableGroupName: 'Private Group',
        imageFilePath: '/private/avatar.png',
        serviceName: 'PrivateService',
        subject: 'private-subject',
      );
      final projection = ShareUiProjection.incoming(media);
      final json = projection.toJson();
      final encoded = json.toString();

      expect(json['attachmentCount'], 1);
      expect(json['attachmentKinds'], <String>['image']);
      expect(json['hasText'], isTrue);
      expect(json['hasSubject'], isTrue);
      for (final secret in <String>[
        'private-text',
        '/private/scan.png',
        'private-conversation',
        'private-sender',
        'Private Group',
        '/private/avatar.png',
        'PrivateService',
        'private-subject',
      ]) {
        expect(encoded, isNot(contains(secret)), reason: secret);
      }
    });
  });

  group('module lifecycle', () {
    test('start exposes one use-case set over the injected port; stop is '
        'idempotent', () async {
      final port = MockIntentsPort();
      final module = IntentsModule(port: port);
      expect(module.id, 'zuraffa_intents');

      final started = await module.start(ZfaContext.root());
      expect(started.isOk, isTrue);
      expect(module.isStarted, isTrue);
      expect(identical(module.useCases, module.useCases), isTrue);
      expect(identical(module.useCases!.port, port), isTrue);

      await module.stop();
      await module.stop();
      expect(module.isStarted, isFalse);
      expect(module.useCases, isNull);
    });

    test('a cancelled context refuses to start', () async {
      final module = IntentsModule(port: MockIntentsPort());
      final context = ZfaContext.root();
      context.cancellation.cancel('stop');

      final started = await module.start(context);

      expect(started.isErr, isTrue);
      expect(module.isStarted, isFalse);
    });
  });
}
