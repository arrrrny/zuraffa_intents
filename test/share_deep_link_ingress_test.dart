import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_core/runtime.dart';
import 'package:zuraffa_intents/testing.dart';
import 'package:zuraffa_intents/zuraffa_intents.dart';

/// A navigation port that records the deep links it opened. Everything the
/// ingress does not drive is left to [noSuchMethod] so the fake cannot drift
/// from the interface.
final class _RecordingNavigation implements ZfaNavigationPort {
  final List<Uri> opened = <Uri>[];

  /// The answer [openDeepLink] returns.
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
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError(
    '${invocation.memberName} is not part of this test',
  );
}

/// A scripted [IntentsPort]: queued boot reads and a fixed reset outcome.
///
/// [MockIntentsPort]'s single scenario policy applies to every call, so it
/// cannot fail the reset alone; this port pins the exact traffic a reset
/// failure after a successful routing needs.
final class _ScriptedPort implements IntentsPort {
  _ScriptedPort(this._reads, this._resetResult);

  final List<Result<SharedMedia?, AppFailure>> _reads;
  final Result<void, AppFailure> _resetResult;
  int _readIndex = 0;

  /// How many resets were served.
  int resets = 0;

  @override
  Future<Result<SharedMedia?, AppFailure>> getInitialSharedMedia(
    ZfaContext context,
  ) async {
    final read = _readIndex < _reads.length
        ? _reads[_readIndex]
        : const Ok<SharedMedia?, AppFailure>(null);
    _readIndex++;
    return read;
  }

  @override
  Future<Result<void, AppFailure>> resetInitialSharedMedia(
    ZfaContext context,
  ) async {
    resets++;
    return _resetResult;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError(
    '${invocation.memberName} is not part of this test',
  );
}

void main() {
  final deepLink = SharedMedia.fromTrusted(
    content: 'https://app.zuraffa.com/scan/abc?page=2',
  );

  group('defaultShareDeepLinkResolver', () {
    test('an absolute URI in the text content is a deep link', () {
      expect(
        defaultShareDeepLinkResolver(deepLink),
        Uri.parse('https://app.zuraffa.com/scan/abc?page=2'),
      );
      expect(
        defaultShareDeepLinkResolver(
          SharedMedia.fromTrusted(content: 'myapp://open/42'),
        ),
        Uri.parse('myapp://open/42'),
      );
    });

    test(
      'plain text, a relative path, empty content and no content are not',
      () {
        for (final media in <SharedMedia>[
          SharedMedia.fromTrusted(content: 'hello there'),
          SharedMedia.fromTrusted(content: '/just/a/path'),
          SharedMedia.fromTrusted(content: '   '),
          SharedMedia.fromTrusted(),
        ]) {
          expect(defaultShareDeepLinkResolver(media), isNull);
        }
      },
    );

    test('surrounding whitespace is trimmed before parsing', () {
      expect(
        defaultShareDeepLinkResolver(
          SharedMedia.fromTrusted(content: '  https://zuraffa.com/x  '),
        ),
        Uri.parse('https://zuraffa.com/x'),
      );
    });
  });

  group('ShareDeepLinkIngress.handleColdStart', () {
    test(
      'opens a deep-link share on the navigation port and resets it',
      () async {
        final intents = MockIntentsPort(initial: deepLink);
        final navigation = _RecordingNavigation();
        final ingress = ShareDeepLinkIngress(
          intents: intents,
          navigation: navigation,
        );
        final context = ZfaContext.root();

        final result = await ingress.handleColdStart(context);

        expect(result.valueOrNull, deepLink);
        expect(navigation.opened, [
          Uri.parse('https://app.zuraffa.com/scan/abc?page=2'),
        ]);
        expect(intents.resetCount, 1);
        // The share is consumed: a second cold start has nothing to route.
        final second = await ingress.handleColdStart(context);
        expect(second.valueOrNull, isNull);
        expect(navigation.opened, hasLength(1));
      },
    );

    test('leaves a non-deep-link share in place for the app', () async {
      final plain = SharedMedia.fromTrusted(content: 'plain share');
      final intents = MockIntentsPort(initial: plain);
      final navigation = _RecordingNavigation();
      final ingress = ShareDeepLinkIngress(
        intents: intents,
        navigation: navigation,
      );
      final context = ZfaContext.root();

      final result = await ingress.handleColdStart(context);

      expect(result.valueOrNull, plain);
      expect(navigation.opened, isEmpty);
      expect(intents.resetCount, 0);
      // Still readable by the app.
      expect((await intents.getInitialSharedMedia(context)).valueOrNull, plain);
    });

    test(
      'a refused navigation keeps the share and surfaces the failure',
      () async {
        final failure = AppFailure.notFound(
          code: 'route.unknown',
          message: 'no route for the link',
        );
        final intents = MockIntentsPort(initial: deepLink);
        final navigation = _RecordingNavigation()
          ..answer = Err<void, AppFailure>(failure);
        final ingress = ShareDeepLinkIngress(
          intents: intents,
          navigation: navigation,
        );
        final context = ZfaContext.root();

        final result = await ingress.handleColdStart(context);

        expect(result.errorOrNull, same(failure));
        expect(intents.resetCount, 0);
        expect(
          (await intents.getInitialSharedMedia(context)).valueOrNull,
          deepLink,
        );
      },
    );

    test('a read failure passes through untouched', () async {
      final intents = MockIntentsPort(policy: MockScenarioPolicy.failure);
      final navigation = _RecordingNavigation();
      final ingress = ShareDeepLinkIngress(
        intents: intents,
        navigation: navigation,
      );

      final result = await ingress.handleColdStart(ZfaContext.root());

      expect(result.isErr, isTrue);
      expect(navigation.opened, isEmpty);
    });

    test('a reset failure after routing answers Ok(media) and records lastResetFailure', () async {
      final intents = _ScriptedPort([
        Ok<SharedMedia?, AppFailure>(deepLink),
      ], Err<void, AppFailure>(IntentsFailure.channelError('no channel')));
      final navigation = _RecordingNavigation();
      final ingress = ShareDeepLinkIngress(
        intents: intents,
        navigation: navigation,
      );

      final result = await ingress.handleColdStart(ZfaContext.root());

      // The deep link was routed, so a reset failure must not surface as
      // Err: that invites a retry (or a next cold start) to navigate twice.
      expect(result.isErr, isFalse);
      expect(result.valueOrNull, deepLink);
      expect(navigation.opened, hasLength(1));
      expect(
        navigation.opened.single,
        Uri.parse('https://app.zuraffa.com/scan/abc?page=2'),
      );
      expect(intents.resets, 1);
      expect(ingress.lastResetFailure?.code, IntentsFailureCodes.channelError);
    });

    test(
      'a second handleColdStart after a reset failure does not re-route',
      () async {
        final intents = _ScriptedPort([
          Ok<SharedMedia?, AppFailure>(deepLink),
          const Ok<SharedMedia?, AppFailure>(null),
        ], Err<void, AppFailure>(IntentsFailure.channelError('no channel')));
        final navigation = _RecordingNavigation();
        final ingress = ShareDeepLinkIngress(
          intents: intents,
          navigation: navigation,
        );

        await ingress.handleColdStart(ZfaContext.root());
        final second = await ingress.handleColdStart(ZfaContext.root());

        // The share is gone on the second read: nothing is routed twice.
        expect(second.valueOrNull, isNull);
        expect(navigation.opened, hasLength(1));
      },
    );

    test('a custom resolver decides what a share means', () async {
      final media = SharedMedia.fromTrusted(content: 'not a link');
      final intents = MockIntentsPort(initial: media);
      final navigation = _RecordingNavigation();
      final ingress = ShareDeepLinkIngress(
        intents: intents,
        navigation: navigation,
        resolve: (_) => Uri.parse('app://from-resolver'),
      );

      final result = await ingress.handleColdStart(ZfaContext.root());

      expect(result.valueOrNull, media);
      expect(navigation.opened, [Uri.parse('app://from-resolver')]);
      expect(intents.resetCount, 1);
    });

    test(
      'no boot-time share answers null without touching navigation',
      () async {
        final intents = MockIntentsPort(policy: MockScenarioPolicy.empty);
        final navigation = _RecordingNavigation();
        final ingress = ShareDeepLinkIngress(
          intents: intents,
          navigation: navigation,
        );

        final result = await ingress.handleColdStart(ZfaContext.root());

        expect(result.valueOrNull, isNull);
        expect(navigation.opened, isEmpty);
        expect(intents.resetCount, 0);
      },
    );

    test(
      'a throwing resolver returns a typed Err without navigating or resetting',
      () async {
        final intents = MockIntentsPort(initial: deepLink);
        final navigation = _RecordingNavigation();
        final ingress = ShareDeepLinkIngress(
          intents: intents,
          navigation: navigation,
          resolve: (_) => throw StateError('bad resolver'),
        );
        final context = ZfaContext.root();

        final result = await ingress.handleColdStart(context);

        expect(result.isErr, isTrue);
        expect(result.errorOrNull, isA<AppFailure>());
        expect(navigation.opened, isEmpty);
        expect(intents.resetCount, 0);
        expect(
          (await intents.getInitialSharedMedia(context)).valueOrNull,
          deepLink,
        );
      },
    );
  });
}
