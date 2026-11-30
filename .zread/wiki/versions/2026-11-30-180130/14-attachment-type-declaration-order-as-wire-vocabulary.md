In this package an attachment's kind is not an abstract tag — it is a **positional integer whose meaning is fixed by the order in which four enum constants are declared**. `SharedAttachmentType` is a four-value Dart enum (`image`, `video`, `audio`, `file`) whose declaration order *is* the protocol: the platform wire form of an attachment is `{path, type: <index>}`, where `<index>` is the enum's declaration-order ordinal. This page documents that vocabulary, the two distinct encodings it participates in (positional index on the platform wire, string name in JSON), the four implementations that must agree on it, and the evolution rule that follows: **appending a kind is safe, reordering or removing one is a breaking change**. Sources: [shared_attachment_type.dart](lib/src/domain/entities/enums/shared_attachment_type.dart#L1-L10), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L48-L52)

## The Vocabulary and Its Two Encodings

The conceptual trap is that "attachment type" travels through this codebase in **two different representations that look similar but are not interchangeable**. On the platform seam (method channel / event channel between Dart and the Kotlin/Swift plugins) the type is an integer index; in the entity JSON surface (`toJson`/`fromJson`) the same type is a lowercase string name. Both representations are generated from the same declaration order, which is why the order is load-bearing in both places even though only one of them is literally positional.

```mermaid
graph LR
    E["SharedAttachmentType<br/>image, video, audio, file"] -->|".index"| I["0 / 1 / 2 / 3"]
    E -->|"enum map"| N["'image' / 'video' / 'audio' / 'file'"]
    I --> W["Platform wire map<br/>{path, type: index}"]
    N --> J["Entity JSON<br/>{path, type: name}"]
    W --> NAT["Kotlin / Swift natives<br/>(read by index)"]
    J --> APP["App-level JSON<br/>(read by name)"]
```

The Dart enum is the single source of truth; the barrel file re-exports it so domain consumers import one path, and the wire codec imports the enum file directly rather than the barrel. Sources: [index.dart](lib/src/domain/entities/enums/index.dart#L1-L5), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L15-L17)

| Representation | Produced by | Example | Consumed by |
| -- | -- | -- | -- |
| Positional index | `attachment.type.index` | `{'path': '/tmp/pic.jpg', 'type': 0}` | Kotlin `Messages.SharedAttachmentType`, Swift `SharedAttachmentType(rawValue:)` |
| String name | `_$SharedAttachmentTypeEnumMap` | `{'path': '/tmp/pic.jpg', 'type': 'image'}` | `json_serializable` round-trips, app persistence |

The wire-map builder is deliberately minimal — exactly two keys, with the type reduced to `.index` — and the doc comment on it states the contract explicitly: the attachment type "rides the wire as the declaration-order index (the plugin's vocabulary; reordering the enum is a breaking change)". Sources: [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L48-L52), [shared_attachment.g.dart](lib/src/domain/entities/shared_attachment/shared_attachment.g.dart#L21-L32)

## Declaration Order Across the Four Implementations

The vocabulary is physically declared four times: once in Dart and once in each native tree. The Kotlin declaration is not hand-written — it is Pigeon-generated with explicit ordinals baked in, which means the generator captured the order at generation time and the Java file now pins it. The two Swift declarations are hand-maintained `Int`-rawValue enums whose implicit raw values (0, 1, 2, 3) follow declaration order exactly as in Dart.

| Implementation | Declaration | Ordinals |
| -- | -- | -- |
| Dart (domain) | `enum SharedAttachmentType { image, video, audio, file }` | implicit 0..3 via `.index` |
| Android (Pigeon-generated Java) | `image(0), video(1), audio(2), file(3)` | explicit constructor args |
| iOS (Swift) | `case image / video / audio / file` on `Int` raw value | implicit 0..3 |
| macOS (Swift) | identical to iOS | implicit 0..3 |

Sources: [shared_attachment_type.dart](lib/src/domain/entities/enums/shared_attachment_type.dart#L9-L9), [Messages.java](android/src/main/java/dev/zuraffa/zuraffa_intents/Messages.java#L25-L35), [SharedModels.swift (iOS)](ios/zuraffa_intents/Sources/zuraffa_intents_models/SharedModels.swift#L3-L8), [SharedModels.swift (macOS)](macos/zuraffa_intents/Sources/zuraffa_intents_models/SharedModels.swift#L3-L8)

The Kotlin plugin never touches ordinals directly — it maps MIME types to the generated enum constants by name (`Messages.SharedAttachmentType.image`, `.video`, `.audio`, else `.file`), and the Pigeon codec serializes the constant's baked-in index. The Swift plugins do the same by case name, and serialize via `type.rawValue` in `toDictionary()`. Sources: [ZuraffaIntentsPlugin.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/ZuraffaIntentsPlugin.kt#L186-L194), [SharedModels.swift (iOS)](ios/zuraffa_intents/Sources/zuraffa_intents_models/SharedModels.swift#L19-L21)

## Encode and Decode Paths

Encoding is trivial and total: one expression, `attachment.type.index`. Decoding is the asymmetric side — Dart performs a **positional list lookup**, `SharedAttachmentType.values[map['type']! as int]`, which is total only for indices in `0..3`; any other integer throws. The same decode function serves both the tag-128 codec path (a `SharedAttachment` envelope) and the plain-map path (the nine-key `SharedMedia` map the natives emit on the event channel and in reply results), so the index vocabulary is enforced identically regardless of which envelope carried it.

```mermaid
sequenceDiagram
    participant D as Dart domain
    participant W as share_intents_wire
    participant N as Native plugin
    D->>W: SharedAttachment(path, type)
    W->>N: {path, type: type.index}
    N-->>W: {path, type: int} (toMap/toDictionary)
    W-->>D: SharedAttachmentType.values[int]
    Note over W,D: index must be 0..3 or decode throws
```

Sources: [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L51-L52), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L100-L107), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L130-L141)

On the Apple sides, decode is `SharedAttachmentType.init(rawValue:)` — with one asymmetry worth knowing: `fromMap` force-unwraps the raw-value lookup (a bad index crashes), while `fromJson` defensively falls back to `.file` for both a missing and an unrecognized `type`. The Dart side has no such fallback; an out-of-range index is a hard `RangeError`. Sources: [SharedModels.swift (iOS)](ios/zuraffa_intents/Sources/zuraffa_intents_models/SharedModels.swift#L23-L31), [SharedModels.swift (iOS)](ios/zuraffa_intents/Sources/zuraffa_intents_models/SharedModels.swift#L84-L89), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L105-L105)

## The Evolution Contract: Append vs. Reorder

Because the wire form is positional, the enum is an **append-only registry** from the protocol's perspective. Adding `pdf` after `file` gives it index 4; every existing index keeps its meaning and old peers on the wire (an older app build, a cached native binary) still decode correctly. Inserting `pdf` between `audio` and `file`, or renaming a case, silently redefines indices 2 and 3 — every attachment of those kinds crossing the seam decodes as the wrong type, with no error raised anywhere.

| Mutation | Wire effect | Verdict |
| -- | -- | -- |
| Append a new case at the end | new index assigned; 0..3 unchanged | Safe (forward-compatible) |
| Reorder existing cases | indices re-assigned; peers mis-decode | Breaking |
| Remove a case | later indices shift; peers mis-decode | Breaking |
| Rename a case (same position) | index unchanged; JSON name changes | Wire-safe, JSON-breaking |

The spec pins this as **FR-001**: the enum "MUST expose exactly the four share attachment kinds — `image`, `video`, `audio`, `file` — in declaration order with stable indices 0..3 (the plugin's wire vocabulary; the Pigeon codec encodes attachment types by index, so reordering is a breaking change)". The spec-002 wire-fidelity requirement repeats the wire form `{path, type: <index>}` as a MUST. Sources: [spec.md](specs/001-intents-port/spec.md#L156-L161), [spec.md](specs/002-publishable-plugin/spec.md#L191-L191)

## How the Order Is Enforced

Three layers pin the vocabulary, and they fail loudly rather than drifting. The unit behavior **U1** asserts the exact name sequence and that `values[i].index == i` for every position — a direct tripwire on reordering. The platform-interface suite's **U20** asserts the literal wire maps `type: 0/1/2/3` for the four kinds, and **U23/U24** decode native-shaped maps and tag-128 envelopes back into the matching constants, covering the decode direction. Because the natives are pinned by the spec-002 consistency suite rather than by review, drift between the Dart enum and the Kotlin/Swift declarations is a failing test. Sources: [u1_test.dart](test/tdd/001-intents-port/u1_test.dart#L18-L37), [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L58-L96), [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L169-L222), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L1-L8)

| Guard | Asserts | Direction |
| -- | -- | -- |
| U1 (spec 001, FR-001) | name order + `index == position`, length 4 | declaration |
| U20 (platform suite) | literal `{path, type: 0..3}` wire maps | encode |
| U23 / U24 (platform suite) | native maps and tag-128 envelopes decode to the right constant | decode |
| Spec-002 consistency suite (U38..U40) | Dart literals match the native sources | cross-language |

Note that the U1 test and its subject were hand-delta'd against the real entity surface (the generator's fallback emitted a guard-only assertion), so the order guarantee is exercised against `SharedAttachmentType.values` itself rather than a stub. Sources: [u1_test.dart](test/tdd/001-intents-port/u1_test.dart#L8-L11), [u1_subject.dart](lib/tdd/001-intents-port/u1_subject.dart#L20-L21)

## Practical Rules for Working With the Vocabulary

Treat the enum declaration as a **versioned protocol artifact**, not ordinary code. When a new attachment kind is genuinely needed, append it, then update the Pigeon-generated `Messages.java` (regenerate, never hand-edit the ordinals), both Swift enums, the JSON enum map in `shared_attachment.g.dart`, and the U1/U20 expectations in one change. Never "tidy" the declaration order, and never insert a case mid-list for readability. If a kind must be retired, leave the constant in place and stop producing it — removal shifts every later index. Sources: [Messages.java](android/src/main/java/dev/zuraffa/zuraffa_intents/Messages.java#L25-L35), [shared_attachment.g.dart](lib/src/domain/entities/shared_attachment/shared_attachment.g.dart#L27-L32), [u1_test.dart](test/tdd/001-intents-port/u1_test.dart#L22-L35)

## Where to Go Next

The vocabulary is one half of the entity story; the generated immutability and JSON fidelity of the entities that carry it are covered in [Zorphy Code Generation, Immutability, and JSON Fidelity](15-zorphy-code-generation-immutability-and-json-fidelity), and the full nine-key envelope the attachment map rides inside is specified in [Channel Names, Nine-Key Wire Maps, and the Type-Tagged Codec](16-channel-names-nine-key-wire-maps-and-the-type-tagged-codec). For the native side of the same literals, see [iOS and macOS Swift Plugins, URL Schemes, and Intent Donation](24-ios-and-macos-swift-plugins-url-schemes-and-intent-donation) and [Enforcing Dart–Native Consistency Against Silent Drift](25-enforcing-dart-native-consistency-against-silent-drift); the entity shapes themselves are introduced in [SharedMedia and SharedAttachment Entity Shapes](13-sharedmedia-and-sharedattachment-entity-shapes).