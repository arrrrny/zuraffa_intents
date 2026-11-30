The outbound seam of this package has a peculiar property: it ships a complete text-and-file send API while depending on a third-party plugin that the consumer never has to declare, import, or think about. This page examines that arrangement as an architectural decision rather than a convenience — where the `share_plus` dependency physically lives, the single constructor seam that makes it replaceable, the argument and error translations that occur at the boundary, and the precise sense in which "hidden" is true (and the equally precise sense in which it is not). Everything documented here is verifiable by reading one 81-line driver, one barrel file, and one dependency block.

Sources: [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L1-L31), [zuraffa_intents.dart](lib/zuraffa_intents.dart#L1-L12)

## The Decision Recorded Before the Code

The wrap was not an accident of implementation; it is a recorded plan-phase decision with a named alternative. Functional requirement FR-003 states that the platform driver **must** live behind the existing seams and that the chosen mechanism is to *wrap `share_plus` as an internal implementation detail*, explicitly because doing so covers all three plugin platforms at the lowest risk, while a first-party method channel — `ACTION_SEND` on Android, `UIActivityViewController` on iOS, `NSSharingServicePicker` on macOS — is recorded as the deferred alternative. The same requirement adds the testability condition that makes the wrap acceptable at all: the driver must be exercisable without a device through the `SharePlus.custom` / `SharePlatform` seam, and driver failures must resolve to the failure result with no exception escaping the facade.

Sources: [spec.md](specs/003-outbound-send-port/spec.md#L219-L228), [spec.md](specs/003-outbound-send-port/spec.md#L261-L269)

The trade being made is explicit and worth stating in comparative form, because "just wrap the plugin" reads as a shortcut until the alternatives are laid side by side. The wrap buys platform coverage and a battle-tested share surface immediately; it costs a transitive dependency, a foreign parameter vocabulary (`ShareParams`, `XFile`), and a throwable error pipeline that must be translated. The first-party channel would invert every one of those terms — no third-party dependency, native vocabulary, and channel semantics this package already controls on the inbound side — at the cost of implementing and maintaining three platform share surfaces that `share_plus` already implements.

| Dimension | Wrap `share_plus` (chosen) | First-party send channel (deferred) |
| -- | -- | -- |
| Platform coverage | All three plugin platforms, inherited | Three surfaces to write and maintain |
| Consumer dependency | None required; the plugin is transitive | None |
| Parameter vocabulary | Foreign (`ShareParams`, `XFile`) — translated at the driver | Native to this package |
| Error model | Throwable pipeline — must be caught and mapped | Channel errors this package already shapes |
| Testability without a device | `SharePlus.custom` + scripted `SharePlatform` | Would need a scripted channel |
| Revisit condition | Only if `share_plus` cannot carry a requirement | — |

Sources: [spec.md](specs/003-outbound-send-port/spec.md#L219-L228), [spec.md](specs/003-outbound-send-port/spec.md#L266-L269), [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L8-L23)

## Containment: One Import in One File

The containment claim is mechanically checkable: across the entire `lib/` tree, exactly one file imports `package:share_plus/share_plus.dart`, and that file is the platform driver. Nothing in `domain/`, nothing in `data/`, and not even the facade itself names the plugin — the facade imports only the driver's *file*, never the plugin's *package*. This is what allows the dependency to be described as an implementation detail: the plugin appears at exactly one point in the dependency graph, and every other module is written against the port.

```mermaid
flowchart TB
    APP["App code<br/>shareText / shareFiles"] --> FACADE["ShareIntentService<br/>lib/src/share_intent_service.dart"]
    FACADE --> PORT["ShareSenderPort<br/>lib/src/domain/outbound"]
    PORT -.->|on a device| DRIVER["SharePlusShareSenderPort<br/>lib/src/platform/share_plus"]
    PORT -.->|in tests and dev| MEM["InMemoryShareSenderAdapter<br/>lib/src/data/outbound"]
    DRIVER ==> SP["share_plus 13.x<br/>SharePlus.share(ShareParams)"]
    SP ==> OS["Native share surface<br/>ACTION_SEND / UIActivityViewController / NSSharingServicePicker"]
    classDef third fill:#fde8ef,stroke:#b5476b
    class SP third
```

Read the diagram as a dependency-direction statement: arrows point from the app toward the port, and only the outermost node reaches the third-party package. The practical consequence is that a reader who wants to know *what the package does* never has to open the `share_plus` documentation, and a maintainer who wants to swap the plugin has exactly one file to rewrite plus one line in `pubspec.yaml`.

Sources: [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L1-L6), [share_intent_service.dart](lib/src/share_intent_service.dart#L1-L18), [in_memory_share_sender_adapter.dart](lib/src/data/outbound/in_memory_share_sender_adapter.dart#L1-L3)

One nuance keeps this honest: containment is a **convention verified by reading**, not a test-enforced invariant. The repository does contain textual guard tests for native contracts, but none of them asserts "only one file imports `share_plus`"; the guarantee rests on the import list being short enough to audit in a single command. Treat the single-import property as a review check, not as a CI gate.

Sources: [extension_intent_guard_test.dart](test/extension_intent_guard_test.dart#L1-L10), [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L1-L6)

## The Constructor Seam: Two Entry Points, One Field

The driver holds a single `final SharePlus _sharePlus` field, and its generative constructor takes an optional `SharePlus?` that defaults to `SharePlus.instance`. That one optional parameter is the entire testability story: production code constructs the driver with no arguments and gets the real plugin singleton, while a test constructs it with `SharePlus.custom(scriptedPlatform)` and gets the same driver logic over a scripted platform. No mocking library, no conditional compilation, and no second constructor for tests — the seam is a default value.

| Construction | `_sharePlus` bound to | Used by |
| -- | -- | -- |
| `SharePlusShareSenderPort()` | `SharePlus.instance` — the real plugin | `.platform()`, the composition root |
| `SharePlusShareSenderPort(sharePlus: SharePlus.custom(p))` | A scripted `SharePlatform` | The driver tests, S11–S17 |

Sources: [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L24-L31), [share_intent_service.dart](lib/src/share_intent_service.dart#L56-L60), [sender_suite_test.dart](test/sender_suite_test.dart#L261-L266)

The scripted platform itself is a hand-rolled subclass of the public `SharePlatform` seam — it records every `ShareParams` it receives and either resolves a scripted `ShareResult` or throws a scripted error. Because the driver's only interaction with the plugin is `await _sharePlus.share(params)`, this one subclass is sufficient to observe the full argument mapping and to force every branch of the error mapping, which is why the wrap can be described as testable without a device rather than merely untested off-device.

Sources: [sender_suite_test.dart](test/sender_suite_test.dart#L61-L82), [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L62-L64)

## Argument Translation: Port Vocabulary to ShareParams

Both port methods are thin translators that end in the same private `_present` call, and the translation table is small enough to hold in memory. Text sends map one-to-one: `text` → `ShareParams.text`, `subject` → `ShareParams.subject`, and the iPad anchor `Rect` → `ShareParams.sharePositionOrigin`. File sends add one transformation — the `List<String>` of paths becomes a `List<XFile>` built in a single collection comprehension, with `mimeType: mimeHints?[path]` pairing hints to paths **positionally by path**, never by index.

| Port argument | `ShareParams` field | Note |
| -- | -- | -- |
| `text` (required) | `text` | Verbatim |
| `subject` (optional) | `subject` | `null` passes through as `null` |
| `anchor: Rect?` | `sharePositionOrigin` | The iPad popover / macOS picker anchor |
| `files: List<String>` | `files: List<XFile>` | One `XFile` per path, order preserved |
| `mimeHints[path]` | `XFile.mimeType` | `null` when the path has no hint |

Sources: [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L33-L60), [share_sender_port.dart](lib/src/domain/outbound/share_sender_port.dart#L29-L53)

The `null`-mimeType case deserves emphasis because it is the one place where the driver deliberately *declines* to make a decision. A path with no entry in `mimeHints` is constructed with `mimeType: null`, which hands extension-based inference back to `share_plus` rather than forcing a value; a path with an entry gets that string verbatim. The behaviour is pinned by a dedicated test asserting that a hintless file send produces `mimeType == null` — in other words, the driver's contract is "do not invent a MIME type", and the plugin's own lookup remains the fallback.

Sources: [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L51-L59), [sender_suite_test.dart](test/sender_suite_test.dart#L309-L319)

## Error Translation: A Throwable Pipeline Behind One Result

`share_plus` reports failure by throwing; the port reports failure by resolving `ShareSendResult.failure`. The whole of `_present` exists to bridge those two conventions, and its shape is the single most important thing to understand about the wrap: a bare `try` / `catch (error, stackTrace)` around the await, a success return on normal completion, and a failure return after the cause has been reported. Because the `catch` is untyped, a channel error, an unsupported-platform error, and an argument-rejection error all land on the same path — which is precisely the "one error path" the spec requires.

```mermaid
flowchart TD
    A["shareText / shareFiles"] --> B["build ShareParams"]
    B --> C{"await _sharePlus.share(params)"}
    C -->|completes| D["ShareSendResult.success"]
    C -->|throws| E["catch (error, stackTrace)"]
    E --> F{"assert(() { ... return true }())"}
    F -->|debug build| G["FlutterError.reportError<br/>library zuraffa_intents"]
    F -->|release build| H["no-op, cause stays silent"]
    G --> I["ShareSendResult.failure"]
    H --> I
```

Two properties of that flow are easy to misread. First, **any** completion of the underlying call resolves success — including a dismissed sheet and an unavailable share result — because the port's answer is "the surface was presented", not "something was delivered"; the driver never inspects the returned `ShareResult`, and two tests pin dismissed and unavailable results to `success`. Second, argument validation happens *inside* `share_plus` before the platform seam is reached, so an empty text or an empty file list throws before any platform call occurs; the driver catches it like any other throwable, and the tests assert both the `failure` outcome and that the scripted platform recorded nothing.

Sources: [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L62-L80), [sender_suite_test.dart](test/sender_suite_test.dart#L321-L383), [spec.md](specs/003-outbound-send-port/spec.md#L135-L139)

The swallowed cause is not entirely silent: the `catch` body wraps `FlutterError.reportError` in an `assert`-invoked closure, so debug builds surface the exception with `library: 'zuraffa_intents'` and the context "while presenting the share surface", while release builds keep the silent one-error-path contract. This was a review-round refinement rather than part of the original green phase — the review fix explicitly records the assert-wrapped report as the resolution for "the driver swallows the failure cause", with release behaviour deliberately unchanged.

Sources: [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L66-L78), [tasks.md](specs/003-outbound-send-port/tasks.md#L70-L74)

## What "Hidden" Buys, and What It Does Not Hide

"Internal implementation detail" is a claim about the *consumer's* dependency surface, not about the package's own. The package declares `share_plus: ^13.3.0` in its regular `dependencies` and `share_plus_platform_interface: ^7.2.0` in `dev_dependencies` — the latter exists solely as the test seam. A consumer that adopts the send API therefore gets the plugin transitively, which is exactly what lets the consumer *drop* its own `share_plus` entry; that consumer-side drop is tracked as a cross-repo requirement rather than as work in this repository.

| Aspect | Hidden from the consumer | Visible regardless |
| -- | -- | -- |
| `pubspec.yaml` entry | Yes — not required | Declared by this package |
| Dart import | Yes — the facade is the surface | The driver class is exported from the barrel |
| `ShareParams` / `XFile` vocabulary | Yes — translated at the driver | — |
| Throwable error pipeline | Yes — one result path | — |
| Platform share-sheet implementation | Yes | — |
| Plugin registration in the app build | No | Generated registrants still reference the plugin |
| Version constraints and overrides | No | `^13.3.0` plus the fleet `xml` pin |

Sources: [pubspec.yaml](pubspec.yaml#L31-L48), [zuraffa_intents.dart](lib/zuraffa_intents.dart#L25-L35), [spec.md](specs/003-outbound-send-port/spec.md#L234-L237)

The export is the subtle part, and the source is careful about it: the barrel exports `src/platform/share_plus/share_plus_share_sender_port.dart`, so `SharePlusShareSenderPort` is reachable by name. That is intentional — the wrap is an implementation detail *of the seam*, not a private global, and a consumer who needs to inject a scripted platform (or to assert which driver is bound) can do so without reaching into `src/`. The dependency direction that makes this safe is the ordinary one: root → drivers → ports, never ports → root.

Sources: [zuraffa_intents.dart](lib/zuraffa_intents.dart#L25-L35), [share_intent_service.dart](lib/src/share_intent_service.dart#L12-L18), [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L8-L17)

## Verifying the Wrap Without a Device

The driver's contract is pinned by seven tests that all run on the ordinary `flutter test` matrix, driving the scripted `SharePlatform` through `SharePlus.custom`. The suite is the reason the wrap is defensible: every translation and every error branch is observable in pure Dart, with the only untestable remainder being the plugin's own native behaviour.

| Test | What it pins |
| -- | -- |
| S11 | `shareText` forwards text, subject, and anchor into `ShareParams`; completion → `success` |
| S12 | `shareFiles` forwards paths as `XFile`s with per-path MIME hints, plus subject and anchor |
| S13 | A hintless file send forces `mimeType: null`, leaving inference to `share_plus` |
| S14 | A thrown `PlatformException` resolves `failure`; no exception escapes |
| S15 | Empty file list resolves `failure` and never reaches the platform seam |
| S16 | Dismissed and unavailable results both resolve `success` |
| S17 | Empty text resolves `failure` — the spec's edge case on the same error path |

Sources: [sender_suite_test.dart](test/sender_suite_test.dart#L260-L384), [tasks.md](specs/003-outbound-send-port/tasks.md#L75-L80)

The suite's history is itself evidence of the wrap's honesty. The original argument-error test was found to be dead code — it scripted an `ArgumentError` that could never be reached, because `SharePlus.share` validates params before the `SharePlatform` seam — and was rewritten to exercise the real validation error while asserting the seam was never touched, with S17 added for the empty-text edge case. That correction only matters because the driver's error path is a *single* path: a dead branch in a multi-path design would have been invisible.

Sources: [tasks.md](specs/003-outbound-send-port/tasks.md#L75-L80), [sender_suite_test.dart](test/sender_suite_test.dart#L337-L350), [sender_suite_test.dart](test/sender_suite_test.dart#L370-L383)

## Where to Go Next

The wrap is best understood as one half of a symmetric design: the inbound seam is a first-party channel implementation, the outbound seam is a wrapped third-party plugin, and the facade treats them identically. [Two Seams, One Facade: Port/Adapter Architecture Explained](10-two-seams-one-facade-port-adapter-architecture-explained) develops that symmetry, [Layer Map: Domain, Data, and Platform Responsibilities](12-layer-map-domain-data-and-platform-responsibilities) explains why the driver sits in the outermost layer, and [Composition Root and Lazy-Singleton Dependency Injection](11-composition-root-and-lazy-singleton-dependency-injection) shows how the driver is bound without being constructed. For the outcome semantics that the error mapping feeds, read [ShareSendResult and the Single-Error-Path Contract](20-sharesendresult-and-the-single-error-path-contract); for the pure-Dart counterpart that makes device-free testing possible, read [In-Memory Adapters as Pure-Dart Test Doubles](22-in-memory-adapters-as-pure-dart-test-doubles). If you are adopting the API rather than studying it, [Sending Text and Files Through the Native Share Surface](6-sending-text-and-files-through-the-native-share-surface) is the task-shaped path.