// GENERATED TEST — hand step (A1): the AC-1 acceptance scenario —
// the getInitialSharedMedia pigeon reply mapping end to end.
library;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_core/runtime.dart';
import 'package:zuraffa_intents/src/domain/entities/shared_media/shared_media.dart';
import 'package:zuraffa_intents/src/domain/intents/intents_port.dart';
import 'package:zuraffa_intents/src/platform/wire/share_intents_wire.dart';
import 'package:zuraffa_intents/tdd/002-publishable-plugin/a1_subject.dart'
    as subject;

void main() {
  group('A1 (AC-1)', () {
    test('A1 — a `{result: <wire map>}` reply decodes into the', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final binding = TestDefaultBinaryMessengerBinding.instance;
      final port = subject.subject_a1();
      const channel = BasicMessageChannel<Object?>(
        'dev.flutter.pigeon.ZuraffaIntentsApi.getInitialSharedMedia',
        ShareIntentsApiCodec(),
      );

      binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(
        channel,
        (message) async => <Object?, Object?>{
          'result': sharedMediaWireMap(
            SharedMedia.fromTrusted(
              content: 'boot share',
              conversationIdentifier: 'conv-9',
            ),
          ),
        },
      );
      final result = await port.getInitialSharedMedia(ZfaContext.root());
      expect(result.valueOrNull, isA<SharedMedia>());
      expect(result.valueOrNull!.content, 'boot share');
      expect(result.valueOrNull!.conversationIdentifier, 'conv-9');

      binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(
        channel,
        (message) async => <Object?, Object?>{'result': null},
      );
      expect(
        (await port.getInitialSharedMedia(ZfaContext.root())).valueOrNull,
        isNull,
      );

      binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(
        channel,
        (message) async => <Object?, Object?>{
          'error': <Object?, Object?>{
            'code': 'NATIVE_ERR',
            'message': 'donating failed',
            'details': 42,
          },
        },
      );
      final failed = await port.getInitialSharedMedia(ZfaContext.root());
      expect(failed.isErr, isTrue);
      expect(failed.errorOrNull!.code, 'NATIVE_ERR');
      expect(failed.errorOrNull!.message, contains('donating failed'));
      expect(failed.errorOrNull!.message, contains('42'));

      binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(
        channel,
        null,
      );
      final missing = await port.getInitialSharedMedia(ZfaContext.root());
      expect(missing.isErr, isTrue);
      expect(missing.errorOrNull!.code, IntentsFailureCodes.channelError);
    });
  });
}
