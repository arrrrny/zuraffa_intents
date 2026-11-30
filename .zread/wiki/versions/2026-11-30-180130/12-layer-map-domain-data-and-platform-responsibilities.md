`zuraffa_intents` is a small package with a strict internal geography: sixteen Dart source files under `lib/src` plus one facade, divided into **domain**, **data**, and **platform** layers whose responsibilities do not overlap. This page is the map of that geography — which directory owns which kind of knowledge, which imports are legal in which direction, and what mechanism (if any) keeps a new file from landing in the wrong layer. It is the companion to [Two Seams, One Facade: Port/Adapter Architecture Explained](10-two-seams-one-facade-port-adapter-architecture-explained), which explains *why* the seams exist; here the concern is *where each piece of code is allowed to live*.

Sources: [zuraffa_intents.dart](lib/zuraffa_intents.dart#L25-L35), [share_intent_service.dart](lib/src/share_intent_service.dart#L1-L18)

## First Principles: The Dependency Arrow Points Inward

A layer in this repository is defined by one mechanical property — **what a file is permitted to import** — and not by naming convention or folder aesthetics. `lib/src/domain` and `lib/src/data` contain **zero** `package:flutter` imports between them; every Flutter import in the package lives in `lib/src/platform` or in the single facade file at `lib/src/share_intent_service.dart`. The arrow of dependency therefore points from the outer layers toward the domain, never the reverse, which is the Dependency Inversion arrangement applied at directory granularity.

Sources: [share_intent_port.dart](lib/src/domain/intents/share_intent_port.dart#L1-L40), [share_sender_port.dart](lib/src/domain/outbound/share_sender_port.dart#L1-L54), [in_memory_share_intent_adapter.dart](lib/src/data/intents/in_memory_share_intent_adapter.dart#L1-L4)

The diagram below shows the four nodes and the legal import edges. Prerequisite for reading it: an arrow `A --> B` means *A imports B*, so the visual direction of the arrow is the direction of the `import` statement, not the direction of runtime calls; the dashed edge is the one documented exception, explained after the diagram.

```mermaid
graph TD
    subgraph L0["Composition root (lib/src)"]
        FACADE["share_intent_service.dart<br/>facade + registerShareIntentDependencies"]
    end
    subgraph LP["platform (lib/src/platform)"]
        MC["method_channel/<br/>MethodChannelShareIntentPort"]
        WIRE["wire/<br/>ShareIntentsApiCodec + literals"]
        SP["share_plus/<br/>SharePlusShareSenderPort"]
    end
    subgraph LD["data (lib/src/data)"]
        DIA["intents/<br/>InMemoryShareIntentAdapter"]
        DSA["outbound/<br/>InMemoryShareSenderAdapter"]
    end
    subgraph LDOM["domain (lib/src/domain)"]
        P1["intents/ShareIntentPort"]
        P2["outbound/ShareSenderPort"]
        ENT["entities/<br/>SharedMedia, SharedAttachment, SharedAttachmentType"]
    end

    FACADE --> LP
    FACADE --> LD
    FACADE --> LDOM
    MC --> WIRE
    MC --> P1
    SP --> P2
    DIA --> P1
    DSA --> P2
    P1 --> ENT
    P2 -.->|"dart:ui Rect only"| ENT
    FACADE -.->|"package:flutter/services<br/>for BinaryMessenger"| LP
```

Two edges deserve explicit reading. First, `platform/wire` is imported by the method-channel driver but imports no port — it is a **leaf module inside the platform layer**, a pure translation module between entities and bytes. Second, the facade's dashed edge to Flutter exists solely for the `BinaryMessenger` type in `ShareIntentService.platform()` and `registerShareIntentDependencies`; the facade contains no channel logic, so the layer rule is preserved in substance even though the import is technically a Flutter one.

Sources: [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L1-L7), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L10-L17), [share_intent_service.dart](lib/src/share_intent_service.dart#L52-L60)

## The Map at a Glance

| Layer | Path | Owns | May import | Must not know | Publicly exported |
| --- | --- | --- | --- | --- | --- |
| **Domain** | `lib/src/domain/{intents,outbound,entities}` | the two port contracts, the three entity types, the `ShareSendResult` outcome | Dart SDK (`dart:ui` for `Rect`), `zorphy_annotation`, sibling domain files | channel names, `MethodChannel`, `PlatformException`, `share_plus` | yes |
| **Data** | `lib/src/data/{intents,outbound}` | pure-Dart doubles that implement the ports **and** expose a producer/recorder side | `dart:async`, `dart:ui`, domain only | Flutter, any plugin, any channel | yes |
| **Platform** | `lib/src/platform/{method_channel,wire,share_plus}` | transport, reply envelopes, wire codec, channel literals, the `share_plus` wrap | Flutter, `share_plus`, domain | nothing (it is the outermost layer) | yes |
| **Composition root** | `lib/src/share_intent_service.dart` | the app-facing facade and the `GetIt` registration | all three layers, Flutter, `get_it` | transport detail (it only forwards) | yes |
| **Barrel** | `lib/zuraffa_intents.dart` | the single public entry point | everything | — | — |

Sources: [zuraffa_intents.dart](lib/zuraffa_intents.dart#L25-L35), [share_intent_service.dart](lib/src/share_intent_service.dart#L1-L18), [analysis_options.yaml](analysis_options.yaml#L14-L22)

The export column is uniform on purpose: the package deliberately re-exports the ports, the entities, both platform drivers, both in-memory doubles, and the wire module from the barrel, so an application can name `MethodChannelShareIntentPort` or `InMemoryShareIntentAdapter` without a second import path. The `lib/src` directory is therefore an *organisational* boundary, not an encapsulation one — nothing in the analyzer configuration restricts internal cross-layer imports, and the only mechanical guard for outside consumers is the `implementation_imports` lint inherited from `package:lints/recommended.yaml`.

Sources: [zuraffa_intents.dart](lib/zuraffa_intents.dart#L25-L35), [analysis_options.yaml](analysis_options.yaml#L14-L22)

## Domain: Vocabulary Without Mechanism

The domain layer is the smallest and the most constrained: **two abstract classes and three data types**, with no executable platform behaviour anywhere. `ShareIntentPort` declares four members — the boot-time read, the sent-message record, the idempotent reset, and the broadcast stream — and its doc comments carry the entire behavioural contract, including the read-repeatably-until-reset rule and the argument renaming that the wire carrier requires. `ShareSenderPort` declares the two send methods and, alongside them, the `ShareSendResult` enum whose two values encode the deliberate refusal to promise delivery.

Sources: [share_intent_port.dart](lib/src/domain/intents/share_intent_port.dart#L3-L40), [share_sender_port.dart](lib/src/domain/outbound/share_sender_port.dart#L3-L54)

The entities are **generated, not hand-written**: `SharedMedia` and `SharedAttachment` are declared as abstract `$`-prefixed classes annotated `@Zorphy(generateJson: true)`, and the concrete immutable classes together with their JSON serializers live in `.zorphy.dart` and `.g.dart` part files — 823 generated lines against 67 lines of declaration. `build.yaml` scopes both the `zorphy` and `json_serializable` builders to `lib/src/**` and `test/**`, which is the build-level statement that codegen is a domain-layer concern.

Sources: [shared_media.dart](lib/src/domain/entities/shared_media/shared_media.dart#L1-L42), [shared_attachment.dart](lib/src/domain/entities/shared_attachment/shared_attachment.dart#L1-L16), [build.yaml](build.yaml#L1-L16)

One nuance is worth flagging because it looks like a violation and is not: the send port and its in-memory double import `dart:ui` for `Rect`, the anchor rectangle used by the iPad popover and the macOS picker. That is a **Dart SDK** import, not a Flutter framework import, and it is the only reason the domain needs anything beyond `dart:core`; the plan-time `noFlutter` guard that keeps the CORE lane pure rejects `package:flutter` references, not `dart:ui` geometry types.

Sources: [share_sender_port.dart](lib/src/domain/outbound/share_sender_port.dart#L1-L1), [in_memory_share_sender_adapter.dart](lib/src/data/outbound/in_memory_share_sender_adapter.dart#L1-L3), [04-ENGINE.md](specs/001-intents-port/tdd/04-ENGINE.md#L1-L3)

## Data: Doubles That Play the Producer Role

The data layer holds exactly two files, and their defining trait is that they implement a port **and then add API the port does not have**. `InMemoryShareIntentAdapter` serves the boot-time share from a field, pushes live shares into a broadcast `StreamController`, and exposes `storeInitial`, `emit`, and an unmodifiable `sentMessageRecords` view so a test can both drive and inspect the inbound flow. `InMemoryShareSenderAdapter` records each send into a `ShareSendRecord` that snapshots the caller's files and MIME hints, and resolves `success` unconditionally because the in-memory surface always presents.

Sources: [in_memory_share_intent_adapter.dart](lib/src/data/intents/in_memory_share_intent_adapter.dart#L14-L41), [in_memory_share_sender_adapter.dart](lib/src/data/outbound/in_memory_share_sender_adapter.dart#L11-L51)

The reason this is a *separate* layer rather than a test folder is substitutability at the same seam: because the doubles are exported from the barrel and implement the identical contracts, an app or a package test can construct `ShareIntentService()` with no arguments and get a fully working receive/send surface in pure Dart, while `ShareIntentService.platform()` binds the real drivers. The facade's default constructor is the concrete expression of that layering — its defaults are the data-layer adapters, not nulls.

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L48-L60), [zuraffa_intents.dart](lib/zuraffa_intents.dart#L25-L26)

## Platform: The Only Place a Channel Name May Appear

The platform layer is where every external fact is quarantined, and it is internally split into three modules with distinct jobs. `wire/share_intents_wire.dart` is the **single source of the wire vocabulary**: the four channel literals (one `EventChannel`, three Pigeon `BasicMessageChannel` names), the three codec type tags (128/129/130), the nine-key `sharedMediaWireMap` with nulls preserved, `decodeSharedMedia` with the Apple `Uri.decodeFull` path handling, and the `ShareIntentsApiCodec` itself. Its header states the intent plainly — the natives carry the same literals, and drift must be a failing test rather than a code-review comment.

Sources: [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L1-L46), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L48-L107), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L109-L142)

`method_channel/method_channel_share_intent_port.dart` is the **transport driver**: it builds one `BasicMessageChannel` per operation, unwraps `{result: …}` / `{error: {code, message, details}}` reply envelopes, converts a null reply into a `channel-error` `PlatformException`, and memoizes the broadcast stream behind `??=` so repeated access yields the identical instance. `share_plus/share_plus_share_sender_port.dart` is the **outbound driver**, and it is the only file in the package that imports `share_plus`; it maps that plugin's throwable pipeline onto the port's single `ShareSendResult.failure` outcome, reporting the cause through `FlutterError.reportError` under an `assert` so debug builds see it and release builds do not.

Sources: [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L18-L59), [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L61-L112), [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L8-L31), [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L62-L80)

The platform layer also has a **native half outside `lib/`**: the Kotlin plugin under `android/src/main/kotlin/dev/zuraffa/zuraffa_intents/`, and the Swift plugin plus shared models under `ios/zuraffa_intents/Sources/` and `macos/zuraffa_intents/Sources/`, each declared by `pubspec.yaml` with a podspec or `Package.swift`. Those trees are not Dart and are excluded from analysis, which is precisely why the Dart side pins them textually instead of trusting compilation.

Sources: [pubspec.yaml](pubspec.yaml#L20-L31), [analysis_options.yaml](analysis_options.yaml#L14-L18), [Package.swift](macos/zuraffa_intents/Package.swift#L1-L30)

## Composition Root and Barrel: Above the Layers, Not Inside One

`lib/src/share_intent_service.dart` is the only file that sits above all three layers, and it does two things: it defines the **facade** (two public `final` port fields, a generative constructor defaulting to the data-layer doubles, the `.platform()` factory, and six one-line forwarding members), and it defines `registerShareIntentDependencies`, which binds `ShareIntentPort` → method-channel driver, `ShareSenderPort` → `share_plus` driver, and `ShareIntentService` → itself as lazy singletons on a caller-supplied `GetIt`. The facade's forwarding bodies contain no branching, no error translation, and no channel knowledge — the layer rule is what makes the "thin facade" claim verifiable by reading six lines.

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L34-L60), [share_intent_service.dart](lib/src/share_intent_service.dart#L62-L118), [share_intent_service.dart](lib/src/share_intent_service.dart#L121-L150)

The specs make this geography normative rather than descriptive: each feature declares a **Layer Contracts** section that names the exact signatures per layer, and spec 002 additionally declares lanes with `flutter_allowed: false` for the CORE lane and `true` for the SKIN lane — the machine-readable form of "domain and data stay Flutter-free, platform may not".

Sources: [spec.md](specs/001-intents-port/spec.md#L217-L249), [spec.md](specs/002-publishable-plugin/spec.md#L261-L300), [spec.md](specs/003-outbound-send-port/spec.md#L244-L256)

## What Actually Enforces the Map

No analyzer rule forbids a domain file from importing `package:flutter/services.dart`; the enforcement is a set of tests and one CI script, each pinning a different way the map can rot.

| Rule | Enforced by | Mechanism |
| --- | --- | --- |
| Wire literals must match the native plugins | `platform_interface_suite_test.dart` U38–U41 | reads the Dart wire module and the Kotlin/Swift sources as text and compares literals and key sets |
| `pubspec.yaml` must declare every podspec / `Package.swift` path that exists | U36–U37, U40 | textual cross-check of packaging metadata against the native trees |
| The send driver must never throw | `sender_suite_test.dart` S14–S17 | scripted `SharePlus.custom` platform raising `PlatformException` and `ArgumentError`, asserting `ShareSendResult.failure` |
| Domain/data stay pure Dart | plan-time `noFlutter` guard + lane declarations | CORE lane declared `flutter_allowed: false` in the spec, enforced when the behavior is planned |
| No path dependency may leave the repo | `scripts/check_path_deps.py`, run before `flutter pub get` | the guard fails the CI job on an out-of-repo `path:` override |
| Formatting and analysis stay clean | `flutter analyze --fatal-infos` + `flutter test` on ubuntu and macos | the CI matrix, with a publish dry-run on ubuntu |

Sources: [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L726-L732), [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L845-L851), [sender_suite_test.dart](test/sender_suite_test.dart#L321-L336), [test.yml](.github/workflows/test.yml#L20-L48)

## Where Does New Code Go?

The map becomes useful at the moment of adding something. The decision below is the one the repository's own history follows — the outbound seam (spec 003) was added by creating a second port in `domain/outbound`, a second double in `data/outbound`, and a second driver in `platform/share_plus`, with the facade gaining two forwarding methods rather than a new class.

| If you are adding… | Put it in | Because |
| --- | --- | --- |
| a new operation the app needs | `domain/intents` or `domain/outbound` (abstract) + a facade forward | the app programs against the contract, never the driver |
| a new payload field | `domain/entities` declaration, then regenerate | the wire map, codec, and natives all key off the entity |
| a new wire literal or tag | `platform/wire` only | single-sourcing is what makes drift a test failure |
| a new transport or plugin wrap | `platform/<transport>` | third-party imports are quarantined here |
| a test double or demo producer | `data/<direction>` | doubles must stay reachable in pure Dart |
| a new binding or lifecycle rule | `lib/src/share_intent_service.dart` | the composition root is the only place that knows all layers |

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L121-L150), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L1-L8), [spec.md](specs/003-outbound-send-port/spec.md#L244-L256)

## Reading Next

With the geography established, the natural next step is downward into the vocabulary the layers share — [SharedMedia and SharedAttachment Entity Shapes](13-sharedmedia-and-sharedattachment-entity-shapes) and [Attachment Type Declaration Order as Wire Vocabulary](14-attachment-type-declaration-order-as-wire-vocabulary) — or upward into the wiring rule that binds the layers at startup, [Composition Root and Lazy-Singleton Dependency Injection](11-composition-root-and-lazy-singleton-dependency-injection). For the transport module in isolation, continue to [Channel Names, Nine-Key Wire Maps, and the Type-Tagged Codec](16-channel-names-nine-key-wire-maps-and-the-type-tagged-codec); for the native half of the platform layer, [Android Kotlin Plugin and Dynamic Shortcut Donation](23-android-kotlin-plugin-and-dynamic-shortcut-donation) and [iOS and macOS Swift Plugins, URL Schemes, and Intent Donation](24-ios-and-macos-swift-plugins-url-schemes-and-intent-donation).