Every share that crosses the seam — the boot-time initial payload and each live broadcast event — arrives in application code as a single immutable **SharedMedia** value, and every file inside that payload is a **SharedAttachment**. These two classes are the entire domain vocabulary of the inbound side: the facade returns them, the stream emits them, and no adapter detail leaks past them. This page documents their exact field shapes, nullability semantics, and the generated surface (equality, JSON, copy/patch helpers) that makes them safe to treat as values, and it stops precisely where the wire codec and the attachment-type ordering take over.

## The Two-Entity Topology

The relationship is a plain one-to-many composition with no back-reference: a `SharedMedia` holds an optional list of attachments alongside eight optional scalar fields, and each `SharedAttachment` is a required `(path, type)` pair whose `type` is drawn from a four-value enum. Nothing in the domain layer knows about channels, Pigeon, or platform code — the port contract speaks only these types, and both the method-channel adapter and the in-memory test double produce them.

```mermaid
classDiagram
    class SharedMedia {
        +List~SharedAttachment~? attachments
        +List~String~~? recipientIdentifiers
        +String? conversationIdentifier
        +String? content
        +String? speakableGroupName
        +String? serviceName
        +String? senderIdentifier
        +String? imageFilePath
        +String? subject
    }
    class SharedAttachment {
        +String path
        +SharedAttachmentType type
    }
    class SharedAttachmentType {
        <<enumeration>>
        image
        video
        audio
        file
    }
    SharedMedia "1" o-- "0..*" SharedAttachment : attachments
    SharedAttachment ..> SharedAttachmentType : type
```

Sources: [shared_media.dart](lib/src/domain/entities/shared_media/shared_media.dart#L1-L43), [shared_attachment.dart](lib/src/domain/entities/shared_attachment/shared_attachment.dart#L1-L17), [share_intent_port.dart](lib/src/domain/intents/share_intent_port.dart#L8-L39)

## SharedMedia: Nine Optional Fields

The authoring form of the entity is an abstract `$SharedMedia` class annotated `@Zorphy(generateJson: true)`, where each field is declared as a getter; the generator emits the concrete `SharedMedia` class as a part file. **Every one of the nine fields is nullable**, which is a deliberate wire-fidelity decision rather than laziness: a text-only share has no attachments, and an attachment-only share has no content, so a single shape must accommodate both without sentinel values. Two fields carry platform provenance in their doc comments — `recipientIdentifiers`, `serviceName`, `senderIdentifier`, and `imageFilePath` are marked iOS-only — and `conversationIdentifier` is populated only when the user picks a suggestion previously recorded through the outbound recording API.

| Field | Dart type | Meaning |
| --- | --- | --- |
| `attachments` | `List<SharedAttachment>?` | Files handed over by the share sheet |
| `recipientIdentifiers` | `List<String?>?` | iOS share-intent recipients; note the nullable elements |
| `conversationIdentifier` | `String?` | Conversation the content went to (from a recorded suggestion) |
| `content` | `String?` | Shared text; a URL counts as text |
| `speakableGroupName` | `String?` | Recipient name, when specified |
| `serviceName` | `String?` | iOS: service that sent the content |
| `senderIdentifier` | `String?` | iOS: identifier of the sharing sender |
| `imageFilePath` | `String?` | iOS: device path of the sender's image |
| `subject` | `String?` | Subject of the shared content |

Sources: [shared_media.dart](lib/src/domain/entities/shared_media/shared_media.dart#L8-L42), [shared_media.zorphy.dart](lib/src/domain/entities/shared_media/shared_media.zorphy.dart#L11-L45)

The generated constructor mirrors the declaration order exactly and makes every parameter optional, so `SharedMedia()` is a valid empty payload and `SharedMedia(content: 'hi')` is a valid text-only one. Because the fields are `final` on the generated class, immutability is structural: the only way to produce a modified value is `copyWith`, `copyWithField`, or the patch API.

Sources: [shared_media.zorphy.dart](lib/src/domain/entities/shared_media/shared_media.zorphy.dart#L13-L44)

## SharedAttachment: Two Required Fields

`SharedAttachment` is the minimal case of the same generator pattern, and the contrast with `SharedMedia` is instructive: both fields are **required and non-nullable**, because an attachment without a path or without a type is meaningless. The concrete class therefore has a two-positional-named-required constructor and a two-field `copyWith` whose `??` fallbacks can never actually fall back to null.

Sources: [shared_attachment.dart](lib/src/domain/entities/shared_attachment/shared_attachment.dart#L8-L17), [shared_attachment.zorphy.dart](lib/src/domain/entities/shared_attachment/shared_attachment.dart#L11-L27)

| Aspect | SharedMedia | SharedAttachment |
| --- | --- | --- |
| Field count | 9 | 2 |
| Nullability | all nullable | none nullable |
| Constructor | all-optional named | two required named |
| Collection field | `attachments`, `recipientIdentifiers` | none |
| Enum field | none | `type` |

Sources: [shared_media.zorphy.dart](lib/src/domain/entities/shared_media/shared_media.zorphy.dart#L13-L23), [shared_attachment.zorphy.dart](lib/src/domain/entities/shared_attachment/shared_attachment.zorphy.dart#L13-L16)

The `type` field is typed by `SharedAttachmentType`, an auto-generated enum with the values `image`, `video`, `audio`, `file`, exported through an enum barrel and then through the package's public library file. Its declaration order is load-bearing for the native codec, which is documented on the enum itself and analysed separately in [Attachment Type Declaration Order as Wire Vocabulary](14-attachment-type-declaration-order-as-wire-vocabulary).

Sources: [shared_attachment_type.dart](lib/src/domain/entities/enums/shared_attachment_type.dart#L1-L10), [index.dart](lib/src/domain/entities/enums/index.dart#L1-L5), [zuraffa_intents.dart](lib/zuraffa_intents.dart#L25-L35)

## The Generated Value Surface

Both entities are annotated `@Zorphy(generateJson: true)`, and each ships three generated siblings: a `.zorphy.dart` part holding the concrete class plus helpers, a `.g.dart` part holding `json_serializable` conversions, and the hand-authored declaration file. The practical consequence for an intermediate developer is that **you never write equality, `hashCode`, `toString`, or JSON code for these types** — you read the generated surface instead.

| Generated member | SharedMedia | SharedAttachment | Purpose |
| --- | --- | --- | --- |
| `==` / `hashCode` | field-wise, all 9 | field-wise, both | value semantics for stream diffing |
| `toJson()` / `toJsonLean()` | yes | yes | map conversion; lean strips `__typename` |
| `copyWith` / `copyWithField` | yes | yes | immutable update |
| `patchWith…` / `…Patch` | yes, incl. `updateAttachmentsAt` | yes | deferred, composable updates |
| `has…` / `no…` / `…Required` | 9 triples | `hasPath`/`noPath` + `isType…` | null-safe predicates |
| `…Fields` descriptors | yes | yes | typed field references |

Sources: [shared_media.zorphy.dart](lib/src/domain/entities/shared_media/shared_media.zorphy.dart#L231-L300), [shared_attachment.zorphy.dart](lib/src/domain/entities/shared_attachment/shared_attachment.zorphy.dart#L80-L141), [shared_attachment.zorphy.dart](lib/src/domain/entities/shared_attachment/shared_attachment.zorphy.dart#L143-L199)

Equality is generated as a full field conjunction guarded by an `identical` fast path, and `hashCode` uses `Object.hash` over the same fields, so two `SharedMedia` values decoded from identical wire maps compare equal — the property that lets consumers deduplicate or diff stream events without bespoke comparison logic. `SharedAttachment` equality is the two-field analogue.

Sources: [shared_media.zorphy.dart](lib/src/domain/entities/shared_media/shared_media.zorphy.dart#L231-L259), [shared_attachment.zorphy.dart](lib/src/domain/entities/shared_attachment/shared_attachment.zorphy.dart#L80-L91)

The `has…`/`no…`/`…Required` extension is where nullability is actually consumed. Note the asymmetry the generator produces: for `SharedMedia`'s nullable strings, `hasContent` is `content?.isNotEmpty == true` and `noContent` is `content?.isEmpty ?? true` — both treat null as absent — while `contentRequired` throws a `StateError` naming the field. For collections, `noAttachments` is `attachments?.isEmpty ?? true`, so a null list and an empty list are indistinguishable through the predicates. Prefer these helpers over manual null checks; they encode the intended "absent means empty" reading in one place.

Sources: [shared_media.zorphy.dart](lib/src/domain/entities/shared_media/shared_media.zorphy.dart#L302-L353), [shared_media.zorphy.dart](lib/src/domain/entities/shared_media/shared_media.zorphy.dart#L394-L419)

## JSON Fidelity and Checked Decoding

The `.g.dart` parts use `$checkedCreate` with `$checkedConvert` for every field, so a type mismatch on the wire surfaces as a descriptive checked-cast error rather than a silent coercion. `SharedMedia.fromJson` delegates each element of `attachments` to `SharedAttachment.fromJson`, and `recipientIdentifiers` is decoded as `List<dynamic>?` mapped through `e as String?`, preserving the nullable-element shape. On the encode side, `json_serializable`'s `?` spread omits null fields entirely, and `type` round-trips through a name map (`image`/`video`/`audio`/`file`) rather than an index — the index-based encoding belongs to the native wire, not to `toJson`.

Sources: [shared_media.g.dart](lib/src/domain/entities/shared_media/shared_media.g.dart#L9-L53), [shared_attachment.g.dart](lib/src/domain/entities/shared_attachment/shared_attachment.g.dart#L9-L32)

`toJsonLean()` is `toJson()` followed by a recursive sanitizer that removes `__typename` keys from nested maps and lists. It exists for consumers that compare or log JSON structurally; ordinary persistence should use `toJson()`.

Sources: [shared_media.zorphy.dart](lib/src/domain/entities/shared_media/shared_media.zorphy.dart#L283-L299)

## Immutability, Patches, and Field Descriptors

Three generated update mechanisms coexist, and choosing among them is a readability decision rather than a capability one. `copyWith` is the everyday tool. `copyWithField` takes a typed `Field<T, V>` descriptor from `SharedMediaFields`/`SharedAttachmentFields` and switches on `field.name`, throwing `ArgumentError.value` for unknown names — useful when the field is selected dynamically. The patch API is the most expressive: a `SharedMediaPatch` accumulates named setters into a `patchMap`, and `patchWithSharedMedia` interprets each entry as a value, a function of the current field, or a nested `Patch`, which is how `updateAttachmentsAt(index, …)` performs an index-scoped edit of one attachment without rebuilding the list by hand.

Sources: [shared_media.zorphy.dart](lib/src/domain/entities/shared_media/shared_media.zorphy.dart#L46-L102), [shared_media.zorphy.dart](lib/src/domain/entities/shared_media/shared_media.zorphy.dart#L439-L503), [shared_media.zorphy.dart](lib/src/domain/entities/shared_media/shared_media.zorphy.dart#L505-L581)

One structural caveat follows from the `??` implementation of `copyWith`: because a null argument means "keep the current value", **`copyWith` cannot set a field to null**. To clear a field you must use the patch API, whose `patchMap.containsKey` check distinguishes "absent" from "present but null". This is the single most common surprise when working with these entities.

Sources: [shared_media.zorphy.dart](lib/src/domain/entities/shared_media/shared_media.zorphy.dart#L57-L68), [shared_media.zorphy.dart](lib/src/domain/entities/shared_media/shared_media.zorphy.dart#L131-L141)

## Where the Shapes Are Produced

Entities are never constructed by application code in the normal path; they are produced at the transport boundary and handed up unchanged. The wire decoder builds a `SharedMedia` from the nine-key map, mapping each attachment through `_decodeAttachment` (which applies `Uri.decodeFull` on Apple-like paths and resolves `type` by enum index), and the facade exposes exactly `Future<SharedMedia?> getInitialSharedMedia()` plus `Stream<SharedMedia> sharedMediaStream`. The in-memory adapter constructs `SharedMedia` literals directly, which is why the all-optional constructor matters for test ergonomics. Both the entity declarations and the enum are re-exported from the package barrel, so consumers import `package:zuraffa_intents/zuraffa_intents.dart` and nothing else.

Sources: [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L78-L107), [share_intent_service.dart](lib/src/share_intent_service.dart#L64-L89), [in_memory_share_intent_adapter.dart](lib/src/data/intents/in_memory_share_intent_adapter.dart#L44-L64), [zuraffa_intents.dart](lib/zuraffa_intents.dart#L25-L35)

## Reading Next

The enum's index semantics are the other half of the attachment contract — continue with [Attachment Type Declaration Order as Wire Vocabulary](14-attachment-type-declaration-order-as-wire-vocabulary), then read [Zorphy Code Generation, Immutability, and JSON Fidelity](15-zorphy-code-generation-immutability-and-json-fidelity) for the generator as a system. To see these shapes travel, follow [Channel Names, Nine-Key Wire Maps, and the Type-Tagged Codec](16-channel-names-nine-key-wire-maps-and-the-type-tagged-codec) and [Pigeon Reply Envelopes: Result, Error, and Channel-Error Semantics](17-pigeon-reply-envelopes-result-error-and-channel-error-semantics); for consumption patterns, return to [Consuming Live Shares from the Broadcast Stream](4-consuming-live-shares-from-the-broadcast-stream) and [Receiving the Boot-Time Initial Share, Repeatably Until Reset](3-receiving-the-boot-time-initial-share-repeatably-until-reset).