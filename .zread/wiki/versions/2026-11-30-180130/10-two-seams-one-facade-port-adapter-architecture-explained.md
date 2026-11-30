`zuraffa_intents` does two opposite jobs — it receives shares that other apps handed to yours, and it sends content out to the OS share surface — yet an application only ever talks to one object. This page explains the structural decision that makes that possible: **two ports** (abstract contracts, one per direction), **four adapters** (two per port: a real platform driver and a pure-Dart double), and **one facade** (`ShareIntentService`) that forwards to whichever adapters were bound at construction. The scope here is the *shape* of the architecture and the reasoning behind it; the wire protocol, the entity model, and the DI container mechanics each have their own page.

## First Principles: What a Seam Actually Is

A **port** in this repository is a plain `abstract class` in `lib/src/domain` whose body contains no channel names, no `MethodChannel`, no `PlatformException` construction, and no third-party plugin import. It states only what the app needs, in the vocabulary of the problem. `ShareIntentPort` declares four members — `getInitialSharedMedia`, `recordSentMessage`, `resetInitialSharedMedia`, and the `sharedMediaStream` getter — and its only import is the entity it traffics in. `ShareSenderPort` declares two — `shareText` and `shareFiles` — plus the `ShareSendResult` enum, and its only import is `dart:ui` for the iPad anchor `Rect`. That import discipline is the architectural guarantee in its most literal form: **the domain layer cannot reach the platform layer because it does not name it**.

Sources: [share_intent_port.dart](lib/src/domain/intents/share_intent_port.dart#L1-L40), [share_sender_port.dart](lib/src/domain/outbound/share_sender_port.dart#L1-L54)

An **adapter** is a concrete `implements` of exactly one port, and it is where every platform-specific fact is allowed to live. The dependency arrow therefore points *inward*: adapters import the domain, the domain imports nothing but itself. This is the classic **Dependency Inversion** arrangement, and the repository's directory layout is a literal rendering of it — `domain/` holds contracts and entities, `data/` holds the pure-Dart doubles, `platform/` holds everything that touches a channel or a foreign plugin, and one file at the root of `src/` holds the facade that is allowed to know about all three.

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L1-L18), [in_memory_share_intent_adapter.dart](lib/src/data/intents/in_memory_share_intent_adapter.dart#L1-L14)

The payoff is **substitutability**: because the app holds a `ShareIntentPort` reference rather than a `MethodChannelShareIntentPort`, the same call site runs against a real device, a mocked messenger, or an in-memory list, with no conditional compilation and no test-only branch in production code. The two seams are the only places where "how shares arrive" and "how shares leave" are decided; everything above them is transport-agnostic.

Sources: [share_intent_port.dart](lib/src/domain/intents/share_intent_port.dart#L3-L11), [share_sender_port.dart](lib/src/domain/outbound/share_sender_port.dart#L13-L28)

## The Two Seams Side by Side

Before reading the class diagram, one prerequisite: in Mermaid `classDiagram` notation, a hollow triangle arrow (`..|>`) means *realizes/implements*, and a plain line with a filled diamond means *composition* — the facade holds the ports for the whole of its lifetime. The diagram below is therefore read as "the facade is composed of two contracts; each contract has two implementations."

```mermaid
classDiagram
    class ShareIntentService {
        +ShareIntentPort port
        +ShareSenderPort senderPort
        +getInitialSharedMedia()
        +recordSentMessage()
        +resetInitialSharedMedia()
        +sharedMediaStream
        +shareText()
        +shareFiles()
    }
    class ShareIntentPort {
        <<abstract>>
        +getInitialSharedMedia() Future~SharedMedia?~
        +recordSentMessage() Future~void~
        +resetInitialSharedMedia() Future~void~
        +sharedMediaStream Stream~SharedMedia~
    }
    class ShareSenderPort {
        <<abstract>>
        +shareText() Future~ShareSendResult~
        +shareFiles() Future~ShareSendResult~
    }
    class MethodChannelShareIntentPort
    class InMemoryShareIntentAdapter
    class SharePlusShareSenderPort
    class InMemoryShareSenderAdapter

    ShareIntentService *-- ShareIntentPort
    ShareIntentService *-- ShareSenderPort
    ShareIntentPort <|.. MethodChannelShareIntentPort
    ShareIntentPort <|.. InMemoryShareIntentAdapter
    ShareSenderPort <|.. SharePlusShareSenderPort
    ShareSenderPort <|.. InMemoryShareSenderAdapter
```

The inbound seam shipped first (spec 001) as a pure-Dart reimplementation of the `zikzak_share_handler` contract; the outbound seam (spec 003) was then added *behind the same architecture* rather than beside it, which is why the package covers both directions with a single construction pattern and no second facade class. The two ports are deliberately not symmetrical in surface area — four members versus two — because the receiving side carries a lifecycle (boot-time read, explicit reset, live stream) that the sending side does not need.

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L34-L60), [share_sender_port.dart](lib/src/domain/outbound/share_sender_port.dart#L17-L28), [spec.md](specs/003-outbound-send-port/spec.md#L9-L13)

| Dimension | Inbound seam | Outbound seam |
| --- | --- | --- |
| Contract | `ShareIntentPort` | `ShareSenderPort` |
| Members | 4 (3 methods + 1 stream getter) | 2 methods |
| Payload type | `SharedMedia?` / `Stream<SharedMedia>` | `ShareSendResult` |
| Platform driver | `MethodChannelShareIntentPort` | `SharePlusShareSenderPort` |
| Pure-Dart double | `InMemoryShareIntentAdapter` | `InMemoryShareSenderAdapter` |
| Extra non-port API on the double | `storeInitial`, `emit`, `sentMessageRecords` | `records` |
| Failure signalling | exceptions propagate verbatim | resolves `ShareSendResult.failure` |
| Spec of record | 001-intents-port | 003-outbound-send-port |

Sources: [share_intent_port.dart](lib/src/domain/intents/share_intent_port.dart#L11-L40), [share_sender_port.dart](lib/src/domain/outbound/share_sender_port.dart#L29-L54), [in_memory_share_intent_adapter.dart](lib/src/data/intents/in_memory_share_intent_adapter.dart#L29-L41), [in_memory_share_sender_adapter.dart](lib/src/data/outbound/in_memory_share_sender_adapter.dart#L50-L51)

## One Facade, Not Two

`ShareIntentService` is intentionally a **thin delegating facade**: two public `final` fields exposing the bound ports, one generative constructor whose defaults are the in-memory adapters, one factory (`.platform()`) that binds the real drivers, and six forwarding members that contain no logic beyond argument pass-through. The stream getter is not even a wrapper — it returns the port's stream instance itself, so `identical(service.sharedMediaStream, port.sharedMediaStream)` holds. The single most useful fact to internalise is the constructor default: `ShareIntentService()` with no arguments is the *test/dev* configuration, and `ShareIntentService.platform()` is the *device* configuration.

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L34-L60), [share_intent_service.dart](lib/src/share_intent_service.dart#L86-L89)

| Facade member | Kind | Delegates to |
| --- | --- | --- |
| `port` / `senderPort` | public final fields | — (the bound adapters) |
| `ShareIntentService({port, senderPort})` | constructor | in-memory adapters by default |
| `ShareIntentService.platform({binaryMessenger})` | factory | method-channel + `share_plus` drivers |
| `getInitialSharedMedia()` | method | `ShareIntentPort` |
| `recordSentMessage(...)` | method | `ShareIntentPort` |
| `resetInitialSharedMedia()` | method | `ShareIntentPort` |
| `sharedMediaStream` | getter | `ShareIntentPort` (same instance) |
| `shareText(...)` / `shareFiles(...)` | methods | `ShareSenderPort` |

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L62-L118)

The "one facade" constraint is a *requirement*, not an accident of taste. Spec 003 states explicitly that `ShareIntentService` MUST expose the send methods and delegate to the send port, "preserving the package's construction pattern … and there is no second facade class." A hypothetical `ShareSenderService` would have forced every call site to hold two objects and would have doubled the composition root; instead the send port is a second field on the same facade, and `registerShareIntentDependencies` binds all three registrations together. The facade's own doc comment names the arrangement: the boot-time initial share, the live stream, and sent-message recording over the registered `ShareIntentPort`, "plus the outbound send seam over the registered `ShareSenderPort`."

Sources: [spec.md](specs/003-outbound-send-port/spec.md#L211-L218), [share_intent_service.dart](lib/src/share_intent_service.dart#L20-L23), [share_intent_service.dart](lib/src/share_intent_service.dart#L121-L150)

## Four Adapters, Two Distinct Roles

The four adapters are not four interchangeable things; they fall into two roles, and the role difference explains why only the `data/` adapters expose methods that are absent from the port. A **platform driver** is the production path: `MethodChannelShareIntentPort` builds one `BasicMessageChannel` per operation over the Pigeon codec and holds the `EventChannel` stream behind a lazy singleton, while `SharePlusShareSenderPort` wraps `share_plus` and translates its throwable pipeline into a result. A **pure-Dart double** is the test/dev path: it implements the same port with in-memory fields and additionally plays the *producer* role the OS plays on a device — seeding the boot share and pushing live events — which is precisely why `storeInitial` and `emit` exist on the adapter but not on the contract.

Sources: [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L18-L59), [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L24-L60), [in_memory_share_intent_adapter.dart](lib/src/data/intents/in_memory_share_intent_adapter.dart#L6-L37)

That asymmetry has one visible consequence worth knowing as a practitioner: the extra producer API is unreachable through the facade's static type, so code that wants to *drive* a share in demo mode must downcast — the example app does exactly this, testing `service.port is InMemoryShareIntentAdapter` to detect demo mode and then casting to call `storeInitial`/`emit`. This is a deliberate trade: the port stays honest (an app that only consumes shares never sees a producer method), and the test-only capability stays confined to the double.

Sources: [main.dart](example/lib/main.dart#L88-L96), [main.dart](example/lib/main.dart#L142-L161)

| Adapter | Layer | Role | Reachable via facade type? |
| --- | --- | --- | --- |
| `MethodChannelShareIntentPort` | `platform/method_channel` | production inbound | methods only |
| `InMemoryShareIntentAdapter` | `data/intents` | inbound double + producer | methods only; producer needs a cast |
| `SharePlusShareSenderPort` | `platform/share_plus` | production outbound | methods only |
| `InMemoryShareSenderAdapter` | `data/outbound` | outbound double + recorder | methods only; `records` needs a cast |

Sources: [zuraffa_intents.dart](lib/zuraffa_intents.dart#L25-L35), [in_memory_share_sender_adapter.dart](lib/src/data/outbound/in_memory_share_sender_adapter.dart#L45-L51)

## One Call, End to End

The sequence diagram below traces both directions through the seam. The prerequisite for reading it: a **sequence diagram** puts time on the vertical axis, so the top-to-bottom order is the actual order of awaits; the `alt` frame is the boot-versus-live fork on the inbound side.

```mermaid
sequenceDiagram
    participant App
    participant Facade as ShareIntentService
    participant Port as ShareIntentPort
    participant Driver as MethodChannelShareIntentPort
    participant Native as Kotlin / Swift plugin

    App->>Facade: getInitialSharedMedia()
    Facade->>Port: getInitialSharedMedia()
    Port->>Driver: (dynamic dispatch)
    Driver->>Native: BasicMessageChannel send
    Native-->>Driver: {result: wire map}
    Driver-->>Facade: SharedMedia?
    Facade-->>App: SharedMedia?

    Note over App,Native: outbound direction, same facade
    App->>Facade: shareText(text: …)
    Facade->>Port: senderPort.shareText(…)
    Port->>Driver: SharePlusShareSenderPort
    Driver->>Native: share_plus → share sheet
    Driver-->>Facade: ShareSendResult
    Facade-->>App: ShareSendResult (never throws)
```

Every hop in that diagram is a one-line forward in the source, which is the property that makes the seam cheap to reason about: the facade's `getInitialSharedMedia` is `port.getInitialSharedMedia()`, and its `shareText` is `senderPort.shareText(text: text, subject: subject, anchor: anchor)`. Nothing is cached, retried, or reshaped at the facade level — semantics live in the adapters, and the facade is a stable app-facing name over a swappable implementation.

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L62-L64), [share_intent_service.dart](lib/src/share_intent_service.dart#L95-L118)

## The Asymmetric Error Contract

The two seams share an architecture but **not** an error contract, and conflating them is the most common source of surprise when moving between the directions. The inbound port is *transparent*: whatever the driver throws — a `PlatformException` decoded from an `{error: {code, message, details}}` reply, or the canonical `channel-error` when the channel could not be established — reaches the caller unwrapped, and the facade is required to surface it "verbatim (never wrapped, swallowed, or converted)." The outbound port is *absorbing*: `SharePlusShareSenderPort` wraps its share call in a bare `catch` and resolves `ShareSendResult.failure`, so a failed channel, an unsupported platform, and rejected arguments all collapse onto one result and no exception escapes.

Sources: [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L47-L59), [spec.md](specs/001-intents-port/spec.md#L207-L215), [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L62-L80)

| Concern | Inbound (`ShareIntentPort`) | Outbound (`ShareSenderPort`) |
| --- | --- | --- |
| Failure signal | thrown `PlatformException` | `ShareSendResult.failure` |
| Facade behaviour on failure | rethrows the identical object | returns the result unchanged |
| Caller's error path | `try`/`catch` per call | one `if (result == failure)` branch |
| Rationale | preserve the plugin's exception semantics | keep a `Future<bool>`-shaped contract alive at the call site |
| Debug aid | none needed (cause is the exception) | assert-wrapped `FlutterError.reportError`, silent in release |

Sources: [share_sender_port.dart](lib/src/domain/outbound/share_sender_port.dart#L3-L11), [spec.md](specs/003-outbound-send-port/spec.md#L107-L123), [tasks.md](specs/003-outbound-send-port/tasks.md#L68-L72)

The rationale is historical and specific: the outbound contract exists so an app can migrate a `try`/`catch`-based data source onto this API without touching every call site, which only works if the port never re-throws. The inbound contract exists to be a faithful reimplementation of a plugin whose callers already catch `PlatformException`. Two seams, two failure philosophies, one facade that refuses to reconcile them — and that refusal is the design.

Sources: [spec.md](specs/003-outbound-send-port/spec.md#L116-L118), [spec.md](specs/001-intents-port/spec.md#L28-L34)

## Nested Seams Inside the Drivers

The architecture is recursive in a small, useful way: each platform driver carries its own injection points so that it too can be exercised without a device. `MethodChannelShareIntentPort` accepts a `BinaryMessenger` (routing every API channel over a custom messenger in tests and background isolates) and an `isAppleLikeUriPath` predicate (overriding the Apple path-decoding decision); `SharePlusShareSenderPort` accepts a `SharePlus` instance, defaulting to `SharePlus.instance`, so a test can pass `SharePlus.custom(scriptedPlatform)` and drive the real driver against a scripted `SharePlatform`.

Sources: [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L19-L28), [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L25-L31)

| Driver | Injection point | What it enables |
| --- | --- | --- |
| `MethodChannelShareIntentPort` | `binaryMessenger` | channel traffic over a test messenger |
| `MethodChannelShareIntentPort` | `isAppleLikeUriPath` | deterministic path decoding on any host |
| `SharePlusShareSenderPort` | `sharePlus` (`SharePlus.custom`) | the real driver against a scripted platform |

Sources: [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L19-L28), [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L25-L31)

The practical consequence is that the seam does not stop at the port boundary: the *driver* is testable in pure Dart too, which is why the send suite can assert parameter mapping, result mapping, and error mapping without a device, and why the platform suite can replay every reply envelope shape through a mocked messenger.

Sources: [sender_suite_test.dart](test/sender_suite_test.dart#L260-L307), [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L10-L18)

## What the Seam Buys, and What It Costs

| Benefit | Mechanism | Evidence |
| --- | --- | --- |
| Transport swap without call-site change | port-typed field on the facade | direct construction vs `.platform()` |
| Pure-Dart testability | in-memory doubles implement the same ports | 17 send behaviors, no platform channel |
| Third-party plugin stays private | `share_plus` imported only under `platform/` | app drops its own dependency |
| One app-facing name for both directions | single facade, two port fields | no second facade class (FR-002) |
| Driver-level testability | nested injection seams | `SharePlus.custom`, `BinaryMessenger` |

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L48-L60), [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L13-L23), [spec.md](specs/003-outbound-send-port/spec.md#L211-L218)

| Cost | Where it shows up | Mitigation |
| --- | --- | --- |
| One-line delegations everywhere | six forwarding members on the facade | accepted: the facade is the stable name |
| Two error contracts to remember | inbound throws, outbound resolves | documented per port; facade does not reconcile |
| Producer API unreachable through the port type | demo mode must downcast | confined to `data/` doubles and the example app |
| Double can drift from the real driver | in-memory vs platform behaviour | conformance suites drive both against the same contract |

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L62-L118), [main.dart](example/lib/main.dart#L88-L96), [in_memory_share_intent_adapter.dart](lib/src/data/intents/in_memory_share_intent_adapter.dart#L29-L41)

## How the Seam Is Pinned

The architecture is not documented only in prose; it is enforced by tests that would fail if the seam were bypassed or a binding were swapped. Hand-rolled scripted ports (no mocking library) exist in both suites precisely to prove that the facade forwards verbatim and that a substituted port's outcome is returned unchanged — the scripted inbound port even memoizes its stream, because the port contract requires a stable per-port instance and "a valid fake must honor it too." Binding assertions pin the two configurations: direct construction yields the in-memory adapters, `.platform()` yields the method-channel and `share_plus` drivers, and the composition root resolves the service with the *same* port instance it registered.

Sources: [intents_suite_test.dart](test/intents_suite_test.dart#L15-L25), [sender_suite_test.dart](test/sender_suite_test.dart#L20-L23), [sender_suite_test.dart](test/sender_suite_test.dart#L237-L257)

| Seam property | Pinning test | What breaks if violated |
| --- | --- | --- |
| Facade delegates all four inbound ops | U17–U19 | a silent behaviour change at the app surface |
| Port errors surface verbatim | U18 (`identical(surfaced, boom)`) | error wrapping sneaks into the facade |
| Stream instance re-exposed identically | U19 | a new stream view per access, losing subscribers |
| Direct construction binds in-memory adapters | S7 | tests would need a device |
| Injected sender result returned unchanged | S8 | the facade starts interpreting results |
| `.platform()` binds both drivers | S9 | wrong driver on device |
| Composition root binds both ports | S10 | DI consumers get a half-wired service |

Sources: [intents_suite_test.dart](test/intents_suite_test.dart#L392-L454), [sender_suite_test.dart](test/sender_suite_test.dart#L191-L258)

## Where to Go Next

The seam is the *what*; the wiring is the *how*. Read [Composition Root and Lazy-Singleton Dependency Injection](11-composition-root-and-lazy-singleton-dependency-injection) for the `registerShareIntentDependencies` mechanics and why repeated resolution yields identical instances, then [Layer Map: Domain, Data, and Platform Responsibilities](12-layer-map-domain-data-and-platform-responsibilities) for the directory-by-directory contract of each layer. For the payload that crosses the inbound seam, see [SharedMedia and SharedAttachment Entity Shapes](13-sharedmedia-and-sharedattachment-entity-shapes); for the outbound contract's single outcome value, see [ShareSendResult and the Single-Error-Path Contract](20-sharesendresult-and-the-single-error-path-contract); and for why a third-party plugin can be an internal detail, see [share_plus as a Hidden Implementation Detail](21-share_plus-as-a-hidden-implementation-detail). To see the doubles in action, [In-Memory Adapters as Pure-Dart Test Doubles](22-in-memory-adapters-as-pure-dart-test-doubles) covers the producer role in depth, and [Running the Example App in Platform and In-Memory Modes](7-running-the-example-app-in-platform-and-in-memory-modes) shows the demo-mode switch that the seam makes possible.