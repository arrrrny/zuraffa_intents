// GENERATED STUB — `zfa tdd gen U9` (spec 044-test-tdd-generation
// + issue #1259 contract derivation).
//
// behavior_id: U9
// source_criterion: FR-009, ShareIntentService.sharedMediaStream
//
// Hand step (U9:hand): the subject exposes the real facade and the
// test's throwing port.
//
// The subject name is derived from the behavior id (`subject_u9`) and is
// deliberately snake_cased (issue #1035).
// ignore_for_file: non_constant_identifier_names
library;

import 'package:zuraffa_core/runtime.dart';
import 'package:zuraffa_intents/src/domain/entities/shared_media/shared_media.dart';
import 'package:zuraffa_intents/src/share_intent_service.dart';

/// Subject for behavior U9: the facade over the in-memory port.
ShareIntentService subject_u9() =>
    ShareIntentService(port: InMemoryShareIntentAdapter());

/// A port whose every operation answers [failure] — the verbatim probe.
ShareIntentPort failingPort(AppFailure failure) => _FailingPort(failure);

class _FailingPort implements ShareIntentPort {
  _FailingPort(this.failure);

  final AppFailure failure;

  @override
  Future<Result<SharedMedia?, AppFailure>> getInitialSharedMedia(
    ZfaContext context,
  ) async => Err<SharedMedia?, AppFailure>(failure);

  @override
  Future<Result<void, AppFailure>> recordSentMessage({
    required String conversationIdentifier,
    required String conversationName,
    String? conversationImageFilePath,
    String? serviceName,
    required ZfaContext context,
  }) async => Err<void, AppFailure>(failure);

  @override
  Future<Result<void, AppFailure>> resetInitialSharedMedia(
    ZfaContext context,
  ) async => Err<void, AppFailure>(failure);

  @override
  Stream<SharedMedia> get sharedMediaStream =>
      Stream<SharedMedia>.error(failure);
}
