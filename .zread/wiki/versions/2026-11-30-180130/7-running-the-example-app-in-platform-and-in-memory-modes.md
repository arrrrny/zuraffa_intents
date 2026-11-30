The `example/` directory is not a mock-up — it is a **fully working share-intents app** for Android, iOS, and macOS that exercises every operation the plugin exposes, and it ships with a switch that swaps the real platform driver for a pure-Dart in-memory driver. This page is the guided tour: how to start it, what each region of the screen is wired to, how the two modes differ, and how to drive the entire flow in a test without a device at all. By the end you will be able to run the app, flip between modes deliberately, and read any failure the screen shows you.

Sources: [README.md](example/README.md#L1-L18), [main.dart](example/lib/main.dart#L1-L22)

## What the Example App Proves

The app is a single screen bound to the plugin's composition root, so what you see is the real seam — not a simplified illustration of it. `main()` initializes the Flutter binding, calls `registerShareIntentDependencies(GetIt.instance)`, resolves the service, and hands it to the widget tree. Every card on the screen is a live call into `ShareIntentService`, and every argument the plugin carries is present in the form at the bottom.

| Plugin operation | Where it lives in the app | What you observe |
| --- | --- | --- |
| `getInitialSharedMedia` | The "Boot-time initial share" card, read on start; the refresh icon re-reads | The stored share, or `nothing stored` |
| `resetInitialSharedMedia` | The sweep icon on that same card | The card returns to `nothing stored` |
| `sharedMediaStream` | The "Live share stream" feed | Every incoming share appended, newest first |
| `recordSentMessage` | The four-field form | A `suggestion recorded` snackbar |
| `PlatformException` | The red banner at the top | The verbatim `code=… message=…` |

Sources: [main.dart](example/lib/main.dart#L31-L39), [README.md](example/README.md#L7-L13), [main.dart](example/lib/main.dart#L206-L316)

## The Two Bindings, Side by Side

There is exactly **one decision** behind the mode switch: which `ShareIntentPort` the facade delegates to. `ShareIntentService.platform()` binds the method-channel driver that talks to the native Kotlin/Swift plugins; direct construction (`ShareIntentService()`) binds the pure-Dart `InMemoryShareIntentAdapter`. The app reads that distinction straight off the object — `_demoMode = service.port is InMemoryShareIntentAdapter` — which is why the Simulate buttons appear only in the second mode.

```mermaid
flowchart TD
    A["main()"] --> B["registerShareIntentDependencies(GetIt.instance)"]
    B --> C["GetIt: ShareIntentService (lazy singleton)"]
    C --> D["ShareIntentsPage"]
    D --> E{"App-bar switch: in-memory demo"}
    E -->|"off (default)"| F["GetIt.instance&lt;ShareIntentService&gt;()"]
    F --> G["port = MethodChannelShareIntentPort"]
    G --> H["Native Kotlin / Swift plugin"]
    E -->|"on"| I["ShareIntentService()"]
    I --> J["port = InMemoryShareIntentAdapter"]
    J --> K["Simulate boot share / Simulate live share"]
    H --> L["Four cards + error banner"]
    K --> L
```

| | Platform mode (switch off) | In-memory mode (switch on) |
| --- | --- | --- |
| Construction | `GetIt.instance<ShareIntentService>()` | `ShareIntentService()` |
| Inbound port | `MethodChannelShareIntentPort` | `InMemoryShareIntentAdapter` |
| Outbound port | `SharePlusShareSenderPort` | `InMemoryShareSenderAdapter` |
| Where shares come from | The OS share sheet, via the native plugin | The `storeInitial` / `emit` producer methods |
| Simulate buttons | Hidden | Visible |
| Needs a device | Yes | No — pure Dart |

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L34-L60), [main.dart](example/lib/main.dart#L88-L96), [main.dart](example/lib/main.dart#L179-L193)

## Step 1 — Fetch Dependencies and Pick a Device

Two commands are enough. Run them **inside `example/`**, because the example is its own Flutter project with a `path:` dependency on the package root.

```sh
cd example
flutter pub get
flutter run            # pick an android / ios / macos device
```

The example deliberately ships only three platform folders — `android`, `ios`, and `macos` — so `flutter run` targets one of those. There is no web, Windows, or Linux runner in this project, which is consistent with the package's own platform matrix.

| Platform | Runner present | Receiving real shares |
| --- | --- | --- |
| Android | Yes | Works out of the box — the manifest declares the `ACTION_SEND` filters |
| iOS | Yes | Requires a Share Extension target you add in Xcode |
| macOS | Yes | Requires a Share Extension in `macos/Runner.xcodeproj`, or use in-memory mode |

Sources: [README.md](example/README.md#L20-L39), [.metadata](example/.metadata#L10-L27), [pubspec.yaml](pubspec.yaml#L18-L30)

## Step 2 — Read the Screen

The body is a `ListView` of four regions, and each one carries a stable `Key` so tests (and you, in the Flutter DevTools widget inspector) can address it precisely. Learning the keys is the fastest way to reason about what the app is doing.

| Region | Key(s) | Notes |
| --- | --- | --- |
| Error banner | `error-banner` | Only rendered when `_error != null`; text is `code=… message=…` |
| Boot-time card | `initial-share`, `refresh-initial`, `reset-initial` | Subtitle summarizes content plus attachment count |
| Simulate row | `simulate-initial`, `simulate-live` | Rendered only when `_demoMode` is true |
| Live stream | `event-<index>` | Header shows the running event count |
| Record form | `field-conversation-id`, `field-conversation-name`, `field-conversation-image`, `field-service-name`, `record-button` | Defaults are `conv-9` and `Mom` |

Sources: [main.dart](example/lib/main.dart#L198-L249), [main.dart](example/lib/main.dart#L250-L316), [main.dart](example/lib/main.dart#L75-L79)

## Step 3 — Exercise Platform Mode

With the switch off, the app is talking to the native side. On **Android** this needs no setup at all: the example manifest declares `android.intent.action.SEND` and `SEND_MULTIPLE` filters for `text/plain`, `image/*`, and `video/*` on `.MainActivity` with `launchMode="singleTop"`, so the app appears in the system share sheet and the plugin reads the activity intent at launch and on `onNewIntent`. On **iOS and macOS** the example does not register a share URL scheme or a Share Extension, so a real share-sheet round trip requires you to add that target yourself; until then, in-memory mode is the intended way to explore the API surface on those platforms.

| Platform | Setup the example already has | What you must add for real shares |
| --- | --- | --- |
| Android | `ACTION_SEND` / `ACTION_SEND_MULTIPLE` intent filters, `singleTop` activity | Nothing |
| iOS | Standard `Runner` project and `Info.plist` | A Share Extension target that forwards to `ZuraffaIntentsPlugin` |
| macOS | Sandboxed `DebugProfile.entitlements` | A Share Extension in `macos/Runner.xcodeproj` |

Sources: [AndroidManifest.xml](example/android/app/src/main/AndroidManifest.xml#L27-L37), [build.gradle.kts](example/android/app/build.gradle.kts#L7-L30), [README.md](example/README.md#L27-L39), [DebugProfile.entitlements](example/macos/Runner/DebugProfile.entitlements#L1-L12)

## Step 4 — Flip the In-Memory Demo Switch

Toggling the app-bar switch does four things in one `setState`: it rebinds the service, clears the event feed, and re-reads the boot share. Because the producer side of the in-memory adapter is exposed as ordinary Dart methods, the Simulate buttons let you play the OS's role — `storeInitial` seeds the boot-time share and `emit` pushes a live event onto the broadcast stream.

```dart
void _simulateInitialShare() {
  final port = _service.port as InMemoryShareIntentAdapter;
  port.storeInitial(SharedMedia(
    content: 'Check this out',
    attachments: [
      SharedAttachment(path: '/tmp/pic.jpg', type: SharedAttachmentType.image),
    ],
  ));
  _readInitialShare();
}

void _simulateLiveShare() {
  (_service.port as InMemoryShareIntentAdapter)
      .emit(SharedMedia(content: 'hello from the share sheet'));
}
```

| Action | In-memory effect | What the screen shows |
| --- | --- | --- |
| Simulate boot share | `storeInitial(media)` then a re-read | The boot card fills with `Check this out — 1 attachment(s)` |
| Reset (sweep icon) | `_initialSharedMedia = null` | Back to `nothing stored` |
| Simulate live share | `emit(media)` | A new row at the top of the feed |
| Record sent message | Appends to `sentMessageRecords` | `suggestion recorded` snackbar |

Sources: [main.dart](example/lib/main.dart#L142-L161), [main.dart](example/lib/main.dart#L179-L193), [in_memory_share_intent_adapter.dart](lib/src/data/intents/in_memory_share_intent_adapter.dart#L29-L41)

## Step 5 — Drive the Whole Flow Without a Device

The example's widget test is the executable documentation of the app: it constructs `ShareIntentsApp(initialService: ShareIntentService(port: adapter))` and drives boot → reset → live event → record entirely in pure Dart. The second test in the same file proves the failure path by mocking the Pigeon channel to reply `null`, which the driver maps to the canonical `channel-error` — the banner you would see on a device whose native half is missing.

```sh
cd example
flutter test
```

| Test | Setup | Assertion |
| --- | --- | --- |
| Full flow | `InMemoryShareIntentAdapter` injected as the port | Boot card, reset contract, live feed, and all four recorded arguments |
| Missing native half | Mock handler on `dev.flutter.pigeon.ZuraffaIntentsApi.getInitialSharedMedia` returning `null` | `error-banner` exists and contains `channel-error` |

Sources: [widget_test.dart](example/test/widget_test.dart#L11-L59), [widget_test.dart](example/test/widget_test.dart#L61-L83), [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L61-L70)

## Troubleshooting

| Symptom | Likely cause | What to check |
| --- | --- | --- |
| `nothing stored` and the app never appears in the iOS/macOS share sheet | No Share Extension / URL scheme registered in the example | Flip the in-memory switch, or add the extension target |
| Red banner reading `code=channel-error` | The channel could not be established — no native half answered | Confirm you are on Android/iOS/macOS, not a desktop or web target |
| No Simulate buttons | The switch is off, so the port is the platform driver | Turn on `in-memory demo` |
| Toggling the switch throws | The "off" branch resolves `GetIt.instance<ShareIntentService>()` | `main()` must have run `registerShareIntentDependencies` |
| `flutter run` has no valid device | The example ships only `android`, `ios`, `macos` runners | Pick one of those, or use in-memory mode in a widget test |
| Recorded arguments look wrong | The form maps `conversationName` → `speakableGroupName` and `conversationImageFilePath` → `imageFilePath` | Read the recorded `SharedMedia`, not the raw field text |
| Test cannot find the record button | It sits below the fold in the `ListView` | Scroll to `record-button` first, as the widget test does |

Sources: [main.dart](example/lib/main.dart#L98-L117), [main.dart](example/lib/main.dart#L179-L193), [share_intent_service.dart](lib/src/share_intent_service.dart#L134-L150), [in_memory_share_intent_adapter.dart](lib/src/data/intents/in_memory_share_intent_adapter.dart#L46-L61), [widget_test.dart](example/test/widget_test.dart#L38-L52)

## Next Steps

You can now run the example in both modes and read its screen with confidence. Continue with [Receiving the Boot-Time Initial Share, Repeatably Until Reset](3-receiving-the-boot-time-initial-share-repeatably-until-reset) and [Consuming Live Shares from the Broadcast Stream](4-consuming-live-shares-from-the-broadcast-stream) to turn what you just clicked into code in your own app, or move to [Migrating from zikzak_share_handler](8-migrating-from-zikzak_share_handler) if you are replacing an existing integration. For the design behind the switch, see [Two Seams, One Facade: Port/Adapter Architecture Explained](10-two-seams-one-facade-port-adapter-architecture-explained) and [In-Memory Adapters as Pure-Dart Test Doubles](22-in-memory-adapters-as-pure-dart-test-doubles); to verify the package itself before publishing, follow [Local Verification and CI Parity with scripts/local_ci.sh](9-local-verification-and-ci-parity-with-scripts-local_ci-sh).