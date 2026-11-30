`SharedMedia` and `SharedAttachment` are not hand-written classes. They are **58 lines of abstract declaration that expand into 908 lines of generated implementation**, and the expansion is where every property the rest of the package relies on actually comes from: immutability, field-based equality, `copyWith`, the patch algebra, and the `toJson`/`fromJson` pair. This page treats the generator as a system rather than a convenience — what it emits, which emitted member carries which guarantee, how JSON fidelity is mechanically produced (and precisely where it is *lossy*), and how the repository keeps the generated surface pinned against silent drift. The entity shapes themselves are introduced in [SharedMedia and SharedAttachment Entity Shapes](13-sharedmedia-and-sharedattachment-entity-shapes); the wire vocabulary that shares the enum is covered in [Attachment Type Declaration Order as Wire Vocabulary](14-attachment-type-declaration-order-as-wire-vocabulary).

## The Declaration/Generation Split

The build is a two-stage pipeline in which the Zorphy builder runs *before* `json_serializable` and hands it a concrete class to annotate. `build.yaml` enables `zorphy:zorphy` and `source_gen:combining_builder` for `lib/src/**` and `test/**`, and the Zorphy builder itself declares `runs_before: ["json_serializable:json_serializable"]` with `build_to: source` — so the `.zorphy.dart` part exists on disk before the JSON builder reads the library, and the `@JsonSerializable` annotation the Zorphy generator synthesises is what the second stage consumes. The practical consequence is that **you configure JSON behaviour in the annotation, not in `build.yaml`**: `mergeConfig` resolves every option as `annotation.X ?? config.X`, so the generator-emitted `JsonSerializable(explicitToJson: true, checked: true)` overrides the builder-level `explicit_to_json: false` for these two classes, while `include_if_null: false` survives because the annotation leaves it null.
Sources: [build.yaml](build.yaml#L1-L20), [shared_media.zorphy.dart](lib/src/domain/entities/shared_media/shared_media.zorphy.dart#L11-L11), [pubspec.yaml](pubspec.yaml#L40-L48)

```mermaid
graph TD
    A["shared_media.dart<br/>@Zorphy(generateJson: true)<br/>abstract class $SharedMedia"] -->|"zorphy:zorphy<br/>(runs_before json_serializable)"| B["shared_media.zorphy.dart<br/>class SharedMedia + copyWith<br/>patch / Fields / compareTo"]
    B -->|"source_gen:combining_builder<br/>+ synthesised @JsonSerializable"| C["json_serializable<br/>(checked: true, explicitToJson: true)"]
    C --> D["shared_media.g.dart<br/>_$SharedMediaFromJson<br/>_$SharedMediaToJson"]
    B --> E["part files of one library<br/>shared_media.dart"]
    D --> E
```

Each entity is a three-file library plus, for the enum, a generated barrel. The declaration file owns the contract and the `part` directives; the two generated parts are committed to the repository rather than produced at build time in CI, which is an explicit task in the spec's green phase (`dart run build_runner build --delete-conflicting-outputs`, then commit the outputs). Note the provenance asymmetry between the two generated parts: `.g.dart` carries the canonical `// GENERATED CODE - DO NOT MODIFY BY HAND` marker, while `.zorphy.dart` opens with formatter directives and `// ignore_for_file` suppressions instead — the file whose contract you are most likely to read is the one that does not announce itself as generated.
Sources: [shared_media.dart](lib/src/domain/entities/shared_media/shared_media.dart#L1-L6), [shared_media.g.dart](lib/src/domain/entities/shared_media/shared_media.g.dart#L1-L3), [shared_attachment.zorphy.dart](lib/src/domain/entities/shared_attachment/shared_attachment.zorphy.dart#L1-L5), [tasks.md](specs/001-intents-port/tasks.md#L36-L40)

| File | Lines | Role | Marker |
| --- | --- | --- | --- |
| `shared_media.dart` | 42 | `@Zorphy` declaration, `$`-prefixed abstract getters, `part` order | hand-authored |
| `shared_media.zorphy.dart` | 624 | concrete immutable class, copyWith/patch/Fields/compareTo | `// ignore_for_file`, `ZorphyGenerator` banner |
| `shared_media.g.dart` | 53 | `_$…FromJson` / `_$…ToJson` + enum map | `GENERATED CODE - DO NOT MODIFY BY HAND` |
| `shared_attachment.dart` | 16 | declaration (2 required fields) | hand-authored |
| `shared_attachment.zorphy.dart` | 199 | concrete class + helpers | `ZorphyGenerator` banner |
| `shared_attachment.g.dart` | 32 | conversions + `_$SharedAttachmentTypeEnumMap` | `GENERATED CODE` |

The declaration surface is minimal by design: `$SharedMedia` declares nine getters and nothing else, `$SharedAttachment` two. Nullability in the declaration is the *only* input the generator has for deciding constructor optionality, `copyWith` parameter types, and JSON null handling — `List<String?>? get recipientIdentifiers` becomes an optional `this.recipientIdentifiers` parameter typed `List<String?>?`, a `final` field of the same type, and a null-aware JSON entry, all from the two `?` characters.
Sources: [shared_media.dart](lib/src/domain/entities/shared_media/shared_media.dart#L10-L42), [shared_attachment.dart](lib/src/domain/entities/shared_attachment/shared_attachment.dart#L9-L16)

## What the Generator Emits: the Immutable Core

Immutability is emitted as `FieldModifier.final` on every field, with the constructor taking field-formal parameters (`required String this.path` for non-nullable, `String? this.content` for nullable). There is no setter anywhere in the generated class and no mutable collection is exposed — `attachments` is `final List<SharedAttachment>?`, so the *reference* cannot be reassigned even though the list object itself is not wrapped. Every "modification" is therefore a constructor call in disguise, which is why the migration away from `zikzak_share_handler` fails at compile time rather than at runtime for code that assigned to `media.content`.
Sources: [shared_attachment.zorphy.dart](lib/src/domain/entities/shared_attachment/shared_attachment.zorphy.dart#L11-L27), [shared_media.zorphy.dart](lib/src/domain/entities/shared_media/shared_media.zorphy.dart#L28-L44), [8-migrating-from-zikzak_share_handler](8-migrating-from-zikzak_share_handler)

`copyWith` is generated with one parameter per field, each `field ?? this.field`. That single `??` is the entire semantics of the update API, and it has a sharp edge worth internalising: **`null` means "keep", never "clear"**. A `copyWith(content: null)` returns an instance whose `content` is the receiver's `content`; there is no way to null a field through `copyWith`, and `copyWithField` inherits the same limitation because it delegates. The generated patch API is the deliberate escape hatch: `patchWithSharedMedia` tests `_patchMap.containsKey(...)` rather than the value, so an *absent* key keeps, an *explicit null* clears, and a value replaces — a three-state update algebra that `copyWith` cannot express. Function-valued patch entries receive the current field value and return the replacement, and `SharedAttachmentPatch`-typed entries recurse via `applyTo`, which is how `updateAttachmentsAt` performs a nested, index-scoped patch without mutating the receiver's list.
Sources: [shared_media.zorphy.dart](lib/src/domain/entities/shared_media/shared_media.zorphy.dart#L46-L69), [shared_media.zorphy.dart](lib/src/domain/entities/shared_media/shared_media.zorphy.dart#L128-L141), [shared_media.zorphy.dart](lib/src/domain/entities/shared_media/shared_media.zorphy.dart#L449-L503), [shared_attachment.zorphy.dart](lib/src/domain/entities/shared_attachment/shared_attachment.zorphy.dart#L55-L78)

| Generated member | Mechanism | Observable contract | Pinned by |
| --- | --- | --- | --- |
| `copyWith` | `field ?? this.field` | replaces given fields, `null` = keep | U2, U5, U7 |
| `copyWithField` | `switch` on `Field.name`, delegates to `copyWith` | typed single-field update; unknown name throws `ArgumentError` | not exercised |
| `patchWithX` | `patchMap.containsKey` three-state | absent keeps / null clears / value replaces | not exercised |
| `XFields` | `abstract final class` of `Field<E,T>` descriptors | static, const, with value extractors | not exercised |
| `compareToX` | per-field `!=` producing thunks | diff map of changed fields only | not exercised |
| `hasX` / `noX` / `xRequired` | extension getters | null/empty predicates; `*Required` throws `StateError` | indirectly |
| `toJsonLean` | `_$…ToJson` + `_sanitizeJson` | JSON without `__typename` | not exercised |
| `==` / `hashCode` / `toString` | field conjunction / `Object.hash` | value semantics | U2, U3, U5 |

The right-hand column is a real finding, not an omission in this page: a repository-wide search for `toJsonLean`, `patchWith`, `copyWithField`, and `Fields.` outside the generated files returns nothing. The suite pins `copyWith`, equality, `hashCode`, and JSON round-trips; the patch/field/compareTo surface — roughly the larger half of the generated volume — is **generated, committed, and unexercised**. It is available to consumers, but no test in this repository would notice if a generator upgrade changed it.
Sources: [shared_media.zorphy.dart](lib/src/domain/entities/shared_media/shared_media.zorphy.dart#L302-L419), [shared_media.zorphy.dart](lib/src/domain/entities/shared_media/shared_media.zorphy.dart#L583-L624), [shared_attachment.zorphy.dart](lib/src/domain/entities/shared_attachment/shared_attachment.zorphy.dart#L117-L199)

## JSON Fidelity: One Entity, Two Encodings

`toJson` is not a member of the class — it is an extension method (`SharedMediaSerialization`, `SharedAttachmentSerialization`) that forwards to the `json_serializable`-generated top-level function. `fromJson` is a generated factory on the class. The pair is symmetric in *values* and asymmetric in *presence*, and the asymmetry is the whole story of JSON fidelity here.

```mermaid
sequenceDiagram
    participant App
    participant E as SharedMedia (zorphy)
    participant G as _$SharedMediaToJson
    participant J as JSON map
    App->>E: SharedMedia(content: 'x')
    E->>G: toJson() (extension)
    G-->>J: {'content': 'x'} — nulls omitted
    Note over J: absent vs explicit null indistinguishable
    App->>E: SharedMedia.fromJson(j)
    E->>G: _$SharedMediaFromJson (checked)
    G-->>App: content: 'x', all others null
```

Omission is produced by the null-aware map entry: the generated `_$SharedMediaToJson` writes `'content': ?instance.content`, and the leading `?` is emitted precisely because `_canWriteJsonWithoutNullCheck` returned false for a nullable field with `includeIfNull == false`. The result is that a minimal `SharedMedia()` serialises to `{}` and a populated one carries only its present keys — which is exactly what FR-004 demands ("a minimal instance … its JSON omits absent fields") and what behavior U4 asserts with `minimalJson.containsKey('content') == false`. The corollary is a genuine fidelity limit: because omission and explicit `null` both decode to `null` (`v as String?` accepts a missing key and a null value identically), **JSON round-trips preserve values but not the absent/null distinction**. Only the platform wire map preserves it, by always writing all nine keys — the contrast is specified deliberately on the wire side.
Sources: [shared_media.g.dart](lib/src/domain/entities/shared_media/shared_media.g.dart#L42-L53), [shared_media.zorphy.dart](lib/src/domain/entities/shared_media/shared_media.zorphy.dart#L421-L425), [u4_test.dart](test/tdd/001-intents-port/u4_test.dart#L70-L78), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L54-L72)

| Dimension | Entity JSON (`toJson`/`fromJson`) | Platform wire map |
| --- | --- | --- |
| Producer | `_$…ToJson` via extension | `sharedMediaWireMap` |
| Absent optionals | key omitted (`?` entry) | all nine keys always present, `null` values |
| Attachment type | enum **name** via `_$…TypeEnumMap` | enum **index** via `.index` |
| Nested attachments | `Map<String, dynamic>` | `Map<Object?, Object?>` wire maps |
| Failure mode | `CheckedFromJsonException` with key | positional lookup / cast error |
| Contract | FR-003, FR-004 | FR-002 (spec 002) |

Decoding is generated in **checked mode**, which is not a cosmetic flag: `$checkedCreate` wraps the constructor invocation and `$checkedConvert` wraps each field conversion, so any cast or enum failure is rethrown as a `CheckedFromJsonException` carrying the class name, the source map, and the offending key. For `SharedAttachment.fromJson({'path': 42})` the failure names `path`; for an unrecognised `type` string, `$enumDecode` throws an `ArgumentError` listing the supported values and `$checkedConvert` attributes it to `type`. This is the property that makes the JSON seam diagnosable, and it is a direct consequence of the generator hard-coding `checked: true` rather than inheriting the builder default.
Sources: [shared_attachment.g.dart](lib/src/domain/entities/shared_attachment/shared_attachment.g.dart#L9-L32), [shared_media.g.dart](lib/src/domain/entities/shared_media/shared_media.g.dart#L9-L40)

The enum carries the same value in two encodings, and the generator picks the *name* encoding while the wire picks the *index* encoding. `_$SharedAttachmentTypeEnumMap` is a const four-entry map from constant to string, used symmetrically by `_$SharedAttachmentToJson` (`…EnumMap[instance.type]!`) and by `$enumDecode` on the way in; the wire codec instead reduces the type to `attachment.type.index`. Both encodings are total over the four declared constants, but only the name encoding is *self-describing* — a JSON payload containing `"type": "image"` survives an enum reordering that would silently corrupt an index-based payload.
Sources: [shared_attachment.g.dart](lib/src/domain/entities/shared_attachment/shared_attachment.g.dart#L21-L32), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L48-L52), [14-attachment-type-declaration-order-as-wire-vocabulary](14-attachment-type-declaration-order-as-wire-vocabulary)

## Equality as the Fidelity Oracle

Generated `==` is a field conjunction guarded by an identity fast path, and `hashCode` is `Object.hash` over the same fields in declaration order; `toString` interpolates every field. Because both are derived from the same field list as the constructor and the JSON functions, the three surfaces cannot disagree about what the entity *is* — and that gives the test suite a cheap, total oracle for JSON fidelity: **decode and compare**. Behavior U3 closes the loop on the attachment (`SharedAttachment.fromJson(original.toJson())` equals `original`, with `path` and `type` asserted individually first), and U5 does the same for a scalar-only media instance.
Sources: [shared_media.zorphy.dart](lib/src/domain/entities/shared_media/shared_media.zorphy.dart#L231-L259), [shared_attachment.zorphy.dart](lib/src/domain/entities/shared_attachment/shared_attachment.zorphy.dart#L80-L96), [u3_test.dart](test/tdd/001-intents-port/u3_test.dart#L30-L38), [u5_test.dart](test/tdd/001-intents-port/u5_test.dart#L73-L87)

One caveat follows directly from `==` being a field conjunction over a `List` field: Dart list equality is *identity*, so two independently decoded populated `SharedMedia` instances are **not** equal even when every element matches. The generated test for U4 encodes exactly this distinction — the fully-populated carrier is compared field-by-field (including `attachments` element-wise and the `null` inside `recipientIdentifiers`), while whole-instance equality is asserted only on the scalar-field carrier. Reading `expect(back, populated)` as a general round-trip law would be a mistake; the law is "equal field values", and for nested lists that means element-wise comparison.
Sources: [shared_media.zorphy.dart](lib/src/domain/entities/shared_media/shared_media.zorphy.dart#L234-L243), [u4_test.dart](test/tdd/001-intents-port/u4_test.dart#L49-L68), [u4_subject.dart](lib/tdd/001-intents-port/u4_subject.dart#L20-L37)

## Regeneration, Version Pinning, and Drift

The generated files are build products under version control, so their reproducibility depends entirely on the generator version resolving at build time. `pubspec.yaml` pins `zorphy_annotation: ^2.5.1` as a direct dependency and `json_serializable: ^6.14.1` as a dev dependency; the CHANGELOG records that release 7.6.0 raised `zorphy`/`zorphy_annotation` fleet-wide to `^2.5.1` **and regenerated all entities from scratch** — the regeneration is treated as part of the release, not as an incidental rebuild. Because `pubspec.lock` is gitignored for this library package, CI resolves the constraint freshly rather than replaying a committed lock; the local root lock in this checkout is stale (it still records `zorphy`/`zorphy_annotation` 2.4.4) while the example app's lock resolves 2.5.1, which is precisely the failure mode the ignore rule trades away reproducibility to avoid.
Sources: [pubspec.yaml](pubspec.yaml#L31-L48), [CHANGELOG.md](CHANGELOG.md#L5-L7), [.gitignore](.gitignore#L5-L7), [pubspec.lock](pubspec.lock#L864-L878), [example/pubspec.lock](example/pubspec.lock#L741-L756)

Drift in the *generated* surface is caught by mutation testing rather than by review. The deliberate-mutant matrix for spec 001 targets the JSON functions directly: U4 mutates the generated attachment `toJson` to emit a constant `'/mutant'` path, U5 mutates the generated media `toJson` to emit a constant `senderIdentifier`, and U6 deletes the null-aware `?subject` entry so absent fields reappear in the JSON — all three are killed, and the matrix closes at 19/19 KILLED, 0 SURVIVED. That is the mechanism that makes "the generator emitted something subtly different" a red test instead of a merged regression.
Sources: [mutant-run.md](specs/001-intents-port/tdd/mutant-run.md#L8-L10), [mutant-run.md](specs/001-intents-port/tdd/mutant-run.md#L25-L25), [27-mutation-testing-and-the-zero-survived-standard](27-mutation-testing-and-the-zero-survived-standard)

The evidence chain has one documented discontinuity that advanced readers should know about. The generated behavior tests U2–U5 originally received the generator's *fallback* assertion (a guard-only check that passes for any non-throwing subject); they were hand-delta'd to assert the observable outcomes the behaviors actually name, against the real entity surface, under the `arrrrny/zuraffa#1420` workaround. The provenance is recorded in the file headers of both the tests and their subjects, and in the cycle log — so the assertions are strong, but they are not the generator's own output, and a re-run of `zfa tdd gen` would not reproduce them.
Sources: [u2_test.dart](test/tdd/001-intents-port/u2_test.dart#L8-L13), [u4_test.dart](test/tdd/001-intents-port/u4_test.dart#L8-L14), [cycle-log.md](specs/001-intents-port/tdd/cycle-log.md#L52-L56), [26-spec-driven-tdd-specs-tasks-and-the-evidence-chain](26-spec-driven-tdd-specs-tasks-and-the-evidence-chain)

## Working With the Generated Surface

| Task | Do | Do not |
| --- | --- | --- |
| Add a field | edit the `$` declaration, rerun `build_runner`, then update the wire map and both native models | hand-edit `.zorphy.dart` or `.g.dart` |
| "Clear" a field | `patchWithSharedMedia(withContent(null))` or a `SharedMediaPatch` | `copyWith(content: null)` — it keeps the old value |
| Replace a list | pass a new list to `copyWith` (wholesale, never merges) | expect element-wise merging |
| Persist a payload | `toJson` / `fromJson`, tolerate absent-vs-null collapse | rely on JSON to preserve key presence |
| Compare two decoded payloads | element-wise for `attachments`, whole-instance for scalars | assume `==` on populated nested lists |
| Diagnose a bad payload | read the `CheckedFromJsonException` key | catch and ignore it |

Adding a field is the only operation that touches more than one layer, and the ordering constraint is the one the spec pins as FR-001: the enum is append-only, the JSON enum map in `.g.dart` is regenerated, and the wire map plus the Kotlin/Swift models must be updated in the same change or the consistency suite fails. The generated layer absorbs the Dart-side work; it cannot absorb the cross-language work.
Sources: [shared_media.dart](lib/src/domain/entities/shared_media/shared_media.dart#L10-L42), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L59-L72), [25-enforcing-dart-native-consistency-against-silent-drift](25-enforcing-dart-native-consistency-against-silent-drift)

## Where to Go Next

The shapes the generator produces are catalogued field-by-field in [SharedMedia and SharedAttachment Entity Shapes](13-sharedmedia-and-sharedattachment-entity-shapes), and the enum's positional wire semantics in [Attachment Type Declaration Order as Wire Vocabulary](14-attachment-type-declaration-order-as-wire-vocabulary). For the other encoding of the same entities — the nine-key maps and the type-tagged codec — continue to [Channel Names, Nine-Key Wire Maps, and the Type-Tagged Codec](16-channel-names-nine-key-wire-maps-and-the-type-tagged-codec). To understand why codegen is confined to the domain layer, see [Layer Map: Domain, Data, and Platform Responsibilities](12-layer-map-domain-data-and-platform-responsibilities); for the process that produced and pinned this surface, see [Spec-Driven TDD: Specs, Tasks, and the Evidence Chain](26-spec-driven-tdd-specs-tasks-and-the-evidence-chain) and [Mutation Testing and the Zero-Survived Standard](27-mutation-testing-and-the-zero-survived-standard).