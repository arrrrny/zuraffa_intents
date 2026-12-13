// GENERATED TEST — hand step (U9:hand): the observable outcome —
// the platform wiring of FR-009.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_intents/tdd/002-publishable-plugin/u9_subject.dart'
    as subject;
import 'package:zuraffa_core/runtime.dart';
import 'package:zuraffa_intents/zuraffa_intents.dart';

void main() {
  group('U9 (FR-009, ShareIntentService.platform)', () {
    test('U9 — Platform wiring — `ShareIntentService.platform()` MUST be a', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      // platform() binds the method-channel driver (optionally parameterized).
      final platformDriven = subject.subject_u9();
      expect(platformDriven.port, isA<MethodChannelShareIntentPort>());
      expect(
        ShareIntentService.platform(
          binaryMessenger:
              TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger,
        ).port,
        isA<MethodChannelShareIntentPort>(),
      );

      // Direct construction keeps the spec-001 in-memory default.
      expect(ShareIntentService().port, isA<InMemoryShareIntentAdapter>());

      // IntentsModule composes the platform driver behind the port.
      final module = IntentsModule(
        port: MethodChannelZuraffaIntentsPlatform(
          binaryMessenger:
              TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger,
        ),
      );
      expect((await module.start(ZfaContext.root())).isOk, isTrue);
      expect(identical(module.useCases, module.useCases), isTrue);
      expect(module.useCases!.port, same(module.port));
      await module.stop();
    });
  });
}
