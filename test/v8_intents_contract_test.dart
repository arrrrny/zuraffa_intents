import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_core/runtime.dart';
import 'package:zuraffa_intents/testing.dart';
import 'package:zuraffa_intents/zuraffa_intents.dart';

/// A scripted legacy inbound port: the platform side of the seam without a
/// channel, so the v8 boundary policy can be exercised in pure Dart.
final class _ScriptedInbound implements ShareIntentPort {
  _ScriptedInbound({this.failure, this.thrown, SharedMedia? initial})
    : _initial = initial ?? ShareFixtures.incomingText();

  final AppFailure? failure;

  /// When non-null, the read throws it instead of answering.
  final Object? thrown;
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
    final scriptedThrow = thrown;
    if (scriptedThrow != null) throw scriptedThrow;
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

/// An outbound port that answers a resolved [ShareSendResult.failure]
/// — the port contract, leaving the kernel [Err] translation to the
/// consumer that owns the boundary.
final class _FailingOutbound implements ShareSenderPort {
  @override
  Future<ShareSendResult> shareText({
    required String text,
    String? subject,
    Rect? anchor,
  }) async => ShareSendResult.failure;

  @override
  Future<ShareSendResult> shareFiles({
    required List<String> files,
    String? subject,
    Map<String, String>? mimeHints,
    Rect? anchor,
  }) async => ShareSendResult.failure;
}

/// An intents port whose send answers a scripted [ShareSendResult] as a
/// resolved value (the port contract), leaving every other member unused.
final class _ScriptedSendPort implements IntentsPort {
  _ScriptedSendPort(this.sendResult);

  final ShareSendResult sendResult;

  @override
  Future<Result<ShareSendResult, AppFailure>> shareText({
    required String text,
    String? subject,
    Rect? anchor,
    required ZfaContext context,
  }) async => Ok<ShareSendResult, AppFailure>(sendResult);

  @override
  Future<Result<ShareSendResult, AppFailure>> shareFiles({
    required List<String> files,
    String? subject,
    Map<String, String>? mimeHints,
    Rect? anchor,
    required ZfaContext context,
  }) async => Ok<ShareSendResult, AppFailure>(sendResult);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not scripted');
}

/// A platform whose [dispose] is observable, to pin that the module never
/// disposes a port it re-registers on restart.
final class _DisposablePlatform extends ZuraffaIntentsPlatform {
  bool disposed = false;

  @override
  Future<void> dispose() async {
    disposed = true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not scripted');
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

    test('a throwing inbound port is normalized at the platform boundary, '
        'never escaping as a raw exception', () async {
      final platform = MethodChannelZuraffaIntentsPlatform(
        inbound: _ScriptedInbound(thrown: StateError('driver blew up')),
        outbound: _RecordingOutbound(),
      );
      final result = await platform.getInitialSharedMedia(ZfaContext.root());

      expect(result.isErr, isTrue);
      expect(result.errorOrNull, isA<AppFailure>());
    });
  });

  group('outbound not-presented contract', () {
    test('a resolved send failure is the Err path of the command '
        'gateway, and a presented send stays an acknowledged Ok', () async {
      final failure = await ShareCommandGateway(
        _ScriptedSendPort(ShareSendResult.failure),
      ).submit(ShareFixtures.outgoingText(), ZfaContext.root());
      expect(failure.isErr, isTrue);
      expect(failure.errorOrNull?.code, IntentsFailureCodes.channelError);

      final success = await ShareCommandGateway(
        _ScriptedSendPort(ShareSendResult.success),
      ).submit(ShareFixtures.outgoingText(), ZfaContext.root());
      expect(success.isOk, isTrue);
      expect(success.valueOrNull, isA<ShareCommandAcknowledged>());
    });

    test('every send path over a failure-answering port answers '
        'Err(channelError)', () async {
      final ctx = ZfaContext.root();
      final failingPort = _ScriptedSendPort(ShareSendResult.failure);

      final useCaseText = await IntentsUseCases(failingPort)
          .sendText(text: 'x', context: ctx);
      expect(useCaseText.isErr, isTrue);
      expect(useCaseText.errorOrNull?.code, IntentsFailureCodes.channelError);

      final useCaseFiles = await IntentsUseCases(failingPort)
          .sendFiles(files: ['a'], context: ctx);
      expect(useCaseFiles.isErr, isTrue);
      expect(useCaseFiles.errorOrNull?.code, IntentsFailureCodes.channelError);

      final gateway = await ShareCommandGateway(failingPort)
          .submit(ShareFixtures.outgoingText(), ctx);
      expect(gateway.isErr, isTrue);
      expect(gateway.errorOrNull?.code, IntentsFailureCodes.channelError);

      final platform = MethodChannelZuraffaIntentsPlatform(
        outbound: _FailingOutbound(),
      );
      final platformText = await platform.shareText(text: 'x', context: ctx);
      expect(platformText.isErr, isTrue);
      expect(platformText.errorOrNull?.code, IntentsFailureCodes.channelError);

      final platformFiles = await platform.shareFiles(
        files: ['a'],
        context: ctx,
      );
      expect(platformFiles.isErr, isTrue);
      expect(platformFiles.errorOrNull?.code, IntentsFailureCodes.channelError);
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
      final before = context.cancellation.cancelListenerCount;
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
      await Future<void>.delayed(Duration.zero);

      expect(events, <SharedMedia>[ShareFixtures.incomingText()]);
      expect(errors, hasLength(1));
      expect(errors.single, isA<AppFailure>());
      expect(
        context.cancellation.cancelListenerCount,
        before,
        reason: 'the kernel-fired path detaches its listener',
      );
    });

    test(
      'a cancelled subscription detaches its cancellation listener',
      () async {
        final context = ZfaContext.root();
        final platform = MethodChannelZuraffaIntentsPlatform(
          inbound: _ScriptedInbound(),
          outbound: _RecordingOutbound(),
        );
        final before = context.cancellation.cancelListenerCount;
        final subscription = platform.watchSharedMedia(context).listen((_) {});
        await Future<void>.delayed(Duration.zero);
        expect(
          context.cancellation.cancelListenerCount,
          before + 1,
          reason:
              'the live stream registers a detachable cancellation listener',
        );
        await subscription.cancel();
        expect(
          context.cancellation.cancelListenerCount,
          before,
          reason: 'cancelling the subscription detaches the listener',
        );
      },
    );

    test('a completed stream detaches its cancellation listener', () async {
      final inbound = _ScriptedInbound();
      final context = ZfaContext.root();
      final platform = MethodChannelZuraffaIntentsPlatform(
        inbound: inbound,
        outbound: _RecordingOutbound(),
      );
      final before = context.cancellation.cancelListenerCount;
      final done = Completer<void>();
      final subscription = platform
          .watchSharedMedia(context)
          .listen((_) {}, onDone: done.complete);
      await Future<void>.delayed(Duration.zero);
      expect(
        context.cancellation.cancelListenerCount,
        before + 1,
        reason: 'the live stream registers a detachable cancellation listener',
      );

      inbound.controller.close();
      await done.future.timeout(const Duration(seconds: 2));
      await Future<void>.delayed(Duration.zero);
      expect(
        context.cancellation.cancelListenerCount,
        before,
        reason: 'finishing the stream detaches the listener',
      );
      await subscription.cancel();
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

  group('cancelled gateway submit', () {
    test('submit returns Err for every command on a cancelled context, '
        'including WatchSharesCommand, and never touches the port', () async {
      final port = MockIntentsPort();
      final gateway = ShareCommandGateway(port);
      final context = ZfaContext.root();
      context.cancellation.cancel('user left');

      final commands = <ShareCommand>[
        ShareFixtures.receiveInitial(),
        ShareFixtures.resetInitial(),
        ShareFixtures.watch(),
        ShareFixtures.outgoingText(),
        ShareFixtures.outgoingFiles(),
        RecordSentMessageCommand(
          commandId: 'cmd-record',
          conversationIdentifier: 'c',
          conversationName: 'n',
        ),
      ];
      for (final command in commands) {
        final result = await gateway.submit(command, context);
        expect(result.isErr, isTrue, reason: command.runtimeType.toString());
        expect(result.errorOrNull?.message, contains('user left'));
      }
      expect(port.resetCount, 0);
      expect(port.sendRecords.isEmpty, isTrue);
      expect(
        port.sentMessageRecords.isEmpty,
        isTrue,
        reason: 'recordSentMessage was never called either',
      );
    });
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

    test('an unsupported platform answers the typed failure on the outbound '
        'path without touching the sender', () async {
      final outbound = _RecordingOutbound();
      final platform = MethodChannelZuraffaIntentsPlatform(
        supported: false,
        outbound: outbound,
      );
      expect(platform.isSupported, isFalse);

      expect(
        (await platform.shareText(
          text: 'x',
          context: ZfaContext.root(),
        )).errorOrNull?.code,
        IntentsFailureCodes.unsupportedPlatform,
      );
      expect(
        (await platform.shareFiles(
          files: ['a'],
          context: ZfaContext.root(),
        )).errorOrNull?.code,
        IntentsFailureCodes.unsupportedPlatform,
      );
      expect(outbound.texts, isEmpty);
    });
  });

  group('unsupported platform host', () {
    test('every inbound operation short-circuits with unsupportedPlatform '
        'without touching the inbound driver', () async {
      final inbound = _ScriptedInbound();
      final platform = MethodChannelZuraffaIntentsPlatform(
        inbound: inbound,
        outbound: _RecordingOutbound(),
        supported: false,
      );
      final context = ZfaContext.root();

      final initial = await platform.getInitialSharedMedia(context);
      expect(initial.isErr, isTrue);
      expect(
        initial.errorOrNull!.code,
        IntentsFailureCodes.unsupportedPlatform,
      );

      final reset = await platform.resetInitialSharedMedia(context);
      expect(reset.isErr, isTrue);
      expect(reset.errorOrNull!.code, IntentsFailureCodes.unsupportedPlatform);

      final recorded = await platform.recordSentMessage(
        conversationIdentifier: 'conv-1',
        conversationName: 'Conversation 1',
        context: context,
      );
      expect(recorded.isErr, isTrue);
      expect(
        recorded.errorOrNull!.code,
        IntentsFailureCodes.unsupportedPlatform,
      );

      expect(inbound.reads, 0, reason: 'the inbound driver is not touched');
      expect(inbound.resets, 0, reason: 'the inbound driver is not touched');
    });

    test('watchSharedMedia errors with unsupportedPlatform without touching '
        'the inbound driver', () async {
      final inbound = _ScriptedInbound();
      final platform = MethodChannelZuraffaIntentsPlatform(
        inbound: inbound,
        outbound: _RecordingOutbound(),
        supported: false,
      );
      final context = ZfaContext.root();

      await expectLater(
        platform.watchSharedMedia(context).timeout(const Duration(seconds: 5)),
        emitsError(
          isA<AppFailure>().having(
            (f) => f.code,
            'code',
            IntentsFailureCodes.unsupportedPlatform,
          ),
        ),
      );

      expect(inbound.reads, 0, reason: 'the inbound driver is not touched');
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

    test(
      'an explicitly null initial share stays absent while live shares emit',
      () async {
        final context = ZfaContext.root();
        final port = MockIntentsPort(initial: null);
        expect((await port.getInitialSharedMedia(context)).valueOrNull, isNull);
        final live = await port.watchSharedMedia(context).take(2).toList();
        expect(live, ShareFixtures.liveShares());

        final defaulted = MockIntentsPort();
        expect(
          (await defaulted.getInitialSharedMedia(context)).valueOrNull,
          ShareFixtures.incomingText(),
          reason: 'omitting initial keeps the deterministic default fixture',
        );
      },
    );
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
      final projection = incomingShareUiProjection(media);
      final json = projection.toWire();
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

    test('a stopped module never disposes the port it re-registers on '
        'restart', () async {
      final port = _DisposablePlatform();
      final module = IntentsModule(port: port);
      await module.start(ZfaContext.root());
      expect(identical(ZuraffaIntentsPlatform.instance, port), isTrue);

      await module.stop();
      expect(
        port.disposed,
        isFalse,
        reason: 'stop keeps the port start() will register again',
      );

      final restarted = await module.start(ZfaContext.root());
      expect(restarted.isOk, isTrue);
      expect(identical(module.useCases!.port, port), isTrue);

      await module.stop();
      await ZuraffaIntentsPlatform.reset();
      expect(port.disposed, isTrue);
    });

    test('an owned port stays coherent across stop/start', () async {
      final module = IntentsModule();
      await module.start(ZfaContext.root());
      final owned = module.port;
      expect(identical(ZuraffaIntentsPlatform.instance, owned), isTrue);
      await module.stop();
      expect(identical(ZuraffaIntentsPlatform.instance, module.port), isTrue);
      expect(
        identical(module.port, owned),
        isFalse,
        reason: 'stop released the owned port and minted one replacement',
      );
      await module.start(ZfaContext.root());
      expect(identical(ZuraffaIntentsPlatform.instance, module.port), isTrue);
      await module.stop();
      await ZuraffaIntentsPlatform.reset();
    });
  });
}
