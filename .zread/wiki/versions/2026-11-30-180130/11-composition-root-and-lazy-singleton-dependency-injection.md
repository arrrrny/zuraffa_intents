Every port/adapter package eventually faces one unavoidable question: **who decides which adapter the app actually gets?** In `zuraffa_intents` that decision is deliberately confined to a single top-level function, `registerShareIntentDependencies`, backed by `get_it` and backed up by a factory constructor that performs the same binding without any container at all. This page documents that wiring layer in isolation — the three registrations it performs, what "lazy singleton" guarantees and what it does not, how the `BinaryMessenger` seam threads through it, and how the test suite pins each property with `identical()` assertions rather than prose. The port contracts themselves, the adapter internals, and the layer boundaries are covered on their own pages and are referenced here only where the composition root touches them.

## The Wiring Problem, Stated Precisely

The package ships two abstractions and four implementations. `ShareIntentPort` is the inbound seam (boot-time share, live stream, sent-message recording) and `ShareSenderPort` is the outbound seam (present the native share sheet), while `MethodChannelShareIntentPort` and `SharePlusShareSenderPort` are the platform drivers and `InMemoryShareIntentAdapter` / `InMemoryShareSenderAdapter` are the pure-Dart doubles. Nothing in the domain layer names a concrete class — the domain files import only entities and each other — so the concrete choice has to live somewhere outside the domain, and in this package it lives in exactly one place. That place is a **composition root**: a function that receives a container, registers implementations against interfaces, and returns nothing. Because it returns `void`, the root cannot leak a constructed object graph back to the caller; the caller must ask the container for what it needs, which keeps resolution — and therefore construction timing — under the container's control.

The root registers three things and no more: the inbound port, the outbound port, and the facade bound to both. The facade's own factory closure resolves the two ports through the container rather than constructing them inline, which is the mechanism that makes the graph internally consistent — the `ShareIntentService` a caller receives is guaranteed to hold the very same port instances the container hands out for direct resolution. `get_it` is a **direct** dependency of the package (`get_it: ^9.3.0`) rather than a transitive one, precisely because this file imports it; the TDD cycle log records that promotion as a deliberate consequence of adding the composition root under lints 6.

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L121-L150), [share_intent_port.dart](lib/src/domain/intents/share_intent_port.dart#L1-L11), [share_sender_port.dart](lib/src/domain/outbound/share_sender_port.dart#L13-L29), [pubspec.yaml](pubspec.yaml#L31-L38), [cycle-log.md](specs/001-intents-port/tdd/cycle-log.md#L56-L59)

## The Composition Graph

The diagram below shows the whole wiring surface: one container, three registrations, two of which are interfaces with exactly one registered implementation each in the default configuration. Read the solid arrows as "resolves from" and the dotted arrows as "registered as".

```mermaid
graph TD
    App["App entry point<br/>(example/lib/main.dart)"] -->|"registerShareIntentDependencies(getIt)"| GetIt["GetIt container"]
    App -->|"getIt&lt;ShareIntentService&gt;()"| Facade

    GetIt -->|"lazy singleton"| Port["ShareIntentPort<br/>(interface)"]
    GetIt -->|"lazy singleton"| Sender["ShareSenderPort<br/>(interface)"]
    GetIt -->|"lazy singleton<br/>resolves both ports"| Facade["ShareIntentService<br/>(facade)"]

    Port -.->|"registered impl"| MCPort["MethodChannelShareIntentPort"]
    Sender -.->|"registered impl"| SPPort["SharePlusShareSenderPort"]

    Facade -->|"getInitialSharedMedia / reset / recordSentMessage / sharedMediaStream"| Port
    Facade -->|"shareText / shareFiles"| Sender
```

The facade is a **thin delegator**, not a second implementation: every method body is a one-line forward to `port` or `senderPort`, the two fields are `final`, and the stream getter re-exposes the port's stream object itself rather than wrapping it. That thinness is what allows the composition root to swap drivers without any change to call sites, and it is why the identity assertions in the tests are meaningful — if the facade cached or re-derived anything, `identical(service.port, getIt<ShareIntentPort>())` would fail.

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L34-L60), [share_intent_service.dart](lib/src/share_intent_service.dart#L62-L118)

## The Three Registrations

| Registration | Registered type | Implementation bound | Role in the graph | Resolution semantics |
|---|---|---|---|---|
| 1 | `ShareIntentPort` | `MethodChannelShareIntentPort(binaryMessenger: …)` | Inbound seam driver — the real native share pipeline | Lazy singleton; first `getIt<ShareIntentPort>()` builds and caches |
| 2 | `ShareSenderPort` | `SharePlusShareSenderPort()` | Outbound seam driver — the real share sheet | Lazy singleton; first `getIt<ShareSenderPort>()` builds and caches |
| 3 | `ShareIntentService` | `ShareIntentService(port: getIt<ShareIntentPort>(), senderPort: getIt<ShareSenderPort>())` | App-facing facade over both seams | Lazy singleton; first `getIt<ShareIntentService>()` builds and caches, pulling the two cached ports |

Two properties of this table deserve emphasis. First, registration 3 is the only one whose factory has a **dependency**, so it is the only one whose construction can fail for wiring reasons; registrations 1 and 2 are unconditional. Second, the optional `binaryMessenger` parameter is accepted by the root and forwarded *only* to registration 1 — the send driver takes no messenger because it does not ride a pigeon channel at all, it wraps `share_plus`. The asymmetry is structural, not an oversight: the inbound seam is a first-party channel implementation while the outbound seam is a wrapped third-party plugin.

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L134-L150), [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L18-L24), [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L24-L31)

## What "Lazy" Buys, and What It Does Not

**Laziness is a timing guarantee, not a cost optimization.** `registerLazySingleton` stores a factory; nothing is constructed until the first resolution of that type. For this package the practical consequence is that calling the composition root is an *inert* act — no `BasicMessageChannel` is created, no `EventChannel` is created, no `share_plus` instance is touched, because each of those happens inside an instance member rather than in a constructor. The method-channel driver builds its channels per send call inside `_send`, and its broadcast stream is memoized on first getter access with `_sharedMediaStream ??=`. The in-memory adapter follows the same discipline with `late final` for its stream. So a registration performed early in `main()` — before the first frame, before any platform binding is exercised — cannot trigger platform work, and a test can call the root without a device, an emulator, or even an initialized binding for the registration step itself.

What laziness does **not** guarantee is immutability of the graph after the fact. The service factory closes over `getIt` and resolves the ports at the moment the *service* is first constructed; after that point the service holds `final` references and later re-registrations are invisible to it. Likewise `GetIt.reset()` disposes the cached instances, so a subsequent resolution builds a brand-new graph — which is exactly the mechanism the example app and the suites use to switch between platform and in-memory wiring. The mental model to carry is: **lazy means "built on first ask", singleton means "one instance per container generation", and a reset starts a new generation.**

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L138-L149), [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L35-L45), [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L102-L112), [in_memory_share_intent_adapter.dart](lib/src/data/intents/in_memory_share_intent_adapter.dart#L21-L27)

## Resolution Order and Instance Identity

The sequence below is the one the suites actually assert against. Note that the first resolution of the facade transitively resolves both ports, so a caller who only ever asks for `ShareIntentService` still gets the platform drivers — and a caller who asks for a port afterwards receives the cached instance, not a fresh one.

```mermaid
sequenceDiagram
    participant App
    participant GetIt
    participant Port as ShareIntentPort
    participant Sender as ShareSenderPort
    participant Facade as ShareIntentService

    App->>GetIt: registerShareIntentDependencies(getIt)
    Note over GetIt: three factories stored, zero objects constructed
    App->>GetIt: getIt<ShareIntentService>()
    GetIt->>Port: resolve (first ask)
    Port-->>GetIt: MethodChannelShareIntentPort (cached)
    GetIt->>Sender: resolve (first ask)
    Sender-->>GetIt: SharePlusShareSenderPort (cached)
    GetIt->>Facade: ShareIntentService(port: …, senderPort: …)
    Facade-->>App: instance (cached)
    App->>GetIt: getIt<ShareIntentService>() again
    GetIt-->>App: the identical instance
    App->>GetIt: getIt<ShareIntentPort>()
    GetIt-->>App: the identical port the facade holds
```

Identity is the observable contract, and the specs state it in those terms rather than in terms of "singleton" as an implementation detail: FR-009 requires that repeated resolution yields the identical instance, and the spec-002 acceptance scenario phrases the whole wiring story as "each yields the identical lazy-singleton instance and the service's port is the method-channel driver". The tests then use `identical()` and `same()` matchers, which compare references — a value-equality implementation would not satisfy them, and that is intentional, because a re-created port would mean a re-created `EventChannel` subscription and a broken broadcast stream.

Sources: [spec.md](specs/001-intents-port/spec.md#L207-L215), [spec.md](specs/002-publishable-plugin/spec.md#L139-L145), [u9_test.dart](test/tdd/001-intents-port/u9_test.dart#L65-L77)

## Three Ways to Obtain a Service, and When Each Applies

The package intentionally offers more than one construction path, and the choice between them is the single most consequential decision a consumer makes. The table compares them on the axis that matters: which drivers end up bound.

| Path | Inbound driver | Outbound driver | Container needed | Typical context |
|---|---|---|---|---|
| `ShareIntentService.platform()` | `MethodChannelShareIntentPort` | `SharePlusShareSenderPort` | No | App code that wants the real pipeline with no DI setup |
| `registerShareIntentDependencies(getIt)` + `getIt<ShareIntentService>()` | `MethodChannelShareIntentPort` | `SharePlusShareSenderPort` | Yes | Apps already on `get_it`; tests that need reset-and-rebind |
| `ShareIntentService()` (direct) | `InMemoryShareIntentAdapter` | `InMemoryShareSenderAdapter` | No | Pure-Dart tests, previews, the example's demo mode |

The defaults live in the unnamed constructor's initializer list — `port ?? InMemoryShareIntentAdapter()` and `senderPort ?? InMemoryShareSenderAdapter()` — which is why direct construction is the *test/dev default* rather than a degraded mode. `.platform()` is a factory that delegates to that same constructor with both platform drivers supplied, so there is exactly one construction path in the code and two front doors to it. The spec is explicit that this pattern must not fragment: "there is no second facade class", and `.platform()` plus the composition root must bind the platform drivers while direct construction keeps the in-memory defaults.

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L48-L60), [spec.md](specs/003-outbound-send-port/spec.md#L143-L153), [spec.md](specs/003-outbound-send-port/spec.md#L211-L218)

## Scoping the Container in Tests

Because the root mutates a container rather than returning a graph, test isolation reduces to choosing a container generation. Two idioms appear in the suite, and they differ in blast radius. `GetIt.instance..reset()` resets the **global** singleton and is used where the suite is the only consumer of the process-wide container. `GetIt.asNewInstance()` creates a **private** container — the spec-002 A6 subject is literally a one-line function returning a fresh instance — and is used where the test must not disturb global state. Both are torn down with `getIt.reset()` at the end of the test body, which matters because the registrations are process-global for the `GetIt.instance` variant.

| Strategy | Code shape | Isolation | Teardown | Where it appears |
|---|---|---|---|---|
| Global reset | `GetIt.instance..reset()` then register | Process-wide; assumes no parallel container users | `getIt.reset()` (implicit in next test's reset) | `platform_interface_suite_test.dart` U35, `sender_suite_test.dart` S10, `intents_suite_test.dart` U19 |
| Fresh instance | `GetIt.asNewInstance()` then register | Fully private container | explicit `getIt.reset()` | spec-002 A6 subject, spec-002 U9, spec-001 U9 |
| No container | `ShareIntentService()` / `.platform()` | Not applicable | Not applicable | everywhere else |

There is also a documented **pure-Dart edge case**: running the composition root in a test without a platform binding still succeeds and binds the *platform* drivers, so a test that wants in-memory behaviour must either construct the facade directly or register its own port bindings before resolving. The spec records this as the intended contract rather than a gap, and the example app demonstrates the same swap from the UI side by toggling between `ShareIntentService()` and `GetIt.instance<ShareIntentService>()`.

Sources: [a6_subject.dart](lib/tdd/002-publishable-plugin/a6_subject.dart#L1-L13), [a6_test.dart](test/tdd/002-publishable-plugin/a6_test.dart#L13-L33), [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L650-L663), [spec.md](specs/003-outbound-send-port/spec.md#L194-L197), [main.dart](example/lib/main.dart#L179-L188)

## The BinaryMessenger Seam

The root's only parameter is `BinaryMessenger? binaryMessenger`, and it exists so that tests and background isolates can route the pigeon `BasicMessageChannel`s over a custom messenger. Three details are worth internalizing. The parameter is **optional and nullable**, and `null` means "the default messenger" — the driver stores it as a `final` field and passes it to every channel it builds. It is forwarded **only** to the inbound registration, since the outbound driver has no channel to scope. And it does **not** scope the `EventChannel`: the driver's own documentation notes that the broadcast stream always rides the default messenger in this Flutter SDK, so a custom messenger narrows the request/reply channels without narrowing the live stream. Consumers who need a fully custom-messenger setup should therefore treat the parameter as "the API channels", not "all channels".

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L131-L140), [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L19-L45), [README.md](README.md#L82-L88)

## Evidence Chain: Which Test Pins Which Property

The composition root is unusually well covered for its size, because each property is asserted by a distinct, named behavior rather than folded into a general "wiring works" test. This table is the map from property to evidence.

| Property | Behavior | Evidence |
|---|---|---|
| Repeated resolution yields the identical service | spec-002 A6 | `test/tdd/002-publishable-plugin/a6_test.dart` |
| Repeated resolution yields the identical port, and the port is the method-channel driver | spec-002 A6, U35 | `a6_test.dart`, `platform_interface_suite_test.dart` |
| The service's port is the container's port (no duplicate instance) | spec-002 A6, U9 | `a6_test.dart`, `u9_test.dart` |
| The send driver is a lazy singleton and the service holds it | spec-003 S10 | `sender_suite_test.dart` |
| The facade is a thin delegator that re-exposes the port's stream identically | spec-001 U9, U19 | `u9_test.dart`, `intents_suite_test.dart` |
| Direct construction keeps the in-memory defaults | spec-002 U9, A6 | `u9_test.dart`, `a6_test.dart` |
| `.platform()` binds the method-channel driver and accepts a messenger | spec-002 U34, spec-003 S9 | `platform_interface_suite_test.dart`, `sender_suite_test.dart` |

The zero-survived mutation standard applies to this wiring too: the deliberate-mutant matrices recorded for both specs report 0 SURVIVED, which is only achievable because the assertions are reference-identity checks on container output rather than smoke tests that merely call the root.

Sources: [a6_test.dart](test/tdd/002-publishable-plugin/a6_test.dart#L1-L35), [u9_test.dart](test/tdd/002-publishable-plugin/u9_test.dart#L12-L41), [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L633-L664), [sender_suite_test.dart](test/sender_suite_test.dart#L237-L257), [intents_suite_test.dart](test/intents_suite_test.dart#L439-L453), [CHANGELOG.md](CHANGELOG.md#L98-L108)

## Boundaries of This Page

Three things are deliberately *not* documented here because they belong to neighbouring pages. The **shape and semantics of the two ports** — the four inbound operations, the two outbound operations, and the single-error-path send contract — are the subject of [Two Seams, One Facade: Port/Adapter Architecture Explained](10-two-seams-one-facade-port-adapter-architecture-explained). The **internal behaviour of the drivers and doubles** that the root binds, including the in-memory adapters' producer-side API (`storeInitial`, `emit`, `sentMessageRecords`) and the `share_plus` wrapping, are covered by [In-Memory Adapters as Pure-Dart Test Doubles](22-in-memory-adapters-as-pure-dart-test-doubles) and [share_plus as a Hidden Implementation Detail](21-share_plus-as-a-hidden-implementation-detail). The **placement of each file in the domain/data/platform stack** is the subject of [Layer Map: Domain, Data, and Platform Responsibilities](12-layer-map-domain-data-and-platform-responsibilities). The one boundary worth restating in composition terms is that the domain never imports the container: the dependency direction is root → drivers → ports, never ports → root.

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L1-L18), [in_memory_share_intent_adapter.dart](lib/src/data/intents/in_memory_share_intent_adapter.dart#L1-L14)

## Where to Go Next

If you are wiring the package into an app for the first time, the container-free path and the `get_it` path are both walked end to end in [Quick Start: Install, Wire, and Handle Your First Share](2-quick-start-install-wire-and-handle-your-first-share). To see the composition root in action across both wiring modes — platform drivers versus in-memory doubles, switched live from a UI toggle — read [Running the Example App in Platform and In-Memory Modes](7-running-the-example-app-in-platform-and-in-memory-modes). For the conceptual foundation that makes the root's two-interface, one-facade shape feel inevitable rather than arbitrary, continue to [Two Seams, One Facade: Port/Adapter Architecture Explained](10-two-seams-one-facade-port-adapter-architecture-explained), then proceed to [Layer Map: Domain, Data, and Platform Responsibilities](12-layer-map-domain-data-and-platform-responsibilities).