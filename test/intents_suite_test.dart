import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_core/runtime.dart';
import 'package:zuraffa_intents/testing.dart';
import 'package:zuraffa_intents/zuraffa_intents.dart';

/// Spec `001-intents-port` — the pure-Dart reimplementation of the
/// `zikzak_share_handler` plugin contract: the attachment vocabulary,
/// the SharedAttachment/SharedMedia entity contracts with JSON
/// round-trips, the initial-share lifecycle, the recordSentMessage
/// argument mapping, broadcast stream semantics, and the service facade
/// with its composition root. Written test-first; the implementation
/// lands in the green phase (tasks 4.x).

/// A hand-rolled scripted port: records recordSentMessage arguments and
/// answers a scripted failure when asked. No mocking library.
class ScriptedShareIntentPort implements ShareIntentPort {
  final List<Map<String, Object?>> recordedArgs = [];
  final StreamController<SharedMedia> _controller =
      StreamController<SharedMedia>.broadcast();

  /// The memoized stream — the port contract (FR-008) requires a stable
  /// per-port stream instance, so a valid fake must honor it too
  /// (StreamController.stream returns a new view on every access).
  late final Stream<SharedMedia> _stream = _controller.stream;

  /// When non-null, port reads answer this failure unchanged.
  AppFailure? error;

  @override
  Future<Result<SharedMedia?, AppFailure>> getInitialSharedMedia(
    ZfaContext context,
  ) async {
    final scripted = error;
    if (scripted != null) return Err<SharedMedia?, AppFailure>(scripted);
    return const Ok<SharedMedia?, AppFailure>(null);
  }

  @override
  Future<Result<void, AppFailure>> recordSentMessage({
    required String conversationIdentifier,
    required String conversationName,
    String? conversationImageFilePath,
    String? serviceName,
    required ZfaContext context,
  }) async {
    recordedArgs.add(<String, Object?>{
      'conversationIdentifier': conversationIdentifier,
      'conversationName': conversationName,
      'conversationImageFilePath': conversationImageFilePath,
      'serviceName': serviceName,
    });
    return const Ok<void, AppFailure>(null);
  }

  @override
  Future<Result<void, AppFailure>> resetInitialSharedMedia(
    ZfaContext context,
  ) async {
    final scripted = error;
    if (scripted != null) return Err<void, AppFailure>(scripted);
    return const Ok<void, AppFailure>(null);
  }

  @override
  Stream<SharedMedia> get sharedMediaStream => _stream;
}

/// A port that throws from every inbound method — the adversarial edge the
/// U18 mask did not cover (it scripts a port that *answers* `Err`). The
/// facade must normalize the throw into an [AppFailure] instead of leaking
/// the raw exception through the typed boundary.
class _ThrowingPort implements ShareIntentPort {
  @override
  Future<Result<SharedMedia?, AppFailure>> getInitialSharedMedia(
    ZfaContext context,
  ) async => throw StateError('driver blew up');

  @override
  Future<Result<void, AppFailure>> recordSentMessage({
    required String conversationIdentifier,
    required String conversationName,
    String? conversationImageFilePath,
    String? serviceName,
    required ZfaContext context,
  }) async => throw StateError('driver blew up');

  @override
  Future<Result<void, AppFailure>> resetInitialSharedMedia(
    ZfaContext context,
  ) async => throw StateError('driver blew up');

  @override
  Stream<SharedMedia> get sharedMediaStream => const Stream.empty();
}

SharedMedia _fullMedia() => SharedMedia.fromTrusted(
  attachments: [
    SharedAttachment.fromTrusted(
      path: '/tmp/pic.jpg',
      type: SharedAttachmentType.image,
    ),
    SharedAttachment.fromTrusted(
      path: '/tmp/clip.mp4',
      type: SharedAttachmentType.video,
    ),
  ],
  recipientIdentifiers: const ['r-1', null, 'r-3'],
  conversationIdentifier: 'conv-42',
  content: 'Look at this',
  speakableGroupName: 'Design Crew',
  serviceName: 'Messages',
  senderIdentifier: 'sender-7',
  imageFilePath: '/tmp/sender.png',
  subject: 'Vacation',
);

void main() {
  group('SharedAttachmentType vocabulary (FR-001)', () {
    test('U1: the attachment vocabulary is exactly image/video/audio/file '
        'in declaration order with stable wire indices', () {
      expect(SharedAttachmentType.values.map((t) => t.name).toList(), [
        'image',
        'video',
        'audio',
        'file',
      ]);
      expect(SharedAttachmentType.values.map((t) => t.index).toList(), [
        0,
        1,
        2,
        3,
      ]);
    });
  });

  group('SharedAttachment entity (FR-002, FR-003)', () {
    test('U2: copyWith replaces only the given field', () {
      final attachment = SharedAttachment.fromTrusted(
        path: '/tmp/pic.jpg',
        type: SharedAttachmentType.image,
      );

      final retyped = attachment.copyWith(type: SharedAttachmentType.video);
      expect(retyped.path, '/tmp/pic.jpg');
      expect(retyped.type, SharedAttachmentType.video);

      final moved = attachment.copyWith(path: '/tmp/clip.mp4');
      expect(moved.path, '/tmp/clip.mp4');
      expect(moved.type, SharedAttachmentType.image);
    });

    test('U3: equality is field-based — same path+type equal with matching '
        'hashCode; different path or type unequal', () {
      final a = SharedAttachment.fromTrusted(
        path: '/tmp/pic.jpg',
        type: SharedAttachmentType.image,
      );
      final b = SharedAttachment.fromTrusted(
        path: '/tmp/pic.jpg',
        type: SharedAttachmentType.image,
      );

      expect(a, equals(b));
      expect(a.hashCode, b.hashCode);
      expect(
        a,
        isNot(
          equals(
            SharedAttachment.fromTrusted(
              path: '/tmp/other.jpg',
              type: SharedAttachmentType.image,
            ),
          ),
        ),
      );
      expect(
        a,
        isNot(
          equals(
            SharedAttachment.fromTrusted(
              path: '/tmp/pic.jpg',
              type: SharedAttachmentType.file,
            ),
          ),
        ),
      );
    });

    test('U4: toJson → fromJson round-trips path and type exactly', () {
      final attachment = SharedAttachment.fromTrusted(
        path: '/tmp/voice.m4a',
        type: SharedAttachmentType.audio,
      );

      final decoded = SharedAttachment.fromJson(attachment.toJson())
          .getOrThrow();

      expect(decoded.path, '/tmp/voice.m4a');
      expect(decoded.type, SharedAttachmentType.audio);
    });
  });

  group('SharedMedia entity (FR-004, FR-005)', () {
    test('U5: a fully-populated media round-trips preserving all nine '
        'fields incl. nested attachments and a null recipient element', () {
      final media = _fullMedia();

      final decoded = SharedMedia.fromJson(media.toJson()).getOrThrow();

      expect(decoded.conversationIdentifier, 'conv-42');
      expect(decoded.content, 'Look at this');
      expect(decoded.speakableGroupName, 'Design Crew');
      expect(decoded.serviceName, 'Messages');
      expect(decoded.senderIdentifier, 'sender-7');
      expect(decoded.imageFilePath, '/tmp/sender.png');
      expect(decoded.subject, 'Vacation');
      expect(decoded.recipientIdentifiers, ['r-1', null, 'r-3']);
      expect(decoded.attachments, hasLength(2));
      expect(decoded.attachments![0].path, '/tmp/pic.jpg');
      expect(decoded.attachments![0].type, SharedAttachmentType.image);
      expect(decoded.attachments![1].path, '/tmp/clip.mp4');
      expect(decoded.attachments![1].type, SharedAttachmentType.video);
    });

    test('U6: a minimal media round-trips equivalently and its JSON omits '
        'the absent fields', () {
      final media = SharedMedia.fromTrusted();

      final json = media.toJson();
      expect(json.containsKey('attachments'), isFalse);
      expect(json.containsKey('content'), isFalse);
      expect(json.containsKey('subject'), isFalse);

      final decoded = SharedMedia.fromJson(json).getOrThrow();
      expect(decoded.attachments, isNull);
      expect(decoded.recipientIdentifiers, isNull);
      expect(decoded.conversationIdentifier, isNull);
      expect(decoded.content, isNull);
      expect(decoded.speakableGroupName, isNull);
      expect(decoded.serviceName, isNull);
      expect(decoded.senderIdentifier, isNull);
      expect(decoded.imageFilePath, isNull);
      expect(decoded.subject, isNull);
    });

    test('U7: copyWith replaces the attachments list wholesale and '
        'preserves untouched fields', () {
      final media = _fullMedia();

      final replaced = media.copyWith(
        attachments: [
          SharedAttachment.fromTrusted(
            path: '/tmp/report.pdf',
            type: SharedAttachmentType.file,
          ),
        ],
      );

      expect(replaced.attachments, hasLength(1));
      expect(replaced.attachments![0].path, '/tmp/report.pdf');
      expect(replaced.attachments![0].type, SharedAttachmentType.file);
      expect(replaced.content, 'Look at this');
      expect(replaced.subject, 'Vacation');
      expect(replaced.conversationIdentifier, 'conv-42');
      expect(replaced.speakableGroupName, 'Design Crew');
    });

    test('U8: scalar-field equality is field-based with consistent '
        'hashCode', () {
      final a = SharedMedia.fromTrusted(
        content: 'hello',
        subject: 's',
        conversationIdentifier: 'c',
      );
      final b = SharedMedia.fromTrusted(
        content: 'hello',
        subject: 's',
        conversationIdentifier: 'c',
      );

      expect(a, equals(b));
      expect(a.hashCode, b.hashCode);
      expect(
        a,
        isNot(
          equals(
            SharedMedia.fromTrusted(
              content: 'hello',
              subject: 's',
              conversationIdentifier: 'other',
            ),
          ),
        ),
      );
    });
  });

  group('InMemoryShareIntentAdapter initial-share lifecycle (FR-006)', () {
    test('U9: a fresh adapter reports null initial media', () async {
      final adapter = InMemoryShareIntentAdapter();

      expect(
        (await adapter.getInitialSharedMedia(ZfaContext.root())).valueOrNull,
        isNull,
      );
    });

    test('U10: a stored initial share is served verbatim and repeatably '
        'across reads until reset', () async {
      final adapter = InMemoryShareIntentAdapter();
      final share = SharedMedia.fromTrusted(
        content: 'boot share',
        attachments: [
          SharedAttachment.fromTrusted(
            path: '/tmp/a.png',
            type: SharedAttachmentType.image,
          ),
        ],
      );
      adapter.storeInitial(share);

      final context = ZfaContext.root();
      final first = await adapter.getInitialSharedMedia(context);
      final second = await adapter.getInitialSharedMedia(context);

      expect(identical(first.valueOrNull, second.valueOrNull), isTrue);
      expect(first.valueOrNull!.content, 'boot share');
      expect(first.valueOrNull!.attachments![0].path, '/tmp/a.png');
    });

    test('U11: reset clears the stored share and is idempotent', () async {
      final adapter = InMemoryShareIntentAdapter();
      adapter.storeInitial(SharedMedia.fromTrusted(content: 'once'));

      final context = ZfaContext.root();
      await adapter.resetInitialSharedMedia(context);
      expect(
        (await adapter.getInitialSharedMedia(context)).valueOrNull,
        isNull,
      );

      await adapter.resetInitialSharedMedia(context);
      expect(
        (await adapter.getInitialSharedMedia(context)).valueOrNull,
        isNull,
      );
    });
  });

  group('InMemoryShareIntentAdapter sent-message records (FR-007)', () {
    test('U12: recordSentMessage maps named arguments into the wire '
        'fields', () async {
      final adapter = InMemoryShareIntentAdapter();

      await adapter.recordSentMessage(
        conversationIdentifier: 'conv-9',
        conversationName: 'Mom',
        conversationImageFilePath: '/tmp/mom.png',
        serviceName: 'WhatsApp',
        context: ZfaContext.root(),
      );

      final record = adapter.sentMessageRecords.single;
      expect(record.conversationIdentifier, 'conv-9');
      expect(record.speakableGroupName, 'Mom');
      expect(record.imageFilePath, '/tmp/mom.png');
      expect(record.serviceName, 'WhatsApp');
    });

    test('U13: records accumulate one per call in call order; omitted '
        'optionals record as null', () async {
      final adapter = InMemoryShareIntentAdapter();

      final context = ZfaContext.root();
      await adapter.recordSentMessage(
        conversationIdentifier: 'conv-1',
        conversationName: 'Mom',
        context: context,
      );
      await adapter.recordSentMessage(
        conversationIdentifier: 'conv-2',
        conversationName: 'Dad',
        serviceName: 'Telegram',
        context: context,
      );

      expect(adapter.sentMessageRecords, hasLength(2));
      expect(adapter.sentMessageRecords[0].speakableGroupName, 'Mom');
      expect(adapter.sentMessageRecords[0].serviceName, isNull);
      expect(adapter.sentMessageRecords[0].imageFilePath, isNull);
      expect(adapter.sentMessageRecords[1].speakableGroupName, 'Dad');
      expect(adapter.sentMessageRecords[1].serviceName, 'Telegram');
    });
  });

  group('InMemoryShareIntentAdapter sharedMediaStream (FR-008)', () {
    test('U14: the stream is broadcast — two listeners each receive the '
        'emitted share', () async {
      final adapter = InMemoryShareIntentAdapter();

      final both = Future.wait<SharedMedia>([
        adapter.sharedMediaStream.first,
        adapter.sharedMediaStream.first,
      ]);
      await Future<void>.delayed(Duration.zero);

      adapter.emit(SharedMedia.fromTrusted(content: 'live share'));

      final received = await both;
      expect(received, hasLength(2));
      expect(received.every((m) => m.content == 'live share'), isTrue);
    });

    test('U15: repeated access yields the identical stream instance '
        '(lazy singleton)', () {
      final adapter = InMemoryShareIntentAdapter();

      expect(
        identical(adapter.sharedMediaStream, adapter.sharedMediaStream),
        isTrue,
      );
    });

    test('U16: a late subscriber does not receive pre-subscription '
        'emissions', () async {
      final adapter = InMemoryShareIntentAdapter();

      final earlyReceived = <SharedMedia>[];
      final earlySub = adapter.sharedMediaStream.listen(earlyReceived.add);
      await Future<void>.delayed(Duration.zero);
      adapter.emit(SharedMedia.fromTrusted(content: 'early'));
      await Future<void>.delayed(Duration.zero);

      final lateReceived = <SharedMedia>[];
      final lateSub = adapter.sharedMediaStream.listen(lateReceived.add);
      await Future<void>.delayed(Duration.zero);
      adapter.emit(SharedMedia.fromTrusted(content: 'late'));
      await Future<void>.delayed(Duration.zero);

      expect(earlyReceived.map((m) => m.content).toList(), ['early', 'late']);
      expect(lateReceived.map((m) => m.content).toList(), ['late']);

      await earlySub.cancel();
      await lateSub.cancel();
    });
  });

  group('ShareIntentService facade (FR-009)', () {
    test('U17: the service defaults to the in-memory adapter and '
        'delegates the initial-media lifecycle', () async {
      final service = ShareIntentService();

      expect(service.port, isA<InMemoryShareIntentAdapter>());
      final context = ZfaContext.root();
      expect(
        (await service.getInitialSharedMedia(context)).valueOrNull,
        isNull,
      );

      (service.port as InMemoryShareIntentAdapter).storeInitial(
        SharedMedia.fromTrusted(content: 'boot'),
      );
      expect(
        (await service.getInitialSharedMedia(context)).valueOrNull!.content,
        'boot',
      );

      await service.resetInitialSharedMedia(context);
      expect(
        (await service.getInitialSharedMedia(context)).valueOrNull,
        isNull,
      );
    });

    test('U18: recordSentMessage arguments pass through verbatim and a '
        'port-thrown error surfaces unmodified', () async {
      final port = ScriptedShareIntentPort();
      final service = ShareIntentService(port: port);

      await service.recordSentMessage(
        conversationIdentifier: 'c-1',
        conversationName: 'n-1',
        conversationImageFilePath: 'i-1',
        serviceName: 's-1',
        context: ZfaContext.root(),
      );

      expect(port.recordedArgs, hasLength(1));
      expect(port.recordedArgs.single['conversationIdentifier'], 'c-1');
      expect(port.recordedArgs.single['conversationName'], 'n-1');
      expect(port.recordedArgs.single['conversationImageFilePath'], 'i-1');
      expect(port.recordedArgs.single['serviceName'], 's-1');

      final boom = AppFailure.unexpected(
        code: 'transport',
        message: 'transport dead',
      );
      port.error = boom;
      final surfaced = await service.getInitialSharedMedia(ZfaContext.root());
      expect(surfaced.errorOrNull, same(boom));
    });

    test('U19: the service re-exposes the port stream identically and the '
        'composition root registers a lazy singleton', () async {
      final port = ScriptedShareIntentPort();
      final service = ShareIntentService(port: port);

      expect(
        identical(service.sharedMediaStream, port.sharedMediaStream),
        isTrue,
      );

      final module = IntentsModule(port: MockIntentsPort());
      final started = await module.start(ZfaContext.root());
      expect(started.isOk, isTrue, reason: 'the module starts');
      expect(module.isStarted, isTrue);
      final resolved = module.useCases!;
      expect(
        identical(resolved, module.useCases),
        isTrue,
        reason: 'the use-case set is a stable singleton',
      );
      expect(
        identical(resolved.port, module.port),
        isTrue,
        reason: 'the use cases run over the injected port',
      );
      await module.stop();
      expect(module.isStarted, isFalse, reason: 'stop is idempotent');
    });

    test('U20: a throwing port is normalized to Err on every inbound '
        'method', () async {
      final service = ShareIntentService(port: _ThrowingPort());
      final ctx = ZfaContext.root();

      final initial = await service.getInitialSharedMedia(ctx);
      expect(initial.isErr, isTrue);
      expect(initial.errorOrNull, isA<AppFailure>());

      final recorded = await service.recordSentMessage(
        conversationIdentifier: 'c',
        conversationName: 'n',
        context: ctx,
      );
      expect(recorded.isErr, isTrue);
      expect(recorded.errorOrNull, isA<AppFailure>());

      final reset = await service.resetInitialSharedMedia(ctx);
      expect(reset.isErr, isTrue);
      expect(reset.errorOrNull, isA<AppFailure>());
    });
  });
}
