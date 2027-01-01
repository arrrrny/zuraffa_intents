// GENERATED TEST — bug guard (extension-intent-crash): `NSExtensionContext
// .intent` is documented only for the Share extension point and throws an
// uncaught ObjC exception (SIGSEGV) from any other one, while
// `extensionContext!.inputItems[0]` traps on an empty or late items array.
// CI never compiles Swift in this repo, so this textual contract pin is the
// automated gate for the fix: nothing else would fail if someone restored the
// force-subscript, read the extension point from the wrong plist level, or
// dropped the explicit failure path.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _iosController =
    'ios/zuraffa_intents/Sources/zuraffa_intents_models/ShareIntentIosViewController.swift';
const _iosPlugin =
    'ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift';
const _macosController =
    'macos/zuraffa_intents/Sources/zuraffa_intents_models/ShareIntentMacosViewController.swift';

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

void main() {
  group('extension-intent-crash guard', () {
    test('the extension point is read from inside the NSExtension dictionary', () {
      final source = File(_iosController).readAsStringSync();
      expect(
        source,
        contains('forInfoDictionaryKey: "NSExtension"'),
        reason:
            'NSExtensionPointIdentifier is a child of the NSExtension '
            'dictionary, so a top-level lookup resolves nil on a stock '
            'extension Info.plist and isSharePoint would be false everywhere',
      );
      expect(
        source,
        contains('extensionInfo?["NSExtensionPointIdentifier"]'),
        reason:
            'the documented nested shape must be the primary read, or every '
            'share extension silently loses conversationIdentifier / sender / '
            'serviceName / speakableGroupName',
      );
      expect(
        source,
        contains('forInfoDictionaryKey: "NSExtensionPointIdentifier"'),
        reason:
            'the flat key stays as a fallback: hand-flattened Info.plists '
            'exist in the wild',
      );
    });

    test('intent is only read on the share extension point', () {
      final source = File(_iosController).readAsStringSync();
      expect(
        source,
        contains('extensionPoint == "com.apple.share-services"'),
        reason:
            'the allowlist is the crash guard: every other extension point '
            '(an Action extension, e.g. com.apple.ui-services) throws from '
            '.intent',
      );
      expect(
        source,
        contains('extensionContext?.intent as? INSendMessageIntent'),
        reason:
            'the share point must still read the intent, otherwise the guard '
            'fixes the crash by deleting the feature',
      );
      expect(
        source,
        contains('NOT in the\n        // allowlist'),
        reason:
            'the narrow scope (no com.apple.intents-service / '
            'com.apple.intents-ui-service) must be stated as deliberate',
      );
    });

    test('iOS inputItems access is guarded, never a force-subscript', () {
      final source = File(_iosController).readAsStringSync();
      expect(
        source,
        isNot(contains('inputItems[0]')),
        reason:
            'extensionContext!.inputItems[0] crashes the extension when a host '
            'delivers an empty or late items array',
      );
      expect(
        source,
        contains('extensionContext?.inputItems'),
        reason:
            'both the intake and saveSharedMedia must tolerate a nil '
            'extensionContext',
      );
      expect(
        source,
        isNot(contains('extensionContext!')),
        reason:
            'no remaining force-unwrap of extensionContext — the error path '
            '(dismissWithError) must tolerate nil too, or the safe branch '
            'becomes a second crash',
      );
    });

    test('iOS handleInputItems dismisses instead of hanging silently', () {
      final body = _functionBody(
        _iosController,
        'func handleInputItems() async',
      );
      expect(
        body,
        contains('if let content = items.first as? NSExtensionItem'),
        reason: 'the intake must use the guarded first access',
      );
      expect(
        body,
        contains('dismissWithError()'),
        reason:
            'a host that delivered no NSExtensionItem must produce feedback: '
            'returning silently leaves the share sheet on screen forever',
      );
    });

    test('macOS handleInputItems fails explicitly instead of hanging', () {
      final source = File(_macosController).readAsStringSync();
      expect(
        source,
        isNot(contains('inputItems[0]')),
        reason:
            'the macOS controller crashed on the same force-subscript family',
      );
      final body = _functionBody(
        _macosController,
        'func handleInputItems() async',
      );
      expect(
        body,
        contains('extensionContext?.completeRequest'),
        reason:
            'the else path must dismiss the extension: a silent return leaves '
            'the share window up with nothing to do',
      );
      expect(
        body,
        contains(
          'share dropped: the extension context carried no NSExtensionItem',
        ),
        reason:
            'the failure must be diagnosable in Console.app — macOS extension '
            'stdout is never captured, so the log goes through os_log/Logger',
      );
    });

    test('iOS handleInputItems does not redirect after a failed attachment', () {
      final body = _functionBody(
        _iosController,
        'func handleInputItems() async',
      );
      expect(
        body,
        contains('if !failed {'),
        reason:
            'a failed attachment must gate the host-app open: the loop sets '
            'failed and breaks on error, and redirectToHostApp runs only '
            'when nothing failed',
      );
      expect(
        body,
        contains('redirectToHostApp()'),
        reason:
            'the host app must still be reachable when every attachment '
            'succeeds',
      );
      expect(
        body,
        contains('break'),
        reason:
            'the intake must stop the loop at the first failure instead of '
            'continuing with a partial payload',
      );
      for (final handler in ['handleVideos', 'handleFiles', 'handleData']) {
        final handlerBody = _functionBody(
          _iosController,
          'func $handler(content: NSExtensionItem, attachment: NSItemProvider, index: Int)',
        );
        expect(
          RegExp(r'dismissWithError\(\)\s*\n\s*return').hasMatch(handlerBody),
          isTrue,
          reason:
              '$handler must return after dismissWithError so a failed '
              'attachment stops the handler instead of falling through',
        );
      }
    });
  });

  group('file:// URL claim scoping (#78)', () {
    test('file URLs are claimed only inside the App Group container', () {
      const iosPath =
          'ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift';
      const macosPath =
          'macos/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift';
      for (final path in [iosPath, macosPath]) {
        final body = _functionBody(path, 'func hasMatchingSchemePrefix');
        expect(
          body,
          contains('isContainerFileURL('),
          reason:
              '$path: hasMatchingSchemePrefix must route a file:// URL '
              'through the App Group container check instead of claiming it '
              'on a bare scheme',
        );
        expect(
          body,
          contains(
            'containerURL(forSecurityApplicationGroupIdentifier: appGroupId)',
          ),
          reason:
              '$path: the container lookup must use the App Group '
              'containerURL, scoped to the plugin\'s own container',
        );
        expect(
          body,
          isNot(contains('hasPrefix("file://")')),
          reason:
              '$path: a bare file:// prefix must not claim the URL — that '
              'is the bug (#78): non-container file URLs must fall through '
              'to other handlers',
        );
      }
    });
  });
  group('iOS main-thread blocking guard', () {
    test('iOS plugin never blocks the main thread on a semaphore', () {
      final source = File(_iosPlugin).readAsStringSync();

      // The PHAsset content-editing request can take seconds-to-minutes for
      // an iCloud-only photo. The synchronous wait is only safe off the main
      // thread; the precondition makes that contract explicit and traps if a
      // future caller reintroduces it on the main thread.
      expect(
        source,
        contains('dispatchPrecondition(condition: .notOnQueue(.main))'),
        reason:
            'getFullSizeImageURLAndOrientation must assert it runs off the '
            'main thread before its DispatchSemaphore.wait()',
      );

      // Every blocking wait must live inside the one PHAsset fetch helper.
      // The shared _functionBody slice runs from the helper signature to the
      // next public method; remove that exact span and require no wait to
      // remain anywhere else (notably handleUrl, which runs on the main
      // thread from the app/scene delegate callbacks).
      const signature = 'private func getFullSizeImageURLAndOrientation';
      final body = _functionBody(_iosPlugin, signature);
      expect(
        body,
        contains('semaphore.wait()'),
        reason: 'the function slice must actually contain the blocking wait',
      );

      final start = source.indexOf(signature);
      final outsideBody =
          source.substring(0, start) + source.substring(start + body.length);
      expect(
        outsideBody,
        isNot(contains('semaphore.wait()')),
        reason:
            'handleUrl and the app/scene delegate callbacks run on the main '
            'thread; no semaphore.wait() may exist outside '
            'getFullSizeImageURLAndOrientation',
      );
    });
  });
}
