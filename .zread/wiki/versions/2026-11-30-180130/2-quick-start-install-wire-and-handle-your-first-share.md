This page takes you from an empty Flutter app to a working share-intent handler in five verifiable steps: add the dependency, pick a construction style for the facade, complete the per-platform native wiring, write the handler, and prove the whole path runs. Everything here is scoped to the *first* share — the boot-time payload plus the live stream subscription — so you finish with a running app rather than a tour of the architecture. The package is `zuraffa_intents` (current version **7.6.1**), a Flutter plugin for **Android, iOS, and macOS only**, and a drop-in replacement for `zikzak_share_handler`.

Sources: [pubspec.yaml](pubspec.yaml#L1-L4), [CHANGELOG.md](CHANGELOG.md#L1-L4), [README.md](README.md#L14-L27)

## Prerequisites and What You Will Have

Before you start, you need a Flutter SDK that satisfies the package's declared floors — **Dart `^3.13.1`** and **Flutter `>=3.44.0`** — and a device or emulator for one of the three supported platforms. If you intend to use the GetIt composition root (Step 2, style C), add `get_it` to your app's own dependencies as well; the plugin depends on it internally, but your app's `import` needs its own declaration, exactly as the bundled example does. No `share_plus` dependency is required on your side: the outbound send surface is an internal implementation detail of this package.

Sources: [pubspec.yaml](pubspec.yaml#L14-L16), [pubspec.yaml](pubspec.yaml#L31-L38), [example/pubspec.yaml](example/pubspec.yaml#L9-L15), [README.md](README.md#L37-L40)

At the end of the five steps you will have: a `ShareIntentService` bound to the real platform driver, a `main()` that reads the launch share once and subscribes to live shares, a `handleShare(SharedMedia)` function that does something useful with text and attachments, and a green verification run. The **one idea** worth internalising before the code: the service is a *facade* over two ports, and the constructor you choose decides whether those ports talk to native code or to pure-Dart test doubles. That single choice is the difference between "the OS hands me shares" and "my widget test hands me shares".

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L34-L60), [share_intent_port.dart](lib/src/domain/intents/share_intent_port.dart#L3-L11)

## The Five Steps at a Glance

The flowchart below is the whole page in one picture. Read it top to bottom: each box is a section, the two diamonds are the only decisions you must make (which platform you target, and how you construct the service), and the final box is the verification that closes the loop.

```mermaid
flowchart TD
    S1["1. Add dependency<br/>zuraffa_intents: ^7.6.1"] --> S2["2. Construct the facade<br/>ShareIntentService"]
    S2 --> D1{"Which platform?"}
    D1 -->|Android| S3A["3a. Manifest intent-filter<br/>ACTION_SEND / SEND_MULTIPLE"]
    D1 -->|iOS / macOS| S3B["3b. Share Extension +<br/>ShareMedia-URL scheme + AppGroupId"]
    S3A --> S4["4. Handle the first share<br/>boot read + stream listen"]
    S3B --> S4
    S4 --> S5["5. Verify<br/>flutter run / in-memory demo"]
    S5 --> DONE["First share handled"]
```

Sources: [README.md](README.md#L42-L71), [example/README.md](example/README.md#L20-L39)

## Step 1 — Add the Dependency

Add the package to your app's `pubspec.yaml` under `dependencies`, then run `flutter pub get`. The caret constraint form is what the project's own README shows; a caret on any `7.x` release resolves to the current published version, so `^7.6.1` and the README's `^7.3.8` both land on today's build.

```yaml
dependencies:
  flutter:
    sdk: flutter
  zuraffa_intents: ^7.6.1
  get_it: ^9.3.0   # only if you use registerShareIntentDependencies (Step 2C)
```

Sources: [README.md](README.md#L42-L47), [pubspec.yaml](pubspec.yaml#L4), [pubspec.yaml](pubspec.yaml#L34)

The single `pubspec.yaml` `flutter.plugin` block is what makes one package cover all three platforms — there are no federated `…_android` / `…_ios` packages to add, which is the most visible difference from the plugin this replaces. Android binds `package: dev.zuraffa.zuraffa_intents` with `pluginClass: ZuraffaIntentsPlugin`; iOS and macOS each bind the same `pluginClass` plus a podspec path that exists on disk.

| Platform | Declared in | Binding |
| --- | --- | --- |
| Android | `pubspec.yaml` | `package: dev.zuraffa.zuraffa_intents`, `pluginClass: ZuraffaIntentsPlugin` |
| iOS | `pubspec.yaml` | `pluginClass: ZuraffaIntentsPlugin`, `podspec: ios/zuraffa_intents.podspec` |
| macOS | `pubspec.yaml` | `pluginClass: ZuraffaIntentsPlugin`, `podspec: macos/zuraffa_intents.podspec` |
| web / Linux / Windows | — | not declared; no surface, no dead registration code |

Sources: [pubspec.yaml](pubspec.yaml#L18-L29), [specs/002-publishable-plugin/spec.md](specs/002-publishable-plugin/spec.md#L180-L188), [CHANGELOG.md](CHANGELOG.md#L113-L115)

## Step 2 — Construct the Facade (Three Styles, One Contract)

`ShareIntentService` exposes exactly two public fields (`port`, `senderPort`), one generative constructor, one factory, and six forwarding methods. The generative constructor's defaults are the single most useful thing to internalise: `ShareIntentService()` with no arguments binds the **pure-Dart in-memory adapters**, which is the test/dev driver, not the device driver. The factory `ShareIntentService.platform()` binds the **method-channel driver** for receiving and the **`share_plus`-wrapping driver** for sending — this is the one you want in a real app.

| Style | Code | Inbound port | Outbound port | Use it when |
| --- | --- | --- | --- | --- |
| A — platform factory | `ShareIntentService.platform()` | `MethodChannelShareIntentPort` | `SharePlusShareSenderPort` | you want the real native share pipeline, no DI container |
| B — direct construction | `ShareIntentService()` | `InMemoryShareIntentAdapter` | `InMemoryShareSenderAdapter` | widget tests, previews, demo mode |
| C — composition root | `registerShareIntentDependencies(getIt)` then `getIt<ShareIntentService>()` | `MethodChannelShareIntentPort` (lazy singleton) | `SharePlusShareSenderPort` (lazy singleton) | the app already uses GetIt, or you want to swap ports in tests |

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L34-L60), [README.md](README.md#L73-L92)

Style A in full — this is the shortest path to a working app, and it is what the rest of this page assumes:

```dart
import 'package:zuraffa_intents/zuraffa_intents.dart';

final intents = ShareIntentService.platform();
```

Sources: [README.md](README.md#L49-L52), [share_intent_service.dart](lib/src/share_intent_service.dart#L56-L60)

Style C in full — the composition root registers three lazy singletons (inbound port, outbound port, service bound to both), so repeated resolution yields the *identical* instances. `main()` must call `WidgetsFlutterBinding.ensureInitialized()` first, because the channels are established during resolution. The identity guarantee is not incidental; it is pinned by a test that resolves each binding twice and asserts `identical(...)`.

```dart
import 'package:get_it/get_it.dart';
import 'package:zuraffa_intents/zuraffa_intents.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerShareIntentDependencies(GetIt.instance);
  final intents = GetIt.instance<ShareIntentService>();
  runApp(MyApp(intents: intents));
}
```

Sources: [example/lib/main.dart](example/lib/main.dart#L31-L39), [share_intent_service.dart](lib/src/share_intent_service.dart#L121-L150), [test/platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L650-L664)

Both platform-bound styles accept an optional `BinaryMessenger` — `ShareIntentService.platform(binaryMessenger: …)` or `registerShareIntentDependencies(getIt, binaryMessenger: …)` — which routes the underlying channels over a custom messenger. You need this only for tests or background isolates; on a normal app start, omit it and the default messenger is used.

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L52-L60), [share_intent_service.dart](lib/src/share_intent_service.dart#L131-L137)

## Step 3 — Complete the Native Wiring for Your Platform

The Dart side is done, but a share can only reach your app if the OS knows your app accepts shares. This step is platform-specific and is the most common reason a correct-looking implementation receives nothing.

**Android** needs an `<intent-filter>` on the activity that receives the share, and the activity must be `singleTop` so a share arriving while the app is already running is delivered as `onNewIntent` rather than a fresh activity. The plugin's Kotlin half reads the activity intent on launch and on `onNewIntent`, and it resolves the receiving activity for donated shortcuts as `<packageName>.MainActivity` — so keep the activity name `MainActivity` unless you also change that resolution.

```xml
<activity android:name=".MainActivity" android:exported="true"
          android:launchMode="singleTop">
  <intent-filter>
    <action android:name="android.intent.action.SEND"/>
    <action android:name="android.intent.action.SEND_MULTIPLE"/>
    <category android:name="android.intent.category.DEFAULT"/>
    <data android:mimeType="text/plain"/>
    <data android:mimeType="image/*"/>
    <data android:mimeType="video/*"/>
  </intent-filter>
</activity>
```

Sources: [example/android/app/src/main/AndroidManifest.xml](example/android/app/src/main/AndroidManifest.xml#L6-L38), [ZuraffaIntentsPlugin.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/ZuraffaIntentsPlugin.kt#L50-L56), [ZuraffaIntentsPlugin.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/ZuraffaIntentsPlugin.kt#L94-L121)

**iOS and macOS** receive shares through a **Share Extension** target that hands the payload to the host app, plus two `Info.plist` facts: a share URL scheme of the form `ShareMedia-<bundleId>` (the Swift plugin matches exactly this prefix, or a `file://` URL), and an `AppGroupId` key naming the shared `UserDefaults` suite the extension writes into — defaulting to `group.<bundleId>` when the key is absent. The plugin's own README is explicit that this flow is unchanged from the source plugin, and the bundled example does not carry those entries in its checked-in `Info.plist`, which is why the example points Apple-platform users at either the extension setup or the in-memory demo.

| Platform | What the OS needs | Where the plugin consumes it |
| --- | --- | --- |
| Android | `ACTION_SEND` / `ACTION_SEND_MULTIPLE` intent filter, `singleTop` launch mode | `onAttachedToActivity` (boot) and `onNewIntent` (live) |
| iOS | Share Extension + `ShareMedia-<bundleId>` URL scheme + `AppGroupId` | `handleUrl` buffers the payload; scene/app open-URL hooks |
| macOS | Share Extension + same scheme and `AppGroupId` convention | `handleOpenURLs:` (explicitly `@objc`-pinned) and `openFile(s)` |

Sources: [README.md](README.md#L145-L155), [ZuraffaIntentsPlugin.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L54-L58), [ZuraffaIntentsPlugin.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L184-L216), [ZuraffaIntentsPlugin.swift](macos/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L66-L81)

## Step 4 — Handle Your First Share

Now the handler. The canonical shape is three lines of wiring and one function: read the boot-time share, reset it once consumed, and subscribe to the live stream. The read is **repeatable until you reset** — the same payload comes back on every call, and `resetInitialSharedMedia()` is the explicit, idempotent anti-duplicate-handling switch. The stream is **broadcast**: every listener sees every share emitted after it subscribed, and nothing from before is replayed.

```dart
import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:zuraffa_intents/zuraffa_intents.dart';

late final StreamSubscription<SharedMedia> _subscription;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final intents = ShareIntentService.platform();

  // 1. The launch share: read repeatably, reset when consumed.
  final boot = await intents.getInitialSharedMedia();
  if (boot != null) {
    handleShare(boot);
    await intents.resetInitialSharedMedia();
  }

  // 2. Live shares while the app runs.
  _subscription = intents.sharedMediaStream.listen(handleShare);

  runApp(const MyApp());
}

void handleShare(SharedMedia media) {
  final text = media.content;                       // null when only files came
  final files = media.attachments
      ?.where((a) => a.type == SharedAttachmentType.image)
      .map((a) => a.path)
      .toList();
  // …do something with text and files…
}
```

Sources: [README.md](README.md#L49-L62), [share_intent_service.dart](lib/src/share_intent_service.dart#L62-L89), [share_intent_port.dart](lib/src/domain/intents/share_intent_port.dart#L12-L39)

Two contract details decide whether your handler is correct or merely plausible. First, **`SharedMedia.content` is nullable and attachments are a separate list** — a share of a single image arrives with `content == null` and one `SharedAttachment`; a share of text arrives with `attachments == null`. Second, **attachment paths on iOS/macOS arrive percent-encoded and are decoded for you** behind a platform predicate, so a path like `file:///var/mobile/pic%20name.jpg` reaches your handler as `file:///var/mobile/pic name.jpg` on Apple platforms and stays verbatim elsewhere. You never call `Uri.decodeFull` yourself.

| Field on `SharedMedia` | Type | When it is populated |
| --- | --- | --- |
| `content` | `String?` | text shares (a URL counts as content) |
| `subject` | `String?` | when the sending app supplied a subject |
| `attachments` | `List<SharedAttachment>?` | file/image/video shares; each has `path` + `type` |
| `conversationIdentifier` | `String?` | when the user picked a recorded suggestion |
| `speakableGroupName` | `String?` | the recipient name, when specified |
| `recipientIdentifiers`, `serviceName`, `senderIdentifier`, `imageFilePath` | nullable | iOS-only intent metadata |

Sources: [shared_media.dart](lib/src/domain/entities/shared_media/shared_media.dart#L8-L42), [shared_attachment.dart](lib/src/domain/entities/shared_attachment/shared_attachment.dart#L8-L16), [shared_attachment_type.dart](lib/src/domain/entities/enums/shared_attachment_type.dart#L4-L9)

The before/after table below is the single most valuable habit to take from this page: the naive one-shot read silently loses the launch share on any re-entry, while the read-reset pair is what the contract actually promises.

| Naive first attempt | Contract-correct version |
| --- | --- |
| `final m = await intents.getInitialSharedMedia();` and never reset | read, handle, then `await intents.resetInitialSharedMedia();` |
| second `getInitialSharedMedia()` assumed to return `null` | second read returns the *same* media until you reset |
| reset assumed to throw when nothing is stored | reset is idempotent; a second reset completes normally |
| subscribing after `await`ing the boot read | subscribe in the same `main()`; pre-subscription events are never replayed |

Sources: [specs/001-intents-port/spec.md](specs/001-intents-port/spec.md#L41-L54), [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L102-L112)

Remember to cancel the subscription in `dispose()` if you subscribe inside a widget rather than in `main()` — the example app does exactly that, cancelling in `dispose()` and re-binding when the driver is swapped.

Sources: [example/lib/main.dart](example/lib/main.dart#L88-L96), [example/lib/main.dart](example/lib/main.dart#L163-L171)

## Step 5 — Verify It Works

Run the app on a real device with `flutter run`, then share something into it from another app. If you do not have a share sheet handy — or you are on macOS without the extension configured — flip the example's **in-memory demo** switch: it swaps the platform driver for `InMemoryShareIntentAdapter`, whose producer side (`storeInitial`, `emit`) lets you simulate a boot share and a live share from the UI, exercising the identical receive path in pure Dart.

```sh
flutter pub get
flutter run          # pick an android / ios / macos device
flutter analyze
flutter test         # the repo's own gate: 59 behaviors
```

Sources: [README.md](README.md#L171-L179), [example/README.md](example/README.md#L20-L25), [in_memory_share_intent_adapter.dart](lib/src/data/intents/in_memory_share_intent_adapter.dart#L29-L37)

The end-to-end proof already exists in the example's widget test, and it is worth reading as executable documentation: it pumps the app over the in-memory driver, simulates a boot share, asserts the reset clears it, emits a live share into the feed, and records a sent message with all four arguments. A second test mocks the platform channel to reply `null` and asserts the app surfaces a `channel-error` banner instead of crashing — which is exactly the failure mode you will see if a native half is missing.

Sources: [example/test/widget_test.dart](example/test/widget_test.dart#L12-L59), [example/test/widget_test.dart](example/test/widget_test.dart#L61-L83)

## Troubleshooting the First Run

| Symptom | Most likely cause | Fix |
| --- | --- | --- |
| `PlatformException: channel-error` in the error banner | a native half did not answer (channel missing) | check the platform wiring in Step 3; on iOS/macOS confirm the Share Extension is present |
| App never appears in the share sheet (Android) | missing `ACTION_SEND` intent filter | add the filter from Step 3 and rebuild |
| Nothing arrives on iOS/macOS | no Share Extension / wrong URL scheme / missing `AppGroupId` | register `ShareMedia-<bundleId>` and the shared app-group suite |
| Launch share handled twice | no `resetInitialSharedMedia()` after handling | add the reset; reads are repeatable by design |
| Live share missed | subscription attached after the event | subscribe in `main()`; the stream never replays |
| Attachment path looks percent-encoded | non-Apple platform, or predicate overridden | expected off Apple platforms; decoding is automatic on iOS/macOS |
| Send resolves `failure` | the outbound seam's single error path | a send never throws; check arguments and platform support |

Sources: [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L47-L50), [example/test/widget_test.dart](example/test/widget_test.dart#L61-L83), [share_sender_port.dart](lib/src/domain/outbound/share_sender_port.dart#L25-L28)

## Where to Go Next

You now have a running share handler. Follow the catalog in order to deepen each piece: [Receiving the Boot-Time Initial Share, Repeatably Until Reset](3-receiving-the-boot-time-initial-share-repeatably-until-reset) for the launch payload's full lifecycle, then [Consuming Live Shares from the Broadcast Stream](4-consuming-live-shares-from-the-broadcast-stream) for subscription lifetime and identity, then [Recording Sent Messages to Drive Share-Menu Suggestions](5-recording-sent-messages-to-drive-share-menu-suggestions) and [Sending Text and Files Through the Native Share Surface](6-sending-text-and-files-through-the-native-share-surface) for the two remaining operations.

When you want the setup detail behind Step 3 or a repeatable local gate, read [Running the Example App in Platform and In-Memory Modes](7-running-the-example-app-in-platform-and-in-memory-modes) and [Local Verification and CI Parity with scripts/local_ci.sh](9-local-verification-and-ci-parity-with-scripts-local_ci-sh); if you are arriving from the old plugin, [Migrating from zikzak_share_handler](8-migrating-from-zikzak_share_handler) maps every call one-to-one. For the *why* behind the constructor choice in Step 2, continue with [Two Seams, One Facade: Port/Adapter Architecture Explained](10-two-seams-one-facade-port-adapter-architecture-explained) and [Composition Root and Lazy-Singleton Dependency Injection](11-composition-root-and-lazy-singleton-dependency-injection), and return to the [Overview](1-overview-the-inter-app-share-seam-for-the-zuraffa-ecosystem) whenever you need the map rather than the steps.