The live-share path in `zuraffa_intents` rests on three promises that are easy to state and surprisingly easy to break: every current listener sees every share, nobody sees a share from before they subscribed, and touching `sharedMediaStream` twice yields the *same* `Stream` object. This page documents where those promises are made, how the native plugins uphold the producer half, and what the identity guarantee implies for the way an app subscribes, cancels, and re-subscribes. It deliberately stops at the wire format (covered in [Channel Names, Nine-Key Wire Maps, and the Type-Tagged Codec](16-channel-names-nine-key-wire-maps-and-the-type-tagged-codec)) and at the Apple path-decoding predicate (covered in [The Apple Path Decoding Quirk and the kIsWeb Short-Circuit](18-the-apple-path-decoding-quirk-and-the-kisweb-short-circuit)).

## The Contract in One Place

The abstract seam states the semantics as documentation on a single getter, and both implementations are built to satisfy it. The wording is normative rather than descriptive: broadcast delivery to every listener subscribed at emit time, no replay of earlier emissions, and it is the contract that makes the port swappable between the platform driver and the pure-Dart double without the app noticing.

| Guarantee | Contract wording | Platform driver realization | In-memory realization |
| --- | --- | --- | --- |
| **Broadcast fan-out** | every listener receives every share emitted after it subscribed | `EventChannel.receiveBroadcastStream()` | `StreamController<SharedMedia>.broadcast()` |
| **No pre-subscription replay** | pre-subscription events are not replayed | broadcast semantics of the same controller | same broadcast controller |
| **Stream identity** | repeated access yields the identical stream instance | `_sharedMediaStream ??=` memoization | `late final` field over `_controller.stream` |

Sources: [share_intent_port.dart](lib/src/domain/intents/share_intent_port.dart#L35-L39), [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L102-L112), [in_memory_share_intent_adapter.dart](lib/src/data/intents/in_memory_share_intent_adapter.dart#L21-L27)

The identity clause is not cosmetic. `StreamController.stream` returns a **fresh view object on every access**, so a naive `get sharedMediaStream => _controller.stream;` would hand out a new object each time and quietly fail the third guarantee — which is exactly why the pure-Dart adapter pins the view in a `late final` field rather than in the getter. The platform driver reaches the same end state through the `??=` assignment, evaluating `EventChannel(...).receiveBroadcastStream().map(...)` exactly once per port instance and returning the memoized result thereafter.

Sources: [in_memory_share_intent_adapter.dart](lib/src/data/intents/in_memory_share_intent_adapter.dart#L24-L27), [intents_suite_test.dart](test/intents_suite_test.dart#L20-L24), [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L102-L107)

## Producer to Consumer: the Delivery Path

Before reading the diagram, note the two structural facts it encodes: the native side keeps a **single** sink slot per engine (fan-out is a Dart-side concern), and the Dart getter layers a decode step on top of the broadcast stream, so decoding happens **per listener**, not once per event.

```mermaid
flowchart LR
    subgraph Native["Native plugin (one instance per engine)"]
        A["Share arrives<br/>onNewIntent / openURLs"] --> B["eventSink?(map)<br/>EventSink.success(media.toMap())"]
        B --> C["single eventSink slot<br/>set in onListen, cleared in onCancel"]
    end
    C --> D["EventChannel<br/>dev.zuraffa.zuraffa_intents/sharedMediaStream"]
    D --> E["receiveBroadcastStream()"]
    E --> F["map(decodeSharedMedia)"]
    F --> G1["Listener 1"]
    F --> G2["Listener 2"]
    F --> G3["Listener N"]
    G1 --> H["ShareIntentService.sharedMediaStream"]
    G2 --> H
    G3 --> H
```

The channel literal is single-sourced in the Dart wire module and duplicated verbatim in Kotlin and both Swift plugins; a drift test asserts all four copies agree, so the name above cannot silently diverge. The native half writes with the platform event API — `eventSink?.success(media.toMap())` on Android, `eventSink?(map)` on iOS and macOS — which is why the Dart side receives a plain map inside a `StandardMethodCodec` success envelope rather than a type-tagged codec value.

Sources: [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L19-L22), [ZuraffaIntentsPlugin.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/ZuraffaIntentsPlugin.kt#L150-L154), [ZuraffaIntentsPlugin.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L208-L216), [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L730-L749)

Because the decode closure sits inside `.map(...)`, it is invoked once per active listener per event. That is behaviourally invisible for pure decoding but worth knowing when a custom `isAppleLikeUriPath` predicate carries side effects or cost: with three subscribers, one native share means three predicate evaluations.

Sources: [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L104-L112), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L100-L107)

## The Single Sink Slot and Lifecycle

Each native plugin implements the stream handler by storing the sink it is handed and nulling it on cancel — three lines of bookkeeping, identical in shape across platforms. The consequence is that **the native side has no notion of "listeners"**: it holds at most one sink, installed when the first Dart subscriber triggers `listen` and torn down when the last one cancels. Everything a broadcast stream implies about multiple consumers is provided by `receiveBroadcastStream()` on the Dart side of the channel.

| Platform | Registration | `onListen` | `onCancel` |
| --- | --- | --- | --- |
| Android | `EventChannel(messenger, kEventsChannel).setStreamHandler(this)` in `onAttachedToEngine` | `eventSink = events` | `eventSink = null` |
| iOS | `FlutterEventChannel(name:, binaryMessenger:).setStreamHandler(instance)` in `register` | `eventSink = events` | `eventSink = nil` |
| macOS | same as iOS, via `registrar.messenger` | `eventSink = events` | `eventSink = nil` |

Sources: [ZuraffaIntentsPlugin.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/ZuraffaIntentsPlugin.kt#L32-L40), [ZuraffaIntentsPlugin.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/ZuraffaIntentsPlugin.kt#L86-L92), [ZuraffaIntentsPlugin.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L25-L50), [ZuraffaIntentsPlugin.swift](macos/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L20-L41)

The iOS and macOS plugins are process-wide singletons (`public static let instance`), and both the pigeon API and the event channel are registered against that one object. That is what makes the sink slot coherent: no matter how many Dart isolates or ports attach, there is exactly one plugin instance and one slot, and the last cancel wins.

Sources: [ZuraffaIntentsPlugin.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L20-L31), [ZuraffaIntentsPlugin.swift](macos/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L18-L26)

## No Buffering: the Cold-Launch Gap

The "no replay" guarantee has a physical counterpart on the native side: when no Dart subscriber is attached, the sink is null and the emit is a **no-op**, not a queued event. The macOS plugin documents this explicitly at its open-URL hook — on a cold launch the URL arrives before the Dart isolate subscribes, so the live event is dropped and `getInitialSharedMedia()` is the mechanism that hands the same payload back once Dart boots. The plugin therefore passes `setInitialData: true` on the cold path so the buffer exists even though the live emit fires into a nil sink; iOS does the same thing from `didFinishLaunchingWithOptions`, `continue userActivity`, and `willConnectTo`.

Sources: [ZuraffaIntentsPlugin.swift](macos/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L70-L83), [ZuraffaIntentsPlugin.swift](macos/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L156-L164), [ZuraffaIntentsPlugin.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L68-L93), [ZuraffaIntentsPlugin.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L161-L182)

Android draws the same line differently: `handleIntent(intent, initial)` stores the payload in `initialMedia` when it came from the launch intent and *always* attempts the live emit, so warm shares reach the stream while the boot share is served only through the initial-media read. The `FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY` guard suppresses replay of a history relaunch entirely.

Sources: [ZuraffaIntentsPlugin.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/ZuraffaIntentsPlugin.kt#L94-L103), [ZuraffaIntentsPlugin.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/ZuraffaIntentsPlugin.kt#L118-L155)

The practical rule for consumers follows directly: subscribe to the stream **and** read the initial share, and expect a possible overlap in the hand-off window rather than an exactly-once union. Deduplication is the app's responsibility, which is the same reasoning behind the explicit anti-duplicate reset in [Receiving the Boot-Time Initial Share, Repeatably Until Reset](3-receiving-the-boot-time-initial-share-repeatably-until-reset).

## Error Surface on the Stream

Unlike the three pigeon request/response channels, the event path has **no error mapping layer**. There is no `onError` translation, no envelope unwrapping, and no `PlatformException` conversion in the stream getter: a decode failure raised inside the `.map` closure propagates to the subscriber's `onError`, and a platform-level channel error arrives as the engine's own error object. Consumers that care must supply an `onError` handler, which the example app does when it binds the service and routes the error into its banner state.

Sources: [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L104-L112), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L78-L98), [main.dart](example/lib/main.dart#L88-L96)

This asymmetry is intentional and is the reason the pigeon semantics live in a separate page: request/response operations need the `{result}`/`{error}`/`channel-error` trichotomy described in [Pigeon Reply Envelopes: Result, Error, and Channel-Error Semantics](17-pigeon-reply-envelopes-result-error-and-channel-error-semantics), whereas the event channel is a one-way firehose whose only failure modes are decode-time and transport-time.

## Identity Scope: Per Port, Through the Facade

Identity is **per port instance**, not global. The memoization field belongs to the driver object, so two `MethodChannelShareIntentPort` instances own two distinct stream objects even though they name the same channel — a distinction the platform suite pins in both directions (identical within a port, non-identical across ports). The in-memory adapter inherits the same scoping from its `late final` field.

Sources: [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L618-L630), [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L102-L107), [in_memory_share_intent_adapter.dart](lib/src/data/intents/in_memory_share_intent_adapter.dart#L24-L27)

The facade does not add a layer of its own: it re-exposes the port's getter directly, so `service.sharedMediaStream` *is* the port's stream object and identity survives the hop. Since the composition root binds the port as a lazy singleton, an app that resolves `ShareIntentService` repeatedly still ends up comparing identical stream objects — identity is preserved end to end, but only because each link in the chain forwards rather than wraps.

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L86-L89), [share_intent_service.dart](lib/src/share_intent_service.dart#L138-L149), [main.dart](example/lib/main.dart#L31-L39)

One caveat on the messenger: the optional `BinaryMessenger` routes the pigeon `BasicMessageChannel`s only. The `EventChannel` always rides the default messenger in this Flutter SDK, so injecting a custom messenger changes where the request/response traffic goes but not where live shares arrive from — a detail that matters when writing tests against background isolates.

Sources: [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L19-L45)

## How Each Guarantee Is Pinned

The behaviour set is covered twice: once against the abstract contract with the in-memory double, and once against the real `EventChannel` driver over a mocked messenger. The second layer is what makes the guarantees about *this plugin* rather than about Dart streams in general.

| Guarantee | Contract-level pin | Platform-driver pin |
| --- | --- | --- |
| Broadcast to every current listener | `U8` (two listeners, one emit, both receive) | `U32` / `A5` (two listeners over the mocked event channel) |
| No pre-subscription replay | `U8` (early emission unseen by a late subscriber) | `A5` (late subscriber sees only the post-subscription share) |
| Stream identity | `U8` + `U15` (`identical` on repeated access) | `U33` / `U8` (identical within a port, distinct across ports) |
| Channel-name parity | — | `U38` (Dart, Kotlin, iOS Swift, macOS Swift) |

Sources: [u8_test.dart](test/tdd/001-intents-port/u8_test.dart#L21-L63), [intents_suite_test.dart](test/intents_suite_test.dart#L341-L389), [a5_test.dart](test/tdd/002-publishable-plugin/a5_test.dart#L13-L72), [u8_test.dart](test/tdd/002-publishable-plugin/u8_test.dart#L13-L67), [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L553-L630)

The platform-level tests mock the channel by answering the `listen` method call with a success envelope and then injecting raw event bytes through `handlePlatformMessage`, which is precisely the shape the natives produce. That is how the suite verifies broadcast fan-out and non-replay without a device, and why the same fixtures also cover the decode step.

Sources: [a5_test.dart](test/tdd/002-publishable-plugin/a5_test.dart#L19-L52), [u8_test.dart](test/tdd/002-publishable-plugin/u8_test.dart#L19-L55)

## Consumer Checklist

The guarantees compose into a small set of rules that hold on every supported platform. Subscribe once and keep the subscription: because the stream is a stable object, holding a single `StreamSubscription` in state and cancelling it in `dispose` is sufficient, and re-binding is only needed when swapping ports (as the example's demo switch does). Never treat the stream as a queue — anything emitted while you were detached is gone, so pair the subscription with an initial-share read at startup. And do not compare streams across port instances: identity is a per-port property, so a freshly constructed `MethodChannelShareIntentPort` in a test is a different stream even against the same channel name.

Sources: [main.dart](example/lib/main.dart#L81-L96), [main.dart](example/lib/main.dart#L163-L171), [main.dart](example/lib/main.dart#L178-L188), [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L618-L630)

## Where to Go Next

The stream's payload semantics are the natural next read: [Consuming Live Shares from the Broadcast Stream](4-consuming-live-shares-from-the-broadcast-stream) covers the app-facing consumption pattern, while [Channel Names, Nine-Key Wire Maps, and the Type-Tagged Codec](16-channel-names-nine-key-wire-maps-and-the-type-tagged-codec) explains why the event arrives as a plain map instead of a tagged envelope. For the predicate that decides whether attachment paths are expanded on this path, continue to [The Apple Path Decoding Quirk and the kIsWeb Short-Circuit](18-the-apple-path-decoding-quirk-and-the-kisweb-short-circuit); for the producer side that installs the sink, see [Android Kotlin Plugin and Dynamic Shortcut Donation](23-android-kotlin-plugin-and-dynamic-shortcut-donation) and [iOS and macOS Swift Plugins, URL Schemes, and Intent Donation](24-ios-and-macos-swift-plugins-url-schemes-and-intent-donation).