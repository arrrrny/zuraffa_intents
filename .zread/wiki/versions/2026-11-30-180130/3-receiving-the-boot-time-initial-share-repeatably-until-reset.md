When another app shares text, a file, or a conversation into your app, the operating system may start your process *because* of that share. This page covers exactly one delivery path: the **boot-time initial share** — how to read it, why reads are repeatable, and how the explicit reset turns the read into a single-handling guarantee. Everything here applies to the shared `SharedMedia` payload delivered over the `ShareIntentPort` seam, whether the driver behind it is the real native plugin or the pure-Dart in-memory adapter used in tests.

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L20-L64), [spec.md](specs/001-intents-port/spec.md#L22-L39)

## The Contract: Read as Often as You Like, Reset Once

The plugin's contract has three guarantees, and the second one is the one beginners trip over: **nothing is auto-consumed**. A read does not remove the value, so two reads in a row hand back the same stored share; only `resetInitialSharedMedia()` clears it, and calling that reset twice is harmless. On a boot where nothing was shared, the read answers `null` immediately rather than waiting or throwing.

```mermaid
stateDiagram-v2
    [*] --> Empty: boot with nothing shared
    [*] --> Stored: native side buffers the boot share
    Stored --> Stored: getInitialSharedMedia()
    Stored --> Empty: resetInitialSharedMedia()
    Empty --> Empty: getInitialSharedMedia() returns null
    Empty --> Empty: resetInitialSharedMedia() is a no-op
```

| Guarantee | What you observe | Where it is specified |
| --- | --- | --- |
| **Repeatable reads** | every `getInitialSharedMedia()` before a reset returns the stored media | spec 001 FR-006, acceptance scenario 1 |
| **Explicit reset** | after `resetInitialSharedMedia()`, reads return `null` | spec 001 FR-006, acceptance scenario 2 |
| **Idempotent reset** | a second reset completes without error | spec 001 FR-006, acceptance scenario 2 |
| **Fresh state** | a boot with no share reads `null` at once | spec 001 FR-006, acceptance scenario 3 |

The design intent is anti-duplicate handling: the plugin deliberately does *not* guess when you are done with the share, so re-reads can never lose it, and duplicate handling is prevented by your one reset call rather than by the framework. The spec lists auto-consume semantics as explicitly out of scope for this reason.

Sources: [spec.md](specs/001-intents-port/spec.md#L41-L54), [spec.md](specs/001-intents-port/spec.md#L186-L192), [spec.md](specs/001-intents-port/spec.md#L261-L264)

## Step 0 — Get a Service Instance

Two constructors cover every case, and both expose the identical `getInitialSharedMedia` / `resetInitialSharedMedia` pair because the facade is a thin delegate over the registered port.

```dart
import 'package:zuraffa_intents/zuraffa_intents.dart';

// Real device: the method-channel driver talks to the native plugin.
final intents = ShareIntentService.platform();

// Tests / previews: the pure-Dart adapter, seeded via storeInitial().
final memory = ShareIntentService();
```

| Constructor | Inbound port | Use it when |
| --- | --- | --- |
| `ShareIntentService.platform()` | `MethodChannelShareIntentPort` | your app runs on Android, iOS, or macOS |
| `ShareIntentService()` | `InMemoryShareIntentAdapter` | unit tests, widget tests, demo mode |
| `registerShareIntentDependencies(getIt)` + `getIt<ShareIntentService>()` | `MethodChannelShareIntentPort` (lazy singleton) | you prefer dependency injection in `main()` |

If you resolve the service through `GetIt`, repeated resolution yields the *same* service and the same port instance, which matters because the live stream is a lazy singleton on that port — but the initial-share read itself is stateless and safe to call from anywhere.

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L48-L60), [share_intent_service.dart](lib/src/share_intent_service.dart#L134-L150), [u9_test.dart](test/tdd/001-intents-port/u9_test.dart#L65-L76)

## Step 1 — Read the Boot Share

The read is a plain `Future<SharedMedia?>`. Call it once during startup (for example in `initState`), and call it again whenever you want to re-inspect what the native side is still holding.

```dart
Future<void> readBootShare() async {
  try {
    final SharedMedia? boot = await intents.getInitialSharedMedia();
    if (boot == null) return;           // nothing was shared into this launch
    await handleShare(boot);            // your own handling logic
  } on PlatformException catch (error) {
    // error.code is 'channel-error' or the native error code, verbatim
  }
}
```

`null` is a first-class answer, not a failure: it means "this launch was not started by a share, or the share was already reset". Only a `PlatformException` signals a transport problem, and the facade never wraps or swallows it — a port-thrown error surfaces as the identical object.

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L62-L64), [intents_suite_test.dart](test/intents_suite_test.dart#L409-L437), [README.md](README.md#L49-L59)

## Step 2 — Reset After You Have Finished Handling

This is the step that makes handling single-shot. Pair the read with a reset *after* your handling completes, so a crash mid-handling leaves the share readable on the next launch.

| Without the reset | With the reset |
| --- | --- |
| every re-read returns the share again | the first read after reset returns `null` |
| a hot restart or a second entry point can handle the same share twice | handling happens once per boot |
| no way to distinguish "already handled" from "new" | `null` becomes your "already handled" signal |

```dart
final boot = await intents.getInitialSharedMedia();
if (boot != null) {
  await handleShare(boot);
  await intents.resetInitialSharedMedia();   // idempotent: safe to call twice
}
```

The reset sends a null payload over its own pigeon channel and completes normally on a null result; error and missing-channel replies follow the same mapping as the read.

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L82-L84), [spec.md](specs/002-publishable-plugin/spec.md#L231-L233), [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L91-L100)

## What Happens Under the Hood

The facade call becomes one `BasicMessageChannel` request on the pigeon channel `dev.flutter.pigeon.ZuraffaIntentsApi.getInitialSharedMedia`, and the reply envelope decides the outcome. Learning to read this table removes most "why did I get null / an exception" confusion.

```mermaid
flowchart TD
    A["getInitialSharedMedia()"] --> B["BasicMessageChannel.send(null)"]
    B --> C{"reply"}
    C -->|"null reply"| D["PlatformException('channel-error')"]
    C -->|"error map"| E["PlatformException(code, message, details)"]
    C -->|"result: null"| F["return null"]
    C -->|"result: SharedMedia"| G["return it unchanged"]
    C -->|"result: wire map"| H["decodeSharedMedia → SharedMedia"]
```

| Reply shape | Meaning | Result for your code |
| --- | --- | --- |
| `{'result': <nine-key wire map>}` | the native side holds a share | a decoded `SharedMedia` |
| `{'result': null}` | nothing stored (fresh boot, or already reset) | `null` |
| `{'error': {'code', 'message', 'details'}}` | the native handler reported a failure | `PlatformException` with those exact fields |
| `null` (no channel) | the native half is not registered | `PlatformException(code: 'channel-error')` |

Decoding runs the attachment paths through `Uri.decodeFull` when the platform is iOS or macOS, which is why an attachment path can look percent-encoded on Apple platforms and plain elsewhere. The channel literals are single-sourced in the Dart wire file and pinned against the Kotlin, Java, and Swift sources by a consistency test, so a rename cannot drift silently.

Sources: [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L35-L70), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L24-L46), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L78-L107), [a7_test.dart](test/tdd/002-publishable-plugin/a7_test.dart#L13-L60)

## Where the Native Side Keeps the Share

Each platform stores the boot share in a plugin field and clears that same field on reset. The interesting part is *when* the field is filled: on a cold start the share arrives before the Dart isolate exists, so the native side buffers it and the live event is dropped — the buffered value is precisely what your first read receives.

```mermaid
sequenceDiagram
    participant Other as Other app
    participant Native as Native plugin
    participant Store as initialMedia
    participant Dart as Your Dart isolate
    Other->>Native: share intent / open URL
    Native->>Store: store media (setInitialData: true)
    Note over Native,Dart: Dart has not booted, eventSink is nil
    Dart->>Native: getInitialSharedMedia over pigeon channel
    Native->>Dart: {result: media}
    Dart->>Dart: decodeSharedMedia → SharedMedia
    Dart->>Native: resetInitialSharedMedia
    Native->>Store: initialMedia = nil
```

| Platform | Storage | Filled when | Cleared by reset |
| --- | --- | --- | --- |
| Android | `initialMedia` field in the Kotlin plugin | `handleIntent(intent, initial = true)` from `onAttachedToActivity` | `initialMedia = null` |
| iOS | `initialMedia` field in the Swift plugin | `handleUrl(url:, setInitialData: true)` from the open-URL / user-activity hooks | `initialMedia = nil` |
| macOS | `initialMedia` field in the Swift plugin | same, with an explicit comment that buffering is what the boot read returns | `initialMedia = nil` |

One platform quirk is worth knowing on Android: if the activity was launched from history (`FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY`), the plugin logs a skip and does not treat the intent as a fresh share, so the boot read answers `null`.

Sources: [ZuraffaIntentsPlugin.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/ZuraffaIntentsPlugin.kt#L94-L103), [ZuraffaIntentsPlugin.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/ZuraffaIntentsPlugin.kt#L123-L155), [ZuraffaIntentsPlugin.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L184-L222), [ZuraffaIntentsPlugin.swift](macos/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L67-L83)

## "Repeatable" Does Not Mean "Identical Object"

A subtle but important distinction for tests: the in-memory adapter returns the *same instance* on every read, so `identical(first, second)` is `true` there and the suite asserts exactly that. On a real device each read crosses the platform channel and decodes a fresh `SharedMedia` from the wire map, so two reads are **value-equal but not identical**. Write assertions against fields (`content`, `attachments`), never against object identity, if the same test must pass in both modes.

Sources: [in_memory_share_intent_adapter.dart](lib/src/data/intents/in_memory_share_intent_adapter.dart#L43-L44), [intents_suite_test.dart](test/intents_suite_test.dart#L264-L284), [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L66-L69)

## Troubleshooting

| Symptom | Likely cause | What to do |
| --- | --- | --- |
| read returns `null` on a launch you believe came from a share | the share was already reset, the app was resumed rather than cold-started, or Android skipped a history launch | use the live stream for warm launches; check the Android "launched from history" log |
| `PlatformException` with code `channel-error` | no native implementation is registered (desktop/web, or the plugin was not added to the platform project) | run on Android/iOS/macOS, or inject `InMemoryShareIntentAdapter` |
| `PlatformException` with a native code such as `NATIVE_ERR` | the native handler replied with an error envelope | read `message` and `details`; they are forwarded verbatim |
| the same share handled twice | no `resetInitialSharedMedia()` after handling | add the reset at the end of your handling path |
| attachment path looks percent-encoded | expected on iOS/macOS | the codec decodes it for you; do not double-decode |

Sources: [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L47-L59), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L41-L46), [ZuraffaIntentsPlugin.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/ZuraffaIntentsPlugin.kt#L96-L102)

## See It Working in the Example App

The example app reads the boot share in `initState` and exposes both operations as buttons on the "Boot-time initial share" card: the refresh icon re-runs `getInitialSharedMedia` (demonstrating repeatability), and the delete icon runs `resetInitialSharedMedia` and then re-reads, so the card flips from the share summary to `nothing stored`. In in-memory demo mode, "Simulate boot share" seeds the adapter so the whole flow can be exercised without an OS share sheet.

Sources: [main.dart](example/lib/main.dart#L98-L117), [main.dart](example/lib/main.dart#L144-L155), [main.dart](example/lib/main.dart#L206-L233)

## Where to Go Next

The boot read and the live stream are complementary halves of the same seam: the boot read answers "why was I started?", the stream answers "what was shared while I am running?". Continue with [Consuming Live Shares from the Broadcast Stream](4-consuming-live-shares-from-the-broadcast-stream) for the subscription side, then [Two Seams, One Facade: Port/Adapter Architecture Explained](10-two-seams-one-facade-port-adapter-architecture-explained) for why the same three methods work unchanged over native and in-memory drivers. For the wire details behind the reply table above, see [Channel Names, Nine-Key Wire Maps, and the Type-Tagged Codec](16-channel-names-nine-key-wire-maps-and-the-type-tagged-codec), [Pigeon Reply Envelopes: Result, Error, and Channel-Error Semantics](17-pigeon-reply-envelopes-result-error-and-channel-error-semantics), and [The Apple Path Decoding Quirk and the kIsWeb Short-Circuit](18-the-apple-path-decoding-quirk-and-the-kisweb-short-circuit).