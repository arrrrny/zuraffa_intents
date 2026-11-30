`zuraffa_intents` is the **drop-in replacement** for `zikzak_share_handler`: the entity names, the nine-field media shape, the four `recordSentMessage` arguments, and the wire contract all survive the move, so a migration is mostly a change of *entry point* rather than a rewrite of your data model. This page is the operational guide for that move — what changes line by line, what deliberately does not change, which native setup you can copy verbatim, and how to prove the ported app behaves the way the old one did. It assumes you already have a working `zikzak_share_handler` integration and an intermediate comfort with Flutter plugin wiring.

Sources: [README.md](README.md#L22-L27), [README.md](README.md#L128-L143), [CHANGELOG.md](CHANGELOG.md#L91-L97)

## What Actually Changes, and What Does Not

The migration has exactly **four moving parts**: the dependency set, the object you call methods on, the mutability of the entities, and the mechanism you use to swap implementations in tests. Everything else — payload fields, argument names, error type, per-platform OS setup — is preserved by design, because the native trees here are a systematic rename of the source plugin's proven Android/iOS/macOS code rather than a new native surface.

Sources: [specs/002-publishable-plugin/spec.md](specs/002-publishable-plugin/spec.md#L302-L311), [README.md](README.md#L140-L143)

```mermaid
flowchart TD
    A["zikzak_share_handler app"] --> B["1. Dependency set<br/>federated packages -&gt; one package"]
    B --> C["2. Entry point<br/>ShareHandler.instance -&gt; ShareIntentService"]
    C --> D["3. Entities<br/>mutable fields -&gt; immutable + copyWith"]
    D --> E["4. Test seam<br/>platform_interface swap -&gt; port binding"]
    E --> F["Native OS setup<br/>UNCHANGED"]
    F --> G["Verify: boot share + stream + record"]
```

Sources: [README.md](README.md#L128-L155), [pubspec.yaml](pubspec.yaml#L18-L38)

| Concern | zikzak_share_handler | zuraffa_intents | Migration effort |
| --- | --- | --- | --- |
| Packages | federated (`…_android`, `…_ios`, …) | one package, three platforms declared in a single `flutter.plugin` block | delete lines |
| Entry point | `ShareHandler.instance` singleton | `ShareIntentService.platform()`, direct construction, or GetIt resolution | rename + one import |
| Inbound API | `getInitialSharedMedia`, `sharedMediaStream`, `recordSentMessage`, `resetInitialSharedMedia` | identical names, identical signatures | none |
| Entities | `SharedMedia`, `SharedAttachment`, `SharedAttachmentType` | same names, same nine fields, now immutable zorphy entities with JSON round-trips | adapt mutating code |
| Test double | `platform_interface` instance swap | `ShareIntentPort` / `ShareSenderPort` binding, or inject a port | rewire |
| Errors | `PlatformException` | `PlatformException`, including code `channel-error` | none |
| Outbound send | not in scope | `shareText` / `shareFiles` over `ShareSenderPort` | new capability |

Sources: [README.md](README.md#L130-L138), [pubspec.yaml](pubspec.yaml#L18-L29), [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L47-L59)

## Step 1 — Swap the Dependency Set

Remove the old plugin *and* its companion packages, then add the single package. The current published version is **7.6.1**; the README's install snippet still shows `^7.3.8`, and a caret on any `7.x` resolves to today's build either way.

```yaml
# before
dependencies:
  zikzak_share_handler: ^x.y.z
  zikzak_share_handler_android: ^x.y.z
  zikzak_share_handler_ios: ^x.y.z

# after
dependencies:
  zuraffa_intents: ^7.6.1
  get_it: ^9.3.0   # only if you resolve the service through the composition root
```

Sources: [pubspec.yaml](pubspec.yaml#L4), [pubspec.yaml](pubspec.yaml#L31-L38), [README.md](README.md#L42-L47)

Two dependency facts are worth internalising before you run `flutter pub get`. First, the package's own `flutter.plugin` block is what makes one artifact cover Android, iOS, and macOS — there is no federated companion to version-match, and no `…_web` / `…_linux` / `…_windows` surface at all, since those platforms were dropped from the product scope. Second, `share_plus` is now an **internal** implementation detail of the send seam, so an app that adopts `shareText`/`shareFiles` can drop its own `share_plus` dependency rather than adding one.

Sources: [pubspec.yaml](pubspec.yaml#L18-L35), [specs/002-publishable-plugin/spec.md](specs/002-publishable-plugin/spec.md#L306-L311), [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L8-L23)

## Step 2 — Replace the Entry Point

The singleton becomes a facade over two ports. `ShareIntentService.platform()` binds the method-channel driver for receiving and the `share_plus`-wrapping driver for sending; the bare constructor `ShareIntentService()` binds the pure-Dart in-memory adapters, which is the test and demo driver, **not** the device driver. Picking the wrong one is the single most common migration mistake, because a bare constructor compiles, runs, and silently never receives an OS share.

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L34-L60), [share_intent_service.dart](lib/src/share_intent_service.dart#L62-L89)

| Before | After |
| --- | --- |
| `final h = ShareHandler.instance;` | `final intents = ShareIntentService.platform();` |
| `await h.getInitialSharedMedia()` | `await intents.getInitialSharedMedia()` |
| `h.sharedMediaStream.listen(onShare)` | `intents.sharedMediaStream.listen(onShare)` |
| `await h.recordSentMessage(conversationIdentifier: …, conversationName: …, conversationImageFilePath: …, serviceName: …)` | identical call on `intents` |
| `await h.resetInitialSharedMedia()` | `await intents.resetInitialSharedMedia()` |
| `SharedMedia` / `SharedAttachment` / `SharedAttachmentType` | same names, imported from the same single library |

Sources: [README.md](README.md#L130-L136), [share_intent_service.dart](lib/src/share_intent_service.dart#L91-L118), [zuraffa_intents.dart](lib/zuraffa_intents.dart#L25-L35)

The behavioural contracts you were relying on are carried over verbatim, and they are documented on the port itself rather than only in the README: initial-share reads are **repeatable until you explicitly reset**, the reset is idempotent, a fresh boot with nothing shared returns `null` immediately, and the stream is a broadcast stream whose instance is stable across accesses, with pre-subscription events not replayed.

Sources: [share_intent_port.dart](lib/src/domain/intents/share_intent_port.dart#L11-L39), [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L102-L112)

## Step 3 — Keep the Entities, Drop the Mutators

The three entity names and all nine `SharedMedia` fields are unchanged, but the classes are now zorphy-generated **immutable** entities: every field is `final`, construction is through the generated constructor, and the only way to "modify" a payload is `copyWith` / `copyWithField`, which returns a new instance and treats a `null` argument as "keep the current value". Migration code that assigned to `media.content` or appended to `media.attachments` in place will no longer compile, and that compile error is the intended signal.

Sources: [shared_media.dart](lib/src/domain/entities/shared_media/shared_media.dart#L10-L42), [shared_media.zorphy.dart](lib/src/domain/entities/shared_media/shared_media.zorphy.dart#L12-L71), [README.md](README.md#L136)

| Field group | Fields | Notes for the port |
| --- | --- | --- |
| Attachments | `attachments` (`List<SharedAttachment>?`) | each attachment is `{path, type}`; `type` is the declaration-order enum |
| Conversation | `conversationIdentifier`, `speakableGroupName` | `speakableGroupName` is the recipient name; also the record-side carrier for `conversationName` |
| Content | `content`, `subject` | a URL counts as content |
| iOS-only | `recipientIdentifiers`, `serviceName`, `senderIdentifier`, `imageFilePath` | nullable elements are part of the wire shape |

Sources: [shared_media.dart](lib/src/domain/entities/shared_media/shared_media.dart#L12-L41), [shared_attachment.dart](lib/src/domain/entities/shared_attachment/shared_attachment.dart#L9-L16)

The attachment vocabulary is `image, video, audio, file`, and its **declaration order is the wire vocabulary**: the codec encodes a type as its index, so appending a value is safe while reordering is a breaking change. If your app persists attachment types as integers, keep the existing order in any mirrored enum.

Sources: [shared_attachment_type.dart](lib/src/domain/entities/enums/shared_attachment_type.dart#L4-L9), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L48-L52)

Because the entities are `json_serializable`-generated with `checked: true`, `SharedMedia.fromJson` / `toJson` and `SharedAttachment.fromJson` / `toJson` are available for free — a useful landing spot for migration code that previously stashed the old plugin's map payloads.

Sources: [shared_media.zorphy.dart](lib/src/domain/entities/shared_media/shared_media.zorphy.dart#L11-L27), [shared_attachment.zorphy.dart](lib/src/domain/entities/shared_attachment/shared_attachment.zorphy.dart#L11-L22)

## Step 4 — Rewire the Test Seam

The old `platform_interface` instance swap has no counterpart, because there is no platform-interface package to swap. The replacement is a **port binding**: either construct the facade with an explicit port, or register the stack in the GetIt composition root and resolve the service. Both inbound and outbound seams are bindable, so a widget test can drive receiving and sending without a platform channel.

Sources: [README.md](README.md#L137-L138), [share_intent_service.dart](lib/src/share_intent_service.dart#L48-L60), [share_intent_service.dart](lib/src/share_intent_service.dart#L134-L150)

```dart
// composition root — three lazy singletons, identical instances on re-resolution
final getIt = GetIt.instance;
registerShareIntentDependencies(getIt);
final intents = getIt<ShareIntentService>();

// or route the channels over a custom messenger (tests, background isolates)
registerShareIntentDependencies(getIt, binaryMessenger: myMessenger);
```

Sources: [README.md](README.md#L73-L88), [share_intent_service.dart](lib/src/share_intent_service.dart#L121-L150)

The in-memory adapters play the *producer* role the platform plays on a device, which is what makes a ported test suite possible: `storeInitial` seeds the boot share, `emit` pushes a live share, `sentMessageRecords` exposes what was recorded, and the sender adapter resolves every send to `success` while recording text, subject, files, MIME hints, and anchor for assertions.

Sources: [in_memory_share_intent_adapter.dart](lib/src/data/intents/in_memory_share_intent_adapter.dart#L14-L61), [in_memory_share_sender_adapter.dart](lib/src/data/outbound/in_memory_share_sender_adapter.dart#L45-L79)

## Step 5 — Carry the Native Setup Over Unchanged

This is the part of the migration that requires **no edits**: the OS-level wiring is the same flow the source plugin used, because the native halves are ports of it. On Android the app manifest declares `ACTION_SEND` / `ACTION_SEND_MULTIPLE` filters and the plugin reads the activity intent at launch and on `onNewIntent`; the bundled example shows the exact filter block to copy. On iOS and macOS you register the share URL scheme in `Info.plist` plus the share extension with the `AppGroupId` entry, and the plugin consumes `ShareMedia-<bundleId>` URLs.

Sources: [example/README.md](example/README.md#L27-L39), [example/android/app/src/main/AndroidManifest.xml](example/android/app/src/main/AndroidManifest.xml#L27-L37), [ZuraffaIntentsPlugin.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L11-L13)

| Platform | Required app-side setup | Consumed by |
| --- | --- | --- |
| Android | `ACTION_SEND` / `ACTION_SEND_MULTIPLE` intent filters (works out of the box) | activity intent at launch and `onNewIntent` |
| iOS | Share Extension target + `ShareMedia` URL scheme + `AppGroupId` in `Info.plist` | `handleUrl(url:setInitialData:)`, `AppGroupId` with `group.<bundleId>` fallback |
| macOS | Share Extension in `macos/Runner.xcodeproj` (same scheme contract) | lifecycle-delegate open-URL path |

Sources: [example/README.md](example/README.md#L29-L39), [ZuraffaIntentsPlugin.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L184-L190), [ZuraffaIntentsPlugin.swift](macos/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L5-L11)

One Android detail to preserve if your app relied on it: `recordSentMessage` donates a dynamic shortcut keyed by `conversationIdentifier`, labelled from `conversationName`, with the person icon decoded from `conversationImageFilePath`, and its intent targets `<packageName>.MainActivity` — so a renamed or re-packaged activity breaks the donation silently.

Sources: [README.md](README.md#L151-L155), [ZuraffaIntentsPlugin.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/ZuraffaIntentsPlugin.kt#L50-L79)

## Adopting the Send Side While You Are Here

The migration is also the natural moment to delete a hand-rolled `share_plus` call, because the outbound seam is behind the same facade and the same construction pattern. The outcome is a `ShareSendResult` — `success` means the native share surface was presented, `failure` is the **one** error path (failed channel, unsupported platform, rejected arguments), and a send never throws. It is deliberately not a delivery receipt: what the user does inside the share surface is not observable across platforms.

Sources: [share_sender_port.dart](lib/src/domain/outbound/share_sender_port.dart#L3-L11), [share_sender_port.dart](lib/src/domain/outbound/share_sender_port.dart#L25-L53), [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L62-L80)

```dart
final intents = ShareIntentService.platform();

await intents.shareText(
  text: 'go.zuzu.dev/scan/abc',
  subject: 'Scan result',
  anchor: senderRect,   // iPad popover / macOS picker anchor; ignore elsewhere
);

await intents.shareFiles(
  files: ['/tmp/qr.png', '/tmp/receipt.pdf'],
  mimeHints: {'/tmp/receipt.pdf': 'application/pdf'},
);
```

Sources: [README.md](README.md#L94-L119)

## Verifying the Port

Work through the checklist in order; each row is observable without a device except the last. The example app is the fastest harness, since its app-bar switch flips between the real platform driver and the in-memory driver, letting you exercise the same code path twice.

Sources: [example/README.md](example/README.md#L7-L25), [main.dart](example/lib/main.dart#L31-L39)

| Check | Expected | If it fails |
| --- | --- | --- |
| `flutter pub get` | resolves with no `zikzak_*` package left | a transitive dependency still pins the old plugin |
| Cold start via share | boot card shows the payload; re-read shows the same payload | you constructed `ShareIntentService()` instead of `.platform()` |
| Reset | card returns to `nothing stored`; second reset does not throw | — |
| Live share while running | event appended to the feed | stream subscription cancelled, or pre-subscription share expected (not replayed) |
| `recordSentMessage` | `suggestion recorded`; Android shortcut appears | `conversationImageFilePath` does not resolve to a decodable bitmap |
| Missing native half | red banner with `code=channel-error` | expected behaviour, not a migration defect |
| macOS receive | cold start and warm delivery both fire | the plugin must pin the ObjC selector `handleOpenURLs:` that `FlutterAppDelegate` probes |

Sources: [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L47-L50), [share_intent_port.dart](lib/src/domain/intents/share_intent_port.dart#L31-L39), [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L899-L930)

Two guarantees make this verification trustworthy rather than aspirational. The Dart channel literals and the ported native files are pinned **equal** by the consistency suite, so a rename that desynchronises the halves is a failing test (U38–U42), and the suite additionally asserts that zero `zikzak` / `ShareHandler` identifiers survive anywhere in the native trees. There is no automated codemod for your app — the mapping table in the README is the sanctioned migration surface.

Sources: [README.md](README.md#L157-L169), [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L796-L843), [specs/002-publishable-plugin/spec.md](specs/002-publishable-plugin/spec.md#L315-L317)

## Where to Go Next

If you have not yet wired the receiving side end to end, [Quick Start: Install, Wire, and Handle Your First Share](2-quick-start-install-wire-and-handle-your-first-share) is the shortest path, and [Running the Example App in Platform and In-Memory Modes](7-running-the-example-app-in-platform-and-in-memory-modes) shows the harness this page leans on. For the semantics you are preserving, read [Receiving the Boot-Time Initial Share, Repeatably Until Reset](3-receiving-the-boot-time-initial-share-repeatably-until-reset), [Consuming Live Shares from the Broadcast Stream](4-consuming-live-shares-from-the-broadcast-stream), and [Recording Sent Messages to Drive Share-Menu Suggestions](5-recording-sent-messages-to-drive-share-menu-suggestions); for the capability you are gaining, [Sending Text and Files Through the Native Share Surface](6-sending-text-and-files-through-the-native-share-surface). To understand *why* the seams are swappable at all, continue with [Two Seams, One Facade: Port/Adapter Architecture Explained](10-two-seams-one-facade-port-adapter-architecture-explained) and [Composition Root and Lazy-Singleton Dependency Injection](11-composition-root-and-lazy-singleton-dependency-injection), then [Enforcing Dart–Native Consistency Against Silent Drift](25-enforcing-dart-native-consistency-against-silent-drift) for the guard that keeps the port honest. Before you ship, run the local gate in [Local Verification and CI Parity with scripts/local_ci.sh](9-local-verification-and-ci-parity-with-scripts-local_ci-sh).