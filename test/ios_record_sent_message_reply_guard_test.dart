// GUARD TEST — issue #59 (ios recordSentMessage reply): the plugin used to
// write `error.pointee` inside the asynchronous `INSendMessageIntent.donate`
// completion, after `ZuraffaIntentsApiSetup` had already replied with
// `error == nil`. The `AutoreleasingUnsafeMutablePointer<FlutterError?>`
// points at a stack local that is gone by then — undefined behavior on the
// 100%-of-failures path, and every donation failure reached Dart as success.
// The fix replies from INSIDE the donate completion and keeps the synchronous
// nil-media error as a `completion(...)` call. CI never compiles Swift in this
// repo (the `native` job does on a macOS runner), so this textual contract pin
// is the automated gate for the runtime shape: nothing else would fail if
// someone restored the `error.pointee` write, dropped the completion reply, or
// wrote the error before handing control to the async completion.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _pluginPath =
    'ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift';
const _apiPath =
    'ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsApi.swift';
const _macosPluginPath =
    'macos/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift';

/// The body of the Swift function whose signature starts with [signature].
String _functionBody(String path, String signature) {
  final source = File(path).readAsStringSync();
  final start = source.indexOf(signature);
  expect(
    start,
    greaterThanOrEqualTo(0),
    reason: '$signature not found in $path',
  );
  final rest = source.substring(start);
  final nextDeclaration = rest.indexOf('\n    public func ', 1);
  final end = nextDeclaration < 0 ? rest.length : nextDeclaration;
  return rest.substring(0, end);
}

/// The `recordSentMessage` message-handler block of the API setup: from the
/// channel name to the start of the next `do { ... }` block.
String _recordSentMessageHandler() {
  final source = File(_apiPath).readAsStringSync();
  const channel =
      'name: "dev.flutter.pigeon.ZuraffaIntentsApi.recordSentMessage"';
  final start = source.indexOf(channel);
  expect(
    start,
    greaterThanOrEqualTo(0),
    reason: 'recordSentMessage channel not found in $_apiPath',
  );
  final rest = source.substring(start);
  final nextBlock = rest.indexOf('\n    do {', 1);
  final end = nextBlock < 0 ? rest.length : nextBlock;
  return rest.substring(0, end);
}

void main() {
  group('ios recordSentMessage reply guard (#59)', () {
    test('the plugin reports the donation failure through the completion', () {
      final source = File(_pluginPath).readAsStringSync();
      expect(
        source,
        contains(
          'completion(FlutterError(code: "NATIVE_ERR", message: '
          '"Error: donating insendmessage intent"',
        ),
        reason:
            'the donation failure must be answered through the completion '
            'inside the donate closure, never through the stack-local '
            'error.pointee after the handler already replied',
      );
    });

    test('the recordSentMessage body writes no error.pointee', () {
      final body = _functionBody(_pluginPath, 'func recordSentMessage(');
      expect(
        body,
        isNot(contains('error.pointee')),
        reason:
            'recordSentMessage must not touch error.pointee: the pointer '
            'into the handler frame is out of scope once the async donate '
            'completion runs',
      );
      expect(
        body,
        contains('completion(nil)'),
        reason:
            'a successful donation must still reply through the completion '
            'with nil, or Dart would never see the success',
      );
    });

    test(
      'the API handler replies from inside the recordSentMessage completion',
      () {
        final handler = _recordSentMessageHandler();
        expect(
          handler,
          contains('api.recordSentMessage(media) {'),
          reason:
              'the handler must pass a completion to the plugin instead of '
              'the error pointer',
        );
        expect(
          handler.indexOf('api.recordSentMessage(media) {'),
          lessThan(handler.indexOf('callback(wrapResult(nil, error))')),
          reason:
              'the handler must reply via callback(wrapResult(nil, error)) '
              'from inside the completion, not before the async donate runs',
        );
        expect(
          handler,
          contains('callback(wrapResult(nil, error))'),
          reason: 'the completion must forward its error to the Dart callback',
        );
      },
    );
  });

  group('macOS recordSentMessage guard (#66)', () {
    test('the macOS plugin donates through the completion', () {
      final source = File(_macosPluginPath).readAsStringSync();
      expect(
        source,
        contains('donate(completion:'),
        reason:
            'the macOS plugin must donate the INSendMessageIntent through '
            'the completion, mirroring iOS',
      );
      expect(
        source,
        contains('completion(nil)'),
        reason:
            'a successful macOS donation must still reply through the '
            'completion with nil, or Dart would never see the success',
      );
    });

    test('the macOS plugin carries no not-implemented placeholder', () {
      final source = File(_macosPluginPath).readAsStringSync();
      expect(
        source,
        isNot(contains('not implemented yet')),
        reason:
            'the macOS recordSentMessage placeholder must be replaced by '
            'the real donation implementation',
      );
    });
  });
}
