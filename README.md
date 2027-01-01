<!-- ZURAFFA-LAUNCH-PROMO (valid until Dec 1, 2026) -->
## 🦒 [Zuraffa Browser](https://zuraffa.com) — now live

<div align="center">
  <a href="https://zuraffa.com"><img src="https://zuraffa.com/img/zuraffa-browser-home.jpg" alt="Zuraffa Browser — 10 Browsers. One window." width="800"></a>
</div>

**[Zuraffa Browser](https://zuraffa.com)** — the multi-tasking browser for AI agents & humans — is live on the [Mac App Store](https://apps.apple.com/app/id6811352058).

🎁 **Launch offer: 6 months free with code `ZURAFFA`** — no credit card, no subscription, no payment. Redeem in-app until **Dec 1, 2026**.

---

# zuraffa_intents

The inter-app share seam for the Zuraffa ecosystem: receive shared text/media
(a boot-time initial share plus a live stream while the app runs), record
sent messages so the OS share menu can suggest conversations, and send
text/files out through the native share surface — both directions over one
facade.

`zuraffa_intents` is the drop-in replacement for `zikzak_share_handler`,
rebuilt on the Zuraffa port/adapter architecture and produced entirely under
the repo's zfa TDD discipline (spec-001: the pure-Dart contract, 19
behaviors; spec-002: the platform-interface layer + native ports, 22
behaviors; spec-003: the outbound send port, 17 behaviors; deliberate-mutant
matrices 0 SURVIVED on both).

## Platform support

| Platform | Status | Implementation |
| -------- | ------ | -------------- |
| Android  | ✅ full | Kotlin plugin (`ZuraffaIntentsPlugin`) — share-sheet intents, shortcuts |
| iOS      | ✅ full | Swift plugin (SPM + CocoaPods) — URL-scheme shares, INSendMessageIntent donation |
| macOS    | ✅ full | Swift plugin (SPM + CocoaPods) — same wire contract; Intent donation on macOS 11+ |

Outbound sends (`shareText`/`shareFiles`) are covered on all three platforms —
they ride `share_plus`, kept as an internal implementation detail of this
package: apps that adopt the send API can drop their own `share_plus`
dependency.

## Getting started

```yaml
dependencies:
  zuraffa_intents: ^8.0.0-dev.72
```

```dart
import 'package:zuraffa_intents/zuraffa_intents.dart';

final intents = ShareIntentService.platform();
final context = ZfaContext.root();

// 1. Boot-time initial share (repeatable reads; reset when consumed).
//    Every call answers a Result<T, AppFailure> instead of throwing.
final boot = await intents.getInitialSharedMedia(context);
if (boot.valueOrNull != null) {
  handle(boot.valueOrNull!);
  await intents.resetInitialSharedMedia(context);
}

// 2. Live shares while the app runs.
intents.sharedMediaStream.listen(handle);

// 3. Record sent messages so share menus suggest conversations.
await intents.recordSentMessage(
  conversationIdentifier: 'conv-9',
  conversationName: 'Mom',
  conversationImageFilePath: '/tmp/mom.png',
  serviceName: 'WhatsApp',
  context: context,
);
```

Or through the v8 composition root, which binds the ports as a module and
exposes the typed use cases:

```dart
final module = IntentsModule();
final started = await module.start(ZfaContext.root());
final useCases = module.useCases!;
final boot = await useCases.readInitialShare(ZfaContext.root());
```

To route platform channels over a custom `BinaryMessenger` (tests,
background isolates):

```dart
final intents = ShareIntentService.platform(
  binaryMessenger: myMessenger,
);
```

`ShareIntentService()` (direct construction) keeps binding the pure-Dart
`InMemoryShareIntentAdapter` — the test/dev driver that plays the platform's
producer role (`storeInitial`, `emit`, `sentMessageRecords`).

## Sending out (the share sheet)

The send side mirrors the receiving seam: `ShareIntentService` exposes
`shareText`/`shareFiles` over the `ShareSenderPort`. The result is the
`ShareSendResult` outcome — `success` says the native share surface was
presented, `failure` is the one error path (a failed channel, an unsupported
platform, rejected arguments: a send never throws).

```dart
final intents = ShareIntentService.platform();
final context = ZfaContext.root();

// Text with an optional subject; `anchor` is the iPad popover rect
// (the macOS picker anchors to it too; other devices ignore it).
await intents.shareText(
  text: 'go.zuzu.dev/scan/abc',
  subject: 'Scan result',
  anchor: senderRect,
  context: context,
);

// Files with optional per-path MIME hints (the platform infers one
// from the extension otherwise).
await intents.shareFiles(
  files: ['/tmp/qr.png', '/tmp/receipt.pdf'],
  mimeHints: {'/tmp/receipt.pdf': 'application/pdf'},
  context: context,
);
```

The outcome is deliberately **not a delivery receipt**: what the user does
inside the share surface is not observable across platforms, so the port
does not pretend to know it. Direct construction keeps binding the pure-Dart
`InMemoryShareSenderAdapter` — every send resolves success and lands in
`records` (text, subject, files, MIME hints, anchor) so package and app
tests assert in pure Dart, with no platform channel.

## Migrating to v8 (8.0.0-dev.37)

The v7 facade keeps working unchanged:

```dart
final intents = ShareIntentService.platform();   // still the platform wiring
```

What changed around it:

- **The framework dependency is `zuraffa_core`** (8.0.0-dev.37) and
  `get_it` is gone. `registerShareIntentDependencies` was removed; compose
  the seam through `IntentsModule` (a `ZfaModule`) or construct
  `ShareIntentService` with the ports you want.
- **A typed port** (`IntentsPort` / `ZuraffaIntentsPlatform`) takes a
  trailing `ZfaContext` and answers `Result<T, AppFailure>` instead of
  throwing:

```dart
final module = IntentsModule();
final started = await module.start(ZfaContext.root());
if (started.isOk) {
  final useCases = module.useCases!;
  final boot = await useCases.readInitialShare(context);
  boot.fold((media) => handle(media), (failure) => show(failure));
  useCases.watchShares(context).listen(handle);
  await useCases.sendText(
    text: 'go.zuzu.dev/scan/abc',
    subject: 'Scan result',
    context: context,
  );
}
await module.stop();
```

- **Cancellation is cooperative**: cancel `context.cancellation` and every
  in-flight call and the live share stream end with the kernel's typed
  cancellation failure.
- **Unsupported platforms are typed**, not a raw `MissingPluginException`:
  the failure carries `IntentsFailureCodes.unsupportedPlatform`.
- **Mock-first tests** import `package:zuraffa_intents/testing.dart`:
  deterministic `ShareFixtures` plus `MockIntentsPort` driven by
  `MockScenarioPolicy` (`happyPath`, `empty`, `failure`, `timeout`,
  `cancelled`).
- **Render `ShareUiProjection`, not `SharedMedia`**: the projection is the
  serialized, display-safe shape (counts, kinds, presence flags) and drops
  private payload content, paths and identifiers.
- `SharedMedia` / `SharedAttachment` are zorphy v3 archetypes
  (`@ZorphyValue`) and `SharedMedia.fromTrusted(...)` is the constructor;
  generated `.zorphy.dart` output is never edited by hand.

## Migrating from zikzak_share_handler

| zikzak_share_handler | zuraffa_intents |
| -------------------- | --------------- |
| `ShareHandler.instance.getInitialSharedMedia()` | `ShareIntentService.platform().getInitialSharedMedia(context)` |
| `ShareHandler.instance.sharedMediaStream` | `ShareIntentService.platform().sharedMediaStream` |
| `ShareHandler.instance.recordSentMessage(...)` | same named arguments, same mapping, plus `context` |
| `ShareHandler.instance.resetInitialSharedMedia()` | `ShareIntentService.platform().resetInitialSharedMedia(context)` |
| `SharedMedia` / `SharedAttachment` / `SharedAttachmentType` | same names, same nine-field shape — now immutable zorphy entities with JSON round-trips |
| federated packages (`…_android`, `…_ios`, …) | not needed — one package, six platforms |
| `platform_interface` instance swap | `ShareIntentPort` binding in the v8 `IntentsModule` / `ZuraffaIntentsPlatform` registry (or inject a port) |

The wire contract (pigeon `ZuraffaIntentsApi` channels, type-tagged codec,
`…/sharedMediaStream` event channel) is rebranded but shape-identical to the
source plugin, and the native implementations are a faithful port of its
proven Android/iOS/macOS code.

### iOS setup (same as the source plugin)

Register the share URL scheme in `Info.plist` and the share extension with
the `AppGroupId` entry — the plugin consumes `ShareMedia-<bundleId>` URLs.
See the source plugin's setup guide; the flow is unchanged.

### Android notes

`recordSentMessage` donates dynamic shortcuts (conversation id, label,
person icon from `conversationImageFilePath`); the receiving activity is the
host app's launchable activity, resolved via
`PackageManager.getLaunchIntentForPackage` (any `applicationIdSuffix`,
sub-package, or launcher-activity name works). A host app that declares no
launchable activity receives a typed `AppFailure` with code
`NO_LAUNCH_ACTIVITY` instead of an escaped `ClassNotFoundException`.

## What the TDD evidence pins (specs/002-publishable-plugin)

- **Wire maps**: all nine `SharedMedia` keys always present, nulls preserved;
  attachment types ride as declaration-order indices.
- **Codec**: `StandardMessageCodec` subclass with tags 128/129/130; outgoing
  media under the 129 envelope; native-emitted plain maps decode cleanly.
- **Quirk**: iOS/macOS attachment paths run through `Uri.decodeFull` behind
  an injectable predicate that short-circuits on `kIsWeb` BEFORE touching
  `dart:io` (the source plugin crashed web builds here).
- **Channels**: result/error/channel-error pigeon semantics; EventChannel
  lazy-singleton stream.
- **Consistency**: the Dart channel literals and the ported native files are
  pinned equal by the suite — drift is a failing test (U38–U42).

## Development

```bash
flutter pub get
flutter test                 # 59 behaviors (spec-001: 19, spec-002: 22, spec-003: 17, bootstrap: 1)
flutter analyze
flutter pub publish --dry-run
python3 scripts/check_path_deps.py   # base guard: no `path:` dependency may leave the repo
```

CI runs the suite on **Linux and macOS** (`.github/workflows/test.yml`):
`defaultIsAppleLikeUriPath()` takes the Apple branch on macOS and the
non-Apple branch on Linux, so both halves of the platform-conditional
logic are exercised before every release (issue #4).

`scripts/check_path_deps.py` runs before `flutter pub get` in that workflow:
the fleet mono-version alignment keeps appending a sibling `path:` override
(`zuraffa: path: ../zuraffa`) that only resolves on a developer checkout, and
in CI it killed `flutter pub get` and reddened the base for every later PR
(#15–#27). The guard names the offender in the change that introduces it,
`test/path_dependency_guard_test.dart` pins it, and `example/pubspec.lock`
stays untracked so SDK drift cannot dirty the tree either (#27).

Evidence chain per spec: `specs/<id>/spec.md`, `tasks.md`, and
`tdd/{test-list,cycle-log,mutant-run,verification}.md`.
