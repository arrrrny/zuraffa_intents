// GENERATED TEST — `zfa tdd gen U9` (spec 044-test-tdd-generation).
//
// behavior_id: U9
// source_criterion: FR-009, ShareIntentService.sharedMediaStream
// kind: unit
// description: `ShareIntentService` MUST be a thin facade over the port —
//
// Hand step (U9:hand, issue #1308 seam): replaced the vacuous-guard
// assertion with the observable outcomes the behavior names — the facade
// delegates all four operations, surfaces port errors verbatim,
// re-exposes the port's stream instance, and the composition root
// registers a lazy singleton.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_intents/tdd/001-intents-port/u9_subject.dart'
    as subject;
import 'package:zuraffa_core/runtime.dart';
import 'package:zuraffa_intents/testing.dart';
import 'package:zuraffa_intents/zuraffa_intents.dart';

void main() {
  group('U9 (FR-009, ShareIntentService.sharedMediaStream)', () {
    test(
      'U9 — `ShareIntentService` MUST be a thin facade over the port —',
      () async {
        final service = subject.subject_u9();
        final port = service.port as InMemoryShareIntentAdapter;
        final context = ZfaContext.root();

        // Delegation: the initial-media lifecycle through the facade.
        port.storeInitial(SharedMedia.fromTrusted(content: 'boot'));
        final initial = await service.getInitialSharedMedia(context);
        expect(initial.valueOrNull!.content, 'boot');
        await service.resetInitialSharedMedia(context);
        expect(
          (await service.getInitialSharedMedia(context)).valueOrNull,
          isNull,
        );

        // Delegation: recordSentMessage passes through verbatim.
        await service.recordSentMessage(
          conversationIdentifier: 'conv-1',
          conversationName: 'Mom',
          context: context,
        );
        expect(port.sentMessageRecords.single.speakableGroupName, 'Mom');

        // The facade re-exposes the port's stream instance identically.
        expect(
          identical(service.sharedMediaStream, port.sharedMediaStream),
          isTrue,
        );

        // A port failure surfaces verbatim — never wrapped/swallowed.
        final boom = AppFailure.unexpected(code: 'boom', message: 'verbatim');
        final failing = subject.failingPort(boom);
        final failingService = ShareIntentService(port: failing);
        final recorded = await failingService.recordSentMessage(
          conversationIdentifier: 'c',
          conversationName: 'n',
          context: context,
        );
        expect(recorded.errorOrNull, same(boom));
        final read = await failingService.getInitialSharedMedia(context);
        expect(read.errorOrNull, same(boom));

        // The v8 module composes one port and one use-case set.
        final module = IntentsModule(port: MockIntentsPort());
        expect((await module.start(ZfaContext.root())).isOk, isTrue);
        final resolved1 = module.useCases!;
        final resolved2 = module.useCases!;
        expect(
          identical(resolved1, resolved2),
          isTrue,
          reason: 'repeated resolution yields the identical instance',
        );
        expect(identical(resolved1.port, module.port), isTrue);
        await module.stop();
      },
    );
  });
}
