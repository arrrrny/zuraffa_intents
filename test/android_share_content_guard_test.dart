// SOURCE-PIN GUARD — bug #94 (android_share_content_independent): the Android
// handleIntent parser must read EXTRA_TEXT and EXTRA_STREAM independently so a
// share carrying both an attachment and text (image + caption, URL + image,
// multiple files + subject) produces a SharedMedia with both content and
// attachments instead of dropping one. The Kotlin `when` made them mutually
// exclusive; this pin fails if they are ever coupled again. CI never compiles
// Kotlin on the Dart side, so this textual contract is the automated gate for
// the fix (the example APK build is the compile gate).
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _plugin =
    'android/src/main/kotlin/dev/zuraffa/zuraffa_intents/ZuraffaIntentsPlugin.kt';

void main() {
  group('android_share_content_independent guard', () {
    test(
      'Android: attachments and text are read independently of the share type',
      () {
        final source = File(_plugin).readAsStringSync();
        expect(
          source,
          contains(
            'val attachments = if (isSend) attachmentsFromIntent(intent) else null',
          ),
          reason:
              'the attachment branch must derive attachments from the action, '
              'not from the text branch',
        );
        expect(
          source,
          contains(
            'val text = if (isSend) intent.getStringExtra(Intent.EXTRA_TEXT) else null',
          ),
          reason:
              'the text branch must derive text from EXTRA_TEXT, not from the '
              'attachment branch',
        );
      },
    );

    test('Android: the mutually exclusive text = null assignment is gone', () {
      final source = File(_plugin).readAsStringSync();
      expect(
        source,
        isNot(contains('text = null')),
        reason:
            'the old when block assigned text = null on the image/video branch, '
            'dropping EXTRA_TEXT from a share that carried both',
      );
    });

    test('Android: only a send action reads the extras', () {
      final source = File(_plugin).readAsStringSync();
      expect(
        source,
        contains(
          'val isSend = intent.action == Intent.ACTION_SEND || intent.action == Intent.ACTION_SEND_MULTIPLE',
        ),
        reason:
            'the independent reads must be gated on the send action so a '
            'non-share intent still yields no content/attachments',
      );
      expect(
        source,
        contains(
          'attachments = if (isSend) attachmentsFromIntent(intent) else null',
        ),
        reason: 'the attachment read stays gated on the send action',
      );
    });
  });
}
