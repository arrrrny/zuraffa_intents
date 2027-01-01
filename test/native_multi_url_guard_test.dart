import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Source-pin guard for the multi-URL open-callback fix (issue #97).
///
/// The iOS/macOS open-URL callbacks used to dispatch every URL in a callback
/// through the single-URL `handleUrl(url:setInitialData:)` and keep only the
/// last (macOS `handleOpen`/`open urls`) or first (macOS `openFiles`, iOS
/// `scene(_:openURLContexts:)`) file. The fix routes every multi-entry callback
/// through a batch helper `handleUrls(_:setInitialData:)` that merges all
/// matching attachments into one `SharedMedia`. This test pins that routing at
/// the source level: the batch helper exists and merges, every multi-entry
/// callback routes through it, and the old per-URL/per-context single dispatch
/// is gone.
///
/// Run: flutter test test/native_multi_url_guard_test.dart --concurrency=2
void main() {
  const String macosPluginPath =
      'macos/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift';
  const String iosPluginPath =
      'ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift';

  final String macosPlugin = File(macosPluginPath).readAsStringSync();
  final String iosPlugin = File(iosPluginPath).readAsStringSync();

  group('issue #97 — multi-URL callbacks merge into one SharedMedia', () {
    test(
      'macOS: batch helper exists and every multi-entry callback routes through it',
      () {
        // The batch helper is defined once, with the merge.
        expect(
          macosPlugin,
          contains(
            'private func handleUrls(_ urls: [URL], setInitialData: Bool) -> Bool',
          ),
          reason: 'macOS must define the batch helper handleUrls(_:setInitialData:)',
        );
        expect(
          macosPlugin,
          contains(r'let extraAttachments = medias.dropFirst().flatMap { $0.attachments ?? [] }'),
          reason: 'macOS helper must merge every extra attachment list',
        );

        // Multi-entry callbacks route through the helper.
        expect(
          macosPlugin,
          contains('return handleUrls(urls, setInitialData: true)'),
          reason: 'macOS handleOpen(_:) must route the URL list through handleUrls',
        );
        expect(
          macosPlugin,
          contains(
            r'return handleUrls(filenames.map { URL(fileURLWithPath: $0) }, setInitialData: false)',
          ),
          reason: 'macOS openFiles: must route every filename through handleUrls',
        );

        // The old per-URL single dispatch (the bug) is gone.
        expect(
          macosPlugin,
          isNot(contains('return handleUrl(url: url, setInitialData: false)')),
          reason:
              'macOS must not keep the per-URL single dispatch that dropped files',
        );
      },
    );

    test(
      'iOS: batch helper exists and scene(_:openURLContexts:) routes through it',
      () {
        expect(
          iosPlugin,
          contains(
            'private func handleUrls(_ urls: [URL], setInitialData: Bool) -> Bool',
          ),
          reason: 'iOS must define the batch helper handleUrls(_:setInitialData:)',
        );
        expect(
          iosPlugin,
          contains(r'let extraAttachments = medias.dropFirst().flatMap { $0.attachments ?? [] }'),
          reason: 'iOS helper must merge every extra attachment list',
        );
        expect(
          iosPlugin,
          contains(
            r'return handleUrls(URLContexts.map { $0.url }, setInitialData: false)',
          ),
          reason:
              'iOS scene(_:openURLContexts:) must route every context through handleUrls',
        );
        expect(
          iosPlugin,
          isNot(contains('return handleUrl(url: url, setInitialData: false)')),
          reason:
              'iOS must not keep the per-context single dispatch that dropped URLs',
        );
      },
    );
  });
}