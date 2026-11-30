`zuraffa_intents` is the single package through which a Zuraffa application talks to the rest of the operating system about sharing. It does two opposite jobs behind one object: it **receives** text and files that another app handed to yours (a one-shot payload captured at app launch, plus a live stream of everything shared while your app is already running), and it **sends** text and files back out through the native share sheet. Around both sits a third, quieter capability: recording a conversation you just sent a message to, so the OS share menu can later suggest that conversation as a destination. This page is the map — what the package is, what shape it has, and where to read next — and deliberately stops short of the mechanics that the Deep Dive pages own.

Sources: [zuraffa_intents.dart](lib/zuraffa_intents.dart#L1-L12), [README.md](README.md#L14-L27)

## What This Package Actually Is

Three facts frame everything else. First, it is a **drop-in replacement** for the older `zikzak_share_handler` plugin: the entity names (`SharedMedia`, `SharedAttachment`, `SharedAttachmentType`), the nine-field media shape, and the four `recordSentMessage` arguments all survive unchanged, so an app migrating keeps its data model and only swaps the entry point. Second, it is **one package for every supported platform** rather than a federated set of packages — Android, iOS, and macOS are declared in a single plugin block, so there are no `…_android` / `…_ios` companion dependencies to add or version-match. Third, it is built on a **port/adapter architecture**: the app talks to an interface, and the thing that actually crosses the platform boundary is a swappable implementation of that interface.

Sources: [README.md](README.md#L22-L27), [README.md](README.md#L128-L143), [pubspec.yaml](pubspec.yaml#L18-L29)

| Capability | App-facing call | What you get back |
| --- | --- | --- |
| Read the launch share | `getInitialSharedMedia()` | A `SharedMedia?` — `null` when the app was started normally. Reads repeat until you reset. |
| Clear the launch share | `resetInitialSharedMedia()` | Nothing; the stored payload becomes `null` so it cannot be handled twice. |
| Watch live shares | `sharedMediaStream` | A broadcast `Stream<SharedMedia>` of shares that arrive while the app runs. |
| Suggest a conversation | `recordSentMessage(...)` | Nothing; the conversation is donated to the OS share menu. |
| Send text | `shareText(text: …)` | `ShareSendResult` — `success` or `failure`, never a thrown exception. |
| Send files | `shareFiles(files: …)` | The same `ShareSendResult` contract. |

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L62-L118), [share_sender_port.dart](lib/src/domain/outbound/share_sender_port.dart#L3-L11)

## The Two Seams and the One Facade

Before the diagram, one prerequisite idea, because the whole repository is organised around it. A **port** is a plain abstract Dart class that says *what* the app needs, with no mention of channels, Intents, or third-party plugins. An **adapter** is a concrete class that satisfies that port — one adapter per delivery mechanism. The app is written against the port only, so the delivery mechanism can be replaced without touching app code. This package has exactly two ports, one per direction, and exactly one app-facing class, `ShareIntentService`, which holds a reference to each port and forwards calls to them.

```mermaid
graph TD
    APP["Your Flutter app"] --> FACADE["ShareIntentService<br/>the one facade"]
    FACADE --> INPORT["ShareIntentPort<br/>inbound contract"]
    FACADE --> OUTPORT["ShareSenderPort<br/>outbound contract"]

    INPORT --> NATIVE["MethodChannelShareIntentPort<br/>platform driver: channels + event stream"]
    INPORT --> MEMIN["InMemoryShareIntentAdapter<br/>pure-Dart test driver"]

    OUTPORT --> PLUS["SharePlusShareSenderPort<br/>platform driver: wraps share_plus"]
    OUTPORT --> MEMOUT["InMemoryShareSenderAdapter<br/>pure-Dart test driver"]

    NATIVE --> OS["Android / iOS / macOS native plugins"]
    PLUS --> SHEET["Native share sheet"]
```

Read the diagram in two halves. The left half is the **receiving seam**: on a device the port is bound to the method-channel driver, which speaks to the Kotlin/Swift plugins; in tests the port is bound to an in-memory adapter whose producer methods (`storeInitial`, `emit`) let a test play the role the OS plays. The right half is the **sending seam**, identical in shape: the platform driver wraps `share_plus`, the test driver records every request and resolves success. Neither half is reachable from app code except through the facade, which is why the package can claim both directions with one construction pattern.

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L34-L60), [share_intent_port.dart](lib/src/domain/intents/share_intent_port.dart#L3-L11), [in_memory_share_intent_adapter.dart](lib/src/data/intents/in_memory_share_intent_adapter.dart#L6-L22)

| Layer | Inbound (`ShareIntentPort`) | Outbound (`ShareSenderPort`) |
| --- | --- | --- |
| Contract (domain) | `lib/src/domain/intents/share_intent_port.dart` | `lib/src/domain/outbound/share_sender_port.dart` |
| Platform driver | `MethodChannelShareIntentPort` | `SharePlusShareSenderPort` |
| Pure-Dart driver | `InMemoryShareIntentAdapter` | `InMemoryShareSenderAdapter` |
| Default when constructed directly | In-memory | In-memory |
| Default under `.platform()` | Method channel | `share_plus` wrapper |

Sources: [zuraffa_intents.dart](lib/zuraffa_intents.dart#L25-L35), [share_intent_service.dart](lib/src/share_intent_service.dart#L48-L60)

## The App-Facing Surface at a Glance

`ShareIntentService` is small on purpose: two public fields exposing the ports it delegates to, one generative constructor for tests, one factory for devices, and six forwarding methods. The constructor's defaults are the single most useful thing to internalise as a beginner — `ShareIntentService()` with no arguments binds **both** in-memory adapters, so a unit test can exercise the entire API in pure Dart with no platform channel, no device, and no `share_plus`. `ShareIntentService.platform()` swaps in the real drivers, and an optional `BinaryMessenger` routes the channels over a custom messenger for tests or background isolates.

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L34-L60), [README.md](README.md#L73-L92)

| Member | Kind | Delegates to |
| --- | --- | --- |
| `port` / `senderPort` | public final fields | — (the bound adapters) |
| `ShareIntentService({port, senderPort})` | constructor | in-memory adapters by default |
| `ShareIntentService.platform({binaryMessenger})` | factory | method-channel + `share_plus` drivers |
| `getInitialSharedMedia()` | method | `ShareIntentPort` |
| `resetInitialSharedMedia()` | method | `ShareIntentPort` |
| `sharedMediaStream` | getter | `ShareIntentPort` (same instance, re-exposed) |
| `recordSentMessage(...)` | method | `ShareIntentPort` |
| `shareText(...)` / `shareFiles(...)` | methods | `ShareSenderPort` |
| `registerShareIntentDependencies(getIt, …)` | top-level function | lazy-singleton DI wiring for all three |

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L62-L150)

## What the Platform Gives You

All three plugin platforms are declared in one place and all three are complete for both directions. The receiving side is native per platform — Kotlin on Android, Swift on iOS and macOS — while the sending side is deliberately *not* native first-party code: it wraps the battle-tested `share_plus` plugin, which already covers all three, and keeps `share_plus` an internal implementation detail so adopting apps can delete their own dependency.

Sources: [pubspec.yaml](pubspec.yaml#L18-L38), [README.md](README.md#L29-L40), [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L8-L23)

| Platform | Receiving implementation | Sending implementation |
| --- | --- | --- |
| Android | ✅ Kotlin plugin — `ACTION_SEND` / `ACTION_SEND_MULTIPLE` intents, dynamic shortcut donation | ✅ via `share_plus` |
| iOS | ✅ Swift plugin (SPM + CocoaPods) — URL-scheme handoff, `INSendMessageIntent` donation | ✅ via `share_plus` |
| macOS | ✅ Swift plugin (SPM + CocoaPods) — same wire contract | ✅ via `share_plus` |

Sources: [README.md](README.md#L29-L40), [ZuraffaIntentsPlugin.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/ZuraffaIntentsPlugin.kt#L52-L79), [ZuraffaIntentsPlugin.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L264-L290)

## Project Structure

The `lib/src` tree is the architecture made visible: `domain` holds contracts and entities, `data` holds the pure-Dart doubles, `platform` holds everything that touches a channel or a third-party plugin, and one file at the root of `src` is the facade. If you are looking for "where does X live", this is the whole answer.

```
lib/
├── zuraffa_intents.dart          # public barrel: exports the whole surface
└── src/
    ├── share_intent_service.dart # THE FACADE + composition root
    ├── domain/                   # contracts + entities (no I/O)
    │   ├── intents/              #   ShareIntentPort
    │   ├── outbound/             #   ShareSenderPort + ShareSendResult
    │   └── entities/             #   SharedMedia, SharedAttachment, enum
    ├── data/                     # pure-Dart test doubles
    │   ├── intents/              #   InMemoryShareIntentAdapter
    │   └── outbound/             #   InMemoryShareSenderAdapter
    └── platform/                 # everything that crosses a boundary
        ├── method_channel/       #   inbound driver
        ├── share_plus/           #   outbound driver
        └── wire/                 #   channel names + codec (single source)
```

Sources: [zuraffa_intents.dart](lib/zuraffa_intents.dart#L25-L35), [share_intent_service.dart](lib/src/share_intent_service.dart#L1-L18)

Around that core sit the `specs/` directory (three numbered specifications, each with a `tdd/` evidence folder), the `test/` mirror of the TDD subjects, the native `android/`, `ios/`, `macos/` trees, a runnable `example/` app, and `scripts/` holding the local CI parity script and the path-dependency guard. The `example/` app is worth knowing about early: it drives every operation over the real platform driver and has an in-memory demo switch, so you can see the full receive flow without an OS share sheet.

Sources: [main.dart](example/lib/main.dart#L1-L22), [main.dart](example/lib/main.dart#L31-L39), [README.md](README.md#L171-L192)

## How a Share Actually Travels

One sentence per hop, at overview altitude. The sending app calls the OS share sheet; the OS routes the payload to your app's native plugin; the plugin hands the payload to the host app over a platform channel as a plain map; the Dart driver decodes that map into a `SharedMedia` entity; the facade re-exposes it either as the stored launch payload or as an event on the broadcast stream. The outbound direction is the mirror image, with `share_plus` presenting the sheet and the driver translating any failure into a `failure` result rather than an exception.

Sources: [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L61-L112), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L74-L98), [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L62-L80)

## Where to Go Next

Start with the two Get Started pages that turn this map into working code, then drop into the Deep Dive only when a specific question arises.

**Get Started, in order:**

1. [Quick Start: Install, Wire, and Handle Your First Share](2-quick-start-install-wire-and-handle-your-first-share) — the dependency, the two construction styles, and a first handler.
2. [Receiving the Boot-Time Initial Share, Repeatably Until Reset](3-receiving-the-boot-time-initial-share-repeatably-until-reset) — the launch payload and why the reset exists.
3. [Consuming Live Shares from the Broadcast Stream](4-consuming-live-shares-from-the-broadcast-stream) — the stream, subscription lifetime, and what is *not* replayed.
4. [Recording Sent Messages to Drive Share-Menu Suggestions](5-recording-sent-messages-to-drive-share-menu-suggestions) — the four arguments and where they surface.
5. [Sending Text and Files Through the Native Share Surface](6-sending-text-and-files-through-the-native-share-surface) — the outbound calls, MIME hints, and the iPad anchor.

**Setup and migration, when you need them:** [Running the Example App in Platform and In-Memory Modes](7-running-the-example-app-in-platform-and-in-memory-modes) and [Migrating from zikzak_share_handler](8-migrating-from-zikzak_share_handler).

**Deep Dive, by question:** if you want the *why* behind the shape, read [Two Seams, One Facade: Port/Adapter Architecture Explained](10-two-seams-one-facade-port-adapter-architecture-explained) and [Composition Root and Lazy-Singleton Dependency Injection](11-composition-root-and-lazy-singleton-dependency-injection); for the data model, [SharedMedia and SharedAttachment Entity Shapes](13-sharedmedia-and-sharedattachment-entity-shapes); for what crosses the wire, [Channel Names, Nine-Key Wire Maps, and the Type-Tagged Codec](16-channel-names-nine-key-wire-maps-and-the-type-tagged-codec); for the send contract, [ShareSendResult and the Single-Error-Path Contract](20-sharesendresult-and-the-single-error-path-contract).