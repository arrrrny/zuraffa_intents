// Self-verifying headless test covering REQ-01..REQ-12 from EXAMPLE_PLAN.md
// (all 59 primary symbols across zuraffa_intents.dart and testing.dart) offline.
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_intents/testing.dart';
import 'package:zuraffa_intents/zuraffa_intents.dart';

final class _FakeNav implements ZfaNavigationPort {
  final List<Uri> opened = <Uri>[];
  Result<void, AppFailure> answer = const Ok<void, AppFailure>(null);

  @override
  Future<Result<void, AppFailure>> openDeepLink(
    Uri uri, {
    required ZfaContext context,
  }) async {
    opened.add(uri);
    return answer;
  }

  @override
  Future<void> dispose() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final ctx = ZfaContext.root();

  test('REQ-01: Share entities & SharedAttachmentType archetypes', () {
    expect(SharedAttachmentType.values.length, 4);
    final attachments = [
      for (final type in SharedAttachmentType.values)
        SharedAttachment.fromTrusted(path: '/tmp/${type.name}.bin', type: type),
    ];
    final media = SharedMedia.fromTrusted(
      attachments: attachments,
      content: 'hello',
      conversationIdentifier: 'conv-1',
      imageFilePath: '/tmp/avatar.png',
      recipientIdentifiers: const ['r1', null, 'r2'],
      senderIdentifier: 's1',
      serviceName: 'chat',
      speakableGroupName: 'Team',
      subject: 'Subj',
    );
    expect(SharedMedia.fromJson(media.toJson()).valueOrNull, equals(media));
    expect(SharedMedia.fromWire(media.toWire()).valueOrNull, equals(media));

    final cleared = media.copyWith(
      content: null,
      subject: null,
      attachments: null,
    );
    expect(cleared.content, isNull);
    expect(cleared.subject, isNull);
    expect(cleared.attachments, isNull);

    final minimal = SharedMedia.fromTrusted();
    expect(SharedMedia.fromWire(minimal.toWire()).valueOrNull, equals(minimal));
    // Corrupt wire map probe.
    expect(SharedMedia.fromWire(const {'attachments': 123}).isOk, isFalse);

    // ignore: avoid_print
    print('[PASS] REQ-01: Share entities & SharedAttachmentType archetypes');
  });

  test('REQ-02: ShareCommand sealed union & ShareCommandWireCodecs', () {
    final commands = <ShareCommand>[
      ReceiveInitialShareCommand(commandId: 'c1'),
      ResetInitialShareCommand(commandId: 'c2'),
      WatchSharesCommand(commandId: 'c3'),
      RecordSentMessageCommand(
        commandId: 'c4',
        conversationIdentifier: 'conv-1',
        conversationName: 'Alice',
        conversationImageFilePath: '/tmp/a.png',
        serviceName: 'svc',
      ),
      ShareTextCommand(commandId: 'c5', text: 'hello', subject: 'greet'),
      ShareFilesCommand(
        commandId: 'c6',
        files: const ['/tmp/doc.pdf'],
        mimeHints: const {'/tmp/doc.pdf': 'application/pdf'},
        subject: 'doc',
      ),
    ];

    for (final cmd in commands) {
      final tag = switch (cmd) {
        ReceiveInitialShareCommand() => 'receive',
        ResetInitialShareCommand() => 'reset',
        WatchSharesCommand() => 'watch',
        RecordSentMessageCommand() => 'record',
        ShareTextCommand() => 'text',
        ShareFilesCommand() => 'files',
      };
      expect(tag, isNotEmpty);
      expect(cmd.intentDigest(), isNotEmpty);
      final encoded = cmd.toWire();
      final decoded = ShareCommand.fromWire(encoded);
      expect(decoded.valueOrNull, equals(cmd));
    }
    expect(ShareCommandWireCodecs.table, isNotNull);

    // ignore: avoid_print
    print('[PASS] REQ-02: ShareCommand sealed union & ShareCommandWireCodecs');
  });

  test('REQ-03: Failure vocabulary, ports & requireSharePresented', () {
    final chErr = IntentsFailure.channelError('boom');
    expect(chErr.code, IntentsFailureCodes.channelError);
    expect(IntentsFailure.channelError('x', code: 'custom').code, 'custom');
    expect(
      IntentsFailure.malformedPayload('bad').code,
      IntentsFailureCodes.malformedPayload,
    );
    expect(
      IntentsFailure.unsupportedPlatform().code,
      IntentsFailureCodes.unsupportedPlatform,
    );

    expect(
      requireSharePresented(const Ok(ShareSendResult.success)).isOk,
      isTrue,
    );
    expect(
      requireSharePresented(const Ok(ShareSendResult.failure)).isErr,
      isTrue,
    );
    expect(requireSharePresented(Err(chErr)).isErr, isTrue);

    // ignore: avoid_print
    print('[PASS] REQ-03: Failure vocabulary, ports & requireSharePresented');
  });

  test('REQ-04: In-memory inbound & outbound adapters', () async {
    final inbound = InMemoryShareIntentAdapter();
    final sample = ShareFixtures.incomingText();
    inbound.storeInitial(sample);
    expect((await inbound.getInitialSharedMedia(ctx)).valueOrNull, sample);
    expect((await inbound.getInitialSharedMedia(ctx)).valueOrNull, sample);
    expect((await inbound.resetInitialSharedMedia(ctx)).isOk, isTrue);
    expect((await inbound.getInitialSharedMedia(ctx)).valueOrNull, isNull);

    final received = <SharedMedia>[];
    final sub = inbound.sharedMediaStream.listen(received.add);
    inbound.emit(sample);
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();
    expect(received, [sample]);

    expect(
      (await inbound.recordSentMessage(
        context: ctx,
        conversationIdentifier: 'conv-1',
        conversationName: 'Alice',
        conversationImageFilePath: '/tmp/a.png',
        serviceName: 'chat',
      )).isOk,
      isTrue,
    );
    expect(inbound.sentMessageRecords.single.serviceName, 'chat');

    final sender = InMemoryShareSenderAdapter();
    expect(
      await sender.shareText(
        text: 'hi',
        subject: 'sub',
        anchor: const Rect.fromLTWH(0, 0, 10, 10),
      ),
      ShareSendResult.success,
    );
    expect(
      await sender.shareFiles(
        files: const ['/tmp/a.txt'],
        mimeHints: const {'/tmp/a.txt': 'text/plain'},
      ),
      ShareSendResult.success,
    );
    final List<ShareSendRecord> records = sender.records;
    expect(records.length, 2);

    // ignore: avoid_print
    print('[PASS] REQ-04: In-memory inbound & outbound adapters');
  });

  test(
    'REQ-05 & REQ-06: IntentsModule, IntentsUseCases & ShareCommandGateway',
    () async {
      final port = MockIntentsPort(initial: ShareFixtures.incomingText());
      final module = IntentsModule(port: port);
      expect(module.id, IntentsModule.moduleId);
      expect(module.isStarted, isFalse);

      expect((await module.start(ctx)).isOk, isTrue);
      expect(module.isStarted, isTrue);
      final IntentsUseCases useCases = module.useCases!;
      final ShareCommandGateway gateway = useCases.gateway;

      final r1 = await gateway.submit(ShareFixtures.receiveInitial(), ctx);
      expect(r1.valueOrNull, isA<ShareCommandMedia>());
      final r2 = await gateway.submit(ShareFixtures.resetInitial(), ctx);
      expect(r2.valueOrNull, isA<ShareCommandAcknowledged>());
      final r3 = await gateway.submit(ShareFixtures.watch(), ctx);
      expect(r3.valueOrNull, isA<ShareCommandShares>());
      final r4 = await gateway.submit(
        RecordSentMessageCommand(
          commandId: 'rec-1',
          conversationIdentifier: 'c1',
          conversationName: 'Alice',
        ),
        ctx,
      );
      expect(r4.valueOrNull, isA<ShareCommandAcknowledged>());
      final r5 = await gateway.submit(ShareFixtures.outgoingText(), ctx);
      expect(r5.valueOrNull, isA<ShareCommandAcknowledged>());
      final r6 = await gateway.submit(ShareFixtures.outgoingFiles(), ctx);
      expect(r6.valueOrNull, isA<ShareCommandAcknowledged>());

      // Direct use-case cancellation check.
      final cancelToken = CancellationToken()..cancel('stopped');
      final cancelledCtx = ZfaContext.root(cancellation: cancelToken);
      expect((await useCases.readInitialShare(cancelledCtx)).isErr, isTrue);
      expect((await useCases.resetInitialShare(cancelledCtx)).isErr, isTrue);
      expect(
        (await useCases.sendText(text: 'hi', context: cancelledCtx)).isErr,
        isTrue,
      );
      expect(
        (await useCases.sendFiles(
          files: const ['/tmp/doc.pdf'],
          context: cancelledCtx,
        )).isErr,
        isTrue,
      );

      await module.stop();
      expect(module.isStarted, isFalse);
      await port.close();

      // ignore: avoid_print
      print('[PASS] REQ-05: IntentsModule & IntentsUseCases');
      // ignore: avoid_print
      print('[PASS] REQ-06: Individual use cases & ShareCommandGateway');
    },
  );

  test('REQ-07: Cold-start deep-link ingress', () async {
    expect(
      defaultShareDeepLinkResolver(
        SharedMedia.fromTrusted(content: 'https://zuraffa.com/item/1'),
      ),
      Uri.parse('https://zuraffa.com/item/1'),
    );
    expect(
      defaultShareDeepLinkResolver(SharedMedia.fromTrusted(content: 'plain')),
      isNull,
    );
    expect(defaultShareDeepLinkResolver(SharedMedia.fromTrusted()), isNull);

    final nav = _FakeNav();
    final port = MockIntentsPort(
      initial: SharedMedia.fromTrusted(content: 'https://zuraffa.com/x'),
    );
    final ingress = ShareDeepLinkIngress(intents: port, navigation: nav);
    final handled = await ingress.handleColdStart(ctx);
    expect(handled.isOk, isTrue);
    expect(nav.opened, [Uri.parse('https://zuraffa.com/x')]);
    await port.close();

    // ignore: avoid_print
    print('[PASS] REQ-07: Cold-start deep-link ingress');
  });

  test('REQ-08: Privacy-safe UI projections', () {
    final sensitive = SharedMedia.fromTrusted(
      content: 'secret-body',
      subject: 'secret-subject',
      senderIdentifier: 'alice@secret.invalid',
      recipientIdentifiers: const ['bob@secret.invalid'],
      attachments: [
        SharedAttachment.fromTrusted(
          path: '/private/path/secret.pdf',
          type: SharedAttachmentType.file,
        ),
      ],
    );
    final inc = incomingShareUiProjection(sensitive);
    final out = outgoingShareUiProjection(sensitive);
    expect(inc.source, 'incoming');
    expect(out.source, 'outgoing');
    expect(inc.attachmentCount, 1);
    expect(inc.hasText && inc.hasSubject && inc.hasRecipients, isTrue);
    expect(ShareUiProjection.fromJson(inc.toJson()).valueOrNull, equals(inc));
    expect(ShareUiProjection.fromWire(out.toWire()).valueOrNull, equals(out));
    final encoded = inc.toJson().toString();
    expect(encoded.contains('secret-body'), isFalse);
    expect(encoded.contains('/private/path'), isFalse);
    expect(encoded.contains('alice@secret'), isFalse);

    final emptyProj = incomingShareUiProjection(SharedMedia.fromTrusted());
    expect(emptyProj.attachmentCount, 0);
    expect(emptyProj.attachmentKinds, isEmpty);

    // ignore: avoid_print
    print('[PASS] REQ-08: Privacy-safe UI projections');
  });

  test('REQ-09: Wire constants, codec & decodeSharedMedia quirk', () {
    expect(kSharedMediaStreamChannel, isNotEmpty);
    expect(kGetInitialSharedMediaChannel, isNotEmpty);
    expect(kRecordSentMessageChannel, isNotEmpty);
    expect(kResetInitialSharedMediaChannel, isNotEmpty);
    expect(kSharedAttachmentTag, 128);
    expect(kSharedMediaTag, 129);
    expect(kSharedMediaLegacyTag, 130);

    final codecAtt = SharedAttachment.fromTrusted(
      path: '/tmp/photo.png',
      type: SharedAttachmentType.image,
    );
    final codecMedia = SharedMedia.fromTrusted(
      attachments: [codecAtt],
      content: 'hi',
    );
    const codec = ShareIntentsApiCodec();
    final wb = WriteBuffer();
    codec.writeValue(wb, codecMedia);
    final rb = ReadBuffer(wb.done());
    final roundTripped = codec.readValue(rb) as SharedMedia;
    expect(roundTripped, equals(codecMedia));

    final att = SharedAttachment.fromTrusted(
      path: '/tmp/hello%20world.png',
      type: SharedAttachmentType.image,
    );
    final media = SharedMedia.fromTrusted(attachments: [att], content: 'hi');
    final attMap = sharedAttachmentWireMap(att);
    final mediaMap = sharedMediaWireMap(media);
    expect(attMap.containsKey('path'), isTrue);
    expect(mediaMap.keys.length, 9);

    final appleDecoded = decodeSharedMedia(
      mediaMap,
      isAppleLikeUriPath: () => true,
    );
    final androidDecoded = decodeSharedMedia(
      mediaMap,
      isAppleLikeUriPath: () => false,
    );
    expect(appleDecoded.attachments!.single.path, contains('hello world'));
    expect(androidDecoded.attachments!.single.path, contains('hello%20world'));
    expect(defaultIsAppleLikeUriPath(), isA<bool>());

    // ignore: avoid_print
    print('[PASS] REQ-09: Wire constants, codec & decodeSharedMedia quirk');
  });

  test('REQ-10: Platform drivers & ShareIntentService', () async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const initChannel = BasicMessageChannel<Object?>(
      kGetInitialSharedMediaChannel,
      ShareIntentsApiCodec(),
    );
    const resetChannel = BasicMessageChannel<Object?>(
      kResetInitialSharedMediaChannel,
      ShareIntentsApiCodec(),
    );
    const recordChannel = BasicMessageChannel<Object?>(
      kRecordSentMessageChannel,
      ShareIntentsApiCodec(),
    );
    messenger.setMockDecodedMessageHandler<Object?>(
      initChannel,
      (_) async => {'result': ShareFixtures.incomingText()},
    );
    messenger.setMockDecodedMessageHandler<Object?>(
      resetChannel,
      (_) async => const {'result': null},
    );
    messenger.setMockDecodedMessageHandler<Object?>(
      recordChannel,
      (_) async => const {'result': null},
    );
    addTearDown(() {
      messenger.setMockDecodedMessageHandler<Object?>(initChannel, null);
      messenger.setMockDecodedMessageHandler<Object?>(resetChannel, null);
      messenger.setMockDecodedMessageHandler<Object?>(recordChannel, null);
    });

    final mcPort = MethodChannelShareIntentPort(
      binaryMessenger: messenger,
      isAppleLikeUriPath: () => false,
    );
    final initRes = await mcPort.getInitialSharedMedia(ctx);
    expect(initRes.isOk, isTrue);

    final platform = MethodChannelZuraffaIntentsPlatform(
      supported: false,
      outbound: InMemoryShareSenderAdapter(),
    );
    expect(platform.isSupported, isFalse);
    messenger.setMockDecodedMessageHandler<Object?>(initChannel, null);
    expect((await platform.getInitialSharedMedia(ctx)).isErr, isTrue);
    ZuraffaIntentsPlatform.instance = platform;
    expect(identical(ZuraffaIntentsPlatform.instance, platform), isTrue);
    ZuraffaIntentsPlatform.reset();

    final service = ShareIntentService(
      port: InMemoryShareIntentAdapter(),
      senderPort: InMemoryShareSenderAdapter(),
    );
    expect((await service.getInitialSharedMedia(ctx)).isOk, isTrue);
    expect(
      ShareIntentService.platform(binaryMessenger: messenger),
      isA<ShareIntentService>(),
    );
    expect(SharePlusShareSenderPort(), isA<ShareSenderPort>());

    // ignore: avoid_print
    print('[PASS] REQ-10: Platform drivers & ShareIntentService');
  });

  test('REQ-11: testing.dart barrel & MockScenarioPolicy', () async {
    for (final policy in MockScenarioPolicy.values) {
      final mock = MockIntentsPort(
        initial: ShareFixtures.incomingText(),
        policy: policy,
      );
      final res = await mock.getInitialSharedMedia(ctx);
      if (policy == MockScenarioPolicy.happyPath) {
        expect(res.valueOrNull, isNotNull);
      } else if (policy == MockScenarioPolicy.empty) {
        expect(res.isOk && res.valueOrNull == null, isTrue);
      } else {
        expect(res.isErr, isTrue);
      }
      await mock.close();
    }

    // ignore: avoid_print
    print('[PASS] REQ-11: testing.dart barrel & MockScenarioPolicy');
  });

  test('REQ-12: Example app audit fixes & full-flow verification', () {
    // The end-to-end full flow lives in widget_test.dart (flow +
    // channel-error banner). This test asserts the audit fixes REQ-12
    // records are actually present, so the REQ-12 PASS line is real:
    //  - example/pubspec.yaml sdk floor >= 3.14.0 (satisfies zuraffa_core ^3.14.0)
    //  - example/lib/main.dart surfaces IntentsFailure code+message in the banner
    // Locate the example package root by ascending from the cwd so the
    // assertions do not depend on the invocation directory.
    var root = Directory.current;
    while (true) {
      final candidate = File('${root.path}/pubspec.yaml');
      if (candidate.existsSync() &&
          candidate.readAsStringSync().contains(
            'name: zuraffa_intents_example',
          )) {
        break;
      }
      if (root.parent.path == root.path) {
        fail(
          'could not locate the example package (zuraffa_intents_example) from ${Directory.current.path}',
        );
      }
      root = root.parent;
    }
    final pubspec = File('${root.path}/pubspec.yaml').readAsStringSync();
    final main = File('${root.path}/lib/main.dart').readAsStringSync();

    final sdk = RegExp(r'sdk:\s*\^(\d+)\.(\d+)\.(\d+)').firstMatch(pubspec);
    expect(
      sdk,
      isNotNull,
      reason: 'example/pubspec.yaml must declare an sdk floor',
    );
    final maj = int.parse(sdk!.group(1)!);
    final min = int.parse(sdk.group(2)!);
    final pat = int.parse(sdk.group(3)!);
    expect(
      maj > 3 || (maj == 3 && min > 14) || (maj == 3 && min == 14 && pat >= 0),
      isTrue,
      reason: 'example sdk floor must be >= 3.14.0 to satisfy zuraffa_core',
    );

    expect(
      main.contains('errorOrNull!.code'),
      isTrue,
      reason: 'banner must surface the failure code',
    );
    expect(
      main.contains('errorOrNull!.message'),
      isTrue,
      reason: 'banner must surface the failure message',
    );
    expect(
      main.contains("Key('error-banner')"),
      isTrue,
      reason: 'banner must be rendered',
    );

    // ignore: avoid_print
    print('[PASS] REQ-12: Example app audit fixes & full-flow verification');
    // ignore: avoid_print
    print('ALL CHECKS PASSED');
  });
}
