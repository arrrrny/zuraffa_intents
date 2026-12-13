// GENERATED TEST — hand step (A6): the observable outcome of AC-6 —
// the composition root binds lazy singletons and the direct constructor
// keeps the in-memory default.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_core/runtime.dart';
import 'package:zuraffa_intents/tdd/002-publishable-plugin/a6_subject.dart'
    as subject;
import 'package:zuraffa_intents/testing.dart';
import 'package:zuraffa_intents/zuraffa_intents.dart';

void main() {
  group('A6 (AC-6)', () {
    test('A6 — each yields the identical lazy-singleton instance', () async {
      final module = subject.subject_a6();
      expect((await module.start(ZfaContext.root())).isOk, isTrue);
      expect(
        identical(module.useCases, module.useCases),
        isTrue,
        reason: 'the use-case set is a stable singleton',
      );
      expect(module.useCases!.port, isA<MockIntentsPort>());
      expect(module.useCases!.port, same(module.port));
      await module.stop();

      // Direct construction keeps the spec-001 in-memory default.
      final direct = ShareIntentService();
      expect(direct.port, isA<InMemoryShareIntentAdapter>());
    });

    test('A6 — the default module wires the method-channel platform', () {
      final module = IntentsModule();
      expect(module.port, isA<MethodChannelZuraffaIntentsPlatform>());
    });

    test(
      'A6 — start registers the platform globally and stop resets it',
      () async {
        final module = IntentsModule();
        final port = module.port as MethodChannelZuraffaIntentsPlatform;
        await module.start(ZfaContext.root());
        expect(identical(ZuraffaIntentsPlatform.instance, port), isTrue);
        await module.stop();
        expect(identical(ZuraffaIntentsPlatform.instance, port), isFalse);
      },
    );
  });
}
