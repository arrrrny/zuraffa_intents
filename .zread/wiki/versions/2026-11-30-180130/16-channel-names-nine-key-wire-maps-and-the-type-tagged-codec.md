The inbound transport of `zuraffa_intents` is not defined by the Dart driver, nor by any single native plugin — it is defined by a **wire contract module** that both halves of the plugin are pinned against. `lib/src/platform/wire/share_intents_wire.dart` carries exactly three concerns: the four channel literals the Dart and native sides must agree on, the Pigeon-shaped map builders that fix the payload vocabulary (nine keys for `SharedMedia`, two for `SharedAttachment`), and a `StandardMessageCodec` subclass that tags entity values with the integer type codes the pigeon-generated native codecs register. Everything else in the inbound path — reply-envelope semantics, the Apple percent-decoding quirk, and broadcast-stream identity — is layered on top of this module rather than duplicated inside it. This page documents that module at the level of bytes and literals: what each constant is, why the map shape is non-negotiable, and how the codec's read/write asymmetry is enforced.

Sources: [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L1-L8), [zuraffa_intents.dart](lib/zuraffa_intents.dart#L34)

## The Wire Module as the Single Source of Truth

The module is deliberately a `library;` with no public surface beyond top-level constants, two pure functions, one decoder, and one codec class — and it is re-exported from the package barrel, so applications and tests can construct the same bytes the driver does. The architectural intent is stated in the module's own header: wire identifiers are single-sourced here because the natives carry the same literals, and **drift is a failing test, not a code review**. That inversion matters for how you read the rest of this page: the Dart file is not a description of the protocol, it is the protocol, and the Kotlin/Swift trees are checked against it as text.

Sources: [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L1-L8), [zuraffa_intents.dart](lib/zuraffa_intents.dart#L25-L35)

The diagram below shows the module's position: the driver consumes the literals and the codec, the codec delegates payload shaping to the map builders and the decoder, and the three native trees independently carry the same literals and the same tag numbers. The arrows from the natives are *consistency* relationships (verified by tests), not runtime calls.

```mermaid
graph TB
    subgraph WIRE["lib/src/platform/wire/share_intents_wire.dart"]
        CH["Channel literals<br/>1 event + 3 pigeon"]
        TAGS["Type tags<br/>128 / 129 / 130"]
        MAPS["Wire maps<br/>sharedAttachmentWireMap<br/>sharedMediaWireMap (9 keys)"]
        DEC["decodeSharedMedia<br/>injectable apple-like predicate"]
        CODEC["ShareIntentsApiCodec<br/>extends StandardMessageCodec"]
    end

    DRV["MethodChannelShareIntentPort<br/>(static const codec instance)"]

    AND["Android<br/>ZuraffaIntentsPlugin.kt<br/>Messages.java (Pigeon)"]
    IOS["iOS<br/>ZuraffaIntentsPlugin.swift<br/>ZuraffaIntentsApi.swift"]
    MAC["macOS<br/>ZuraffaIntentsPlugin.swift<br/>ZuraffaIntentsApi.swift"]

    DRV -->|"uses literals + codec"| WIRE
    CODEC --> MAPS
    CODEC --> DEC
    DRV -->|"BasicMessageChannel ×3<br/>EventChannel ×1"| AND
    DRV -->|"BasicMessageChannel ×3<br/>EventChannel ×1"| IOS
    DRV -->|"BasicMessageChannel ×3<br/>EventChannel ×1"| MAC

    AND -.->|"same literals + tags<br/>(U38..U41)"| WIRE
    IOS -.->|"same literals + tags<br/>(U38..U41)"| WIRE
    MAC -.->|"same literals + tags<br/>(U38..U41)"| WIRE
```

Sources: [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L19-L39), [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L30-L45)

## The Four Channel Literals

There are exactly four channel names in the inbound transport, and they fall into two families with different naming authorities. The **event channel** is hand-named under the plugin's own reverse-DNS namespace (`dev.zuraffa.zuraffa_intents/sharedMediaStream`) and is the only channel that carries a *broadcast* stream. The other three are **pigeon `BasicMessageChannel`s** whose names are generated from the `ZuraffaIntentsApi` interface, which is why they retain the generator's `dev.flutter.pigeon.<Interface>.<method>` shape rather than the plugin's own prefix — renaming them would desynchronize the generated Java and Swift setup functions.

| Constant | Literal | Kind | Native carriers |
|---|---|---|---|
| `kSharedMediaStreamChannel` | `dev.zuraffa.zuraffa_intents/sharedMediaStream` | `EventChannel` (broadcast) | Kotlin `kEventsChannel`, iOS/macOS `kEventsChannel` |
| `kGetInitialSharedMediaChannel` | `dev.flutter.pigeon.ZuraffaIntentsApi.getInitialSharedMedia` | `BasicMessageChannel` | Pigeon Java, both Swift APIs |
| `kRecordSentMessageChannel` | `dev.flutter.pigeon.ZuraffaIntentsApi.recordSentMessage` | `BasicMessageChannel` | Pigeon Java, both Swift APIs |
| `kResetInitialSharedMediaChannel` | `dev.flutter.pigeon.ZuraffaIntentsApi.resetInitialSharedMedia` | `BasicMessageChannel` | Pigeon Java, both Swift APIs |

The event literal is declared once per native tree as a private/static constant and then used to construct the platform's event channel object, so the native side has exactly one place to change and exactly one place for the consistency suite to find. The three pigeon literals appear inside the generated setup functions, adjacent to the codec reference each channel is constructed with — meaning the channel name and the codec are always introduced together on the native side, mirroring the Dart driver where the codec is a `static const` field of the driver rather than a per-call allocation.

Sources: [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L19-L31), [ZuraffaIntentsPlugin.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/ZuraffaIntentsPlugin.kt#L21-L38), [ZuraffaIntentsPlugin.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L11-L11), [ZuraffaIntentsApi.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsApi.swift#L82-L130), [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L30-L30)

## The Nine-Key Wire Map

`sharedMediaWireMap` is the load-bearing shape of the entire inbound protocol: it always emits **all nine keys**, with `null` values preserved rather than omitted. The reason is a property of the native implementations, not a stylistic choice — the Kotlin and Swift sides reconstruct entities by reading keys by name (`toMap()`/`fromMap()` on Java, `toDictionary()`/`fromMap(map:)` on Swift), so an omitted key and a key explicitly set to `null` must not be distinguishable on the wire. A minimal `SharedMedia(content: 'hi')` therefore serializes to a nine-entry map with seven `null` values, and the consistency suite asserts exactly that cardinality.

| Key | Dart field type | Native emission | Notes |
|---|---|---|---|
| `attachments` | `List<SharedAttachment>?` | `toMapResult.put("attachments", …)` / `"attachments": …` | Serialized as a list of wire maps, never as entity objects |
| `recipientIdentifiers` | `List<String?>?` | same | Nullable *elements* are part of the shape (`['r-1', null, 'r-3']`) |
| `conversationIdentifier` | `String?` | same | Populated when the user picks a recorded suggestion |
| `content` | `String?` | same | Text or URL |
| `speakableGroupName` | `String?` | same | Carries `conversationName` on the outbound `recordSentMessage` mapping |
| `serviceName` | `String?` | same | iOS only |
| `senderIdentifier` | `String?` | same | iOS only |
| `imageFilePath` | `String?` | same | iOS only; carries `conversationImageFilePath` outbound |
| `subject` | `String?` | same | — |

Each attachment is itself a two-key map, `{path, type: <index>}`, where the type rides the wire as the **declaration-order index** of `SharedAttachmentType` (`image` = 0, `video` = 1, `audio` = 2, `file` = 3). That makes the enum's declaration order a wire-level contract: appending a kind is safe, reordering or inserting is a breaking change. The vocabulary rationale is documented on the enum itself and enforced numerically by the wire-map tests, which assert `type: 0..3` for the four kinds.

Sources: [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L48-L72), [shared_media.dart](lib/src/domain/entities/shared_media/shared_media.dart#L11-L42), [shared_attachment_type.dart](lib/src/domain/entities/enums/shared_attachment_type.dart#L4-L9), [Messages.java](android/src/main/java/dev/zuraffa/zuraffa_intents/Messages.java#L215-L223), [SharedModels.swift](ios/zuraffa_intents/Sources/zuraffa_intents_models/SharedModels.swift#L103-L112), [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L98-L135)

## The Type-Tagged Codec

`ShareIntentsApiCodec` extends `StandardMessageCodec` and overrides exactly two methods, which is the minimum surface needed to make entity values legible to a pigeon-generated native codec. On the **write** path, a `SharedMedia` value is emitted as tag `129` followed by the nine-key wire map; every other value falls through to `super.writeValue`, so lists, maps, strings, and `null` keep their standard encodings. On the **read** path, tags `128`, `129`, and `130` are intercepted and converted into zorphy entities, with the standard codec handling everything else.

| Tag | Payload | Dart constant | Native reader | Native writer |
|---|---|---|---|---|
| `128` | `SharedAttachment` wire map | `kSharedAttachmentTag` | Java `case (byte)128`, Swift `case 128` | Java `write(128)`, Swift `writeByte(128)` |
| `129` | `SharedMedia` wire map | `kSharedMediaTag` | Java `case (byte)129`, Swift `case 129` | Java `write(129)`, Swift `writeByte(129)` |
| `130` | `SharedMedia` wire map (legacy duplicate) | `kSharedMediaLegacyTag` | Java `case (byte)130`, Swift `case 130` | unreachable duplicate branch |

Tag `130` is an artifact of pigeon code generation worth understanding precisely, because it looks like a bug and is actually a compatibility requirement. The generated writers on both Java and Swift contain **two consecutive `else if (value instanceof SharedMedia)` / `else if let _value = value as? SharedMedia` branches** with identical bodies; the second is unreachable, so no native side ever emits `130`. The readers, however, register it, and the Dart codec must accept it for wire compatibility with any peer that does. The Dart writer correspondingly has no `SharedAttachment` branch at all — an asymmetry that is safe because the outbound surface only ever carries `SharedMedia` values, never a bare attachment.

Sources: [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L33-L39), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L109-L142), [Messages.java](android/src/main/java/dev/zuraffa/zuraffa_intents/Messages.java#L258-L296), [ZuraffaIntentsApi.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsApi.swift#L24-L54), [ZuraffaIntentsApi.swift](macos/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsApi.swift#L17-L47)

The tag envelope is not optional decoration — it is what makes the native handlers able to cast their argument. The Swift `recordSentMessage` handler does `args[0] as? SharedMedia` on the decoded message, and the Java signature takes a generated `SharedMedia`; without the `129` envelope the decoded value would be a plain map and the cast would fail. This is why the driver wraps the carrier in a **single-element list** rather than sending the entity bare: the list is written by the standard codec, and the entity inside it is what gets tagged. The diagram below traces that outbound path end to end.

```mermaid
flowchart LR
    A["recordSentMessage<br/>conversationIdentifier<br/>conversationName<br/>conversationImageFilePath<br/>serviceName"] --> B["SharedMedia carrier<br/>(4 fields mapped)"]
    B --> C["<Object?>[media]<br/>single-element envelope"]
    C --> D["ShareIntentsApiCodec.writeValue"]
    D --> E["byte 129"]
    E --> F["sharedMediaWireMap<br/>9 keys, nulls preserved"]
    F --> G["attachments → List of<br/>{path, type: index}"]
    G --> H["BasicMessageChannel<br/>dev.flutter.pigeon...recordSentMessage"]
    H --> I["native handler<br/>args[0] as? SharedMedia"]
```

Sources: [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L72-L89), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L120-L128), [ZuraffaIntentsApi.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsApi.swift#L104-L114)

One precision point that trips up integrators: the codec's decode path is **hard-wired to the default apple-like predicate**. `readValueOfType` calls `_decodeAttachment(..., defaultIsAppleLikeUriPath)` and `decodeSharedMedia(readValue(buffer))` with no injection point, so any value arriving through the codec is decoded under the platform default. The injectable `isAppleLikeUriPath` parameter exists only on `decodeSharedMedia` itself, which is the path the driver uses for `getInitialSharedMedia` replies and for stream events. If you need deterministic path handling in tests, exercise the driver with an injected predicate; the codec alone will not honor it.

Sources: [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L130-L141), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L74-L82), [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L61-L70)

## Decoding the Native Plain-Map Shape

The natives never send entity objects back — they send **plain maps**. The Kotlin plugin pushes `eventSink?.success(media.toMap())` into the event channel, and the Swift/Java pigeon handlers wrap `output?.toDictionary()` / `toMap()` into the reply envelope's `result` slot. `decodeSharedMedia` is therefore the real inbound entry point for both the boot-time share and every live share, and it is written to accept exactly that shape: a `Map<dynamic, dynamic>` whose `attachments` entry is a list of two-key maps and whose `recipientIdentifiers` is a list that may contain `null` elements, cast through with `.cast<String?>()` rather than a non-null `List<String>` assumption.

The attachment decoder is deliberately strict about the two keys it needs: `path` is non-null-asserted and cast to `String`, and `type` is non-null-asserted and used as an index into `SharedAttachmentType.values`. That strictness is the mechanism by which a malformed native payload fails loudly at the boundary instead of producing a partially-populated entity. Note also that `decodeSharedMedia` performs an unconditional `message as Map<dynamic, dynamic>` cast, so a `null` message is a type error rather than a decoded `null` — the driver avoids ever reaching that state by checking for a `null` reply first and raising the canonical channel error.

Sources: [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L74-L107), [ZuraffaIntentsPlugin.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/ZuraffaIntentsPlugin.kt#L153-L153), [ZuraffaIntentsApi.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsApi.swift#L90-L95), [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L61-L69)

## Drift Is a Failing Test

The wire contract is protected by a consistency suite that reads the native trees **as text** and asserts the literals and key sets appear where they must. This is the enforcement half of the single-sourcing decision: because the natives are generated or ported code that no Dart compiler can see, the only way to keep the halves synchronized is a test that treats source files as the artifact under verification. The suite covers the event literal across all three native plugins, the three pigeon literals across the Pigeon Java and both Swift APIs, the rebrand (no leftover `zikzak`/`ShareHandler` identifiers), and the nine-key payload set in each native `toMap`/`toDictionary`.

| Check | What it pins | Subject under test |
|---|---|---|
| U38 | Event channel literal identical in Dart module + Kotlin + both Swift plugins | `kSharedMediaStreamChannel` |
| U39 | Three pigeon literals identical in Dart module + Pigeon Java + both Swift APIs | the three `k*Channel` constants |
| U40 | Rebranded plugin classes present; zero leftover source-plugin identifiers | native trees |
| U41 | Every Dart wire key present in each native `toMap`/`toDictionary` | `sharedMediaWireMap` key set |
| A7 / U10 | Dart literals non-empty and re-exported to the consistency scan | `subject_a7()` / `subject_u10()` |

The TDD subjects for these behaviors are thin maps over the wire constants, which keeps the literals as the only thing under test and prevents the consistency check from drifting into an implementation-detail assertion. The broader mutation-testing and zero-survived discipline that surrounds this suite is documented separately.

Sources: [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L726-L897), [a7_test.dart](test/tdd/002-publishable-plugin/a7_test.dart#L13-L63), [a7_subject.dart](lib/tdd/002-publishable-plugin/a7_subject.dart#L11-L16), [u10_subject.dart](lib/tdd/002-publishable-plugin/u10_subject.dart#L11-L16), [spec.md](specs/002-publishable-plugin/spec.md#L250-L259)

## Where to Go Next

The wire module is the foundation for the rest of the inbound transport, and each neighboring concern assumes the shapes defined here. Read [Pigeon Reply Envelopes: Result, Error, and Channel-Error Semantics](17-pigeon-reply-envelopes-result-error-and-channel-error-semantics) for what happens to the `{result, error}` map after `decodeSharedMedia` has produced an entity; [The Apple Path Decoding Quirk and the kIsWeb Short-Circuit](18-the-apple-path-decoding-quirk-and-the-kisweb-short-circuit) for the predicate's evaluation-order contract; and [Event-Channel Broadcast Guarantees and Stream Identity](19-event-channel-broadcast-guarantees-and-stream-identity) for the lazy-singleton stream that consumes the same decoder. For the vocabulary itself, see [Attachment Type Declaration Order as Wire Vocabulary](14-attachment-type-declaration-order-as-wire-vocabulary), and for the enforcement machinery around these literals, [Enforcing Dart–Native Consistency Against Silent Drift](25-enforcing-dart-native-consistency-against-silent-drift).