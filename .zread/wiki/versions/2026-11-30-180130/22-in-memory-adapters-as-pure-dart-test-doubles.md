The package ships two abstractions and four implementations, and two of those implementations exist for exactly one reason: to let you drive the whole share pipeline from Dart code that has no device, no share sheet, and no platform channel underneath it. `InMemoryShareIntentAdapter` plays the **producer** role the OS plays on a real device — it hands you a boot-time share, pushes live shares, and remembers what you recorded — while `InMemoryShareSenderAdapter` plays the **consumer** role, accepting sends and writing down precisely what it was asked to send. Both live in the `data` layer next to the platform drivers, both are exported from the package barrel, and both are what you get by default when you construct the facade without arguments. This page explains what each double records, which guarantees it upholds, and where its honesty ends — that last part matters, because the sender double can only ever tell you "success".

Sources: [in_memory_share_intent_adapter.dart](lib/src/data/intents/in_memory_share_intent_adapter.dart#L1-L14), [in_memory_share_sender_adapter.dart](lib/src/data/outbound/in_memory_share_sender_adapter.dart#L36-L45), [zuraffa_intents.dart](lib/zuraffa_intents.dart#L25-L35)

## Why a Double Instead of a Mock

There is no mocking library anywhere in this test suite. The doubles are hand-written classes that `implements` the domain port, which means the compiler enforces the same contract the platform drivers satisfy — if a method is added to `ShareIntentPort`, both the native driver and the in-memory double must implement it or the package stops compiling. That single property is what makes the doubles trustworthy: they cannot drift into a shape the real driver does not have.

The following diagram shows where the doubles sit relative to the ports, the platform drivers, and the facade that binds them. Read it top-down: interfaces at the top, implementations in the middle, the app-facing surface at the bottom.

```mermaid
classDiagram
    class ShareIntentPort {
        <<interface>>
        +getInitialSharedMedia() Future~SharedMedia~
        +recordSentMessage(...) Future~void~
        +resetInitialSharedMedia() Future~void~
        +sharedMediaStream Stream~SharedMedia~
    }
    class ShareSenderPort {
        <<interface>>
        +shareText(...) Future~ShareSendResult~
        +shareFiles(...) Future~ShareSendResult~
    }
    class InMemoryShareIntentAdapter {
        -SharedMedia? _initialSharedMedia
        -List~SharedMedia~ _sentMessageRecords
        +storeInitial(media)
        +emit(media)
        +sentMessageRecords List~SharedMedia~
    }
    class InMemoryShareSenderAdapter {
        -List~ShareSendRecord~ _records
        +records List~ShareSendRecord~
    }
    class MethodChannelShareIntentPort
    class SharePlusShareSenderPort
    class ShareIntentService {
        +ShareIntentPort port
        +ShareSenderPort senderPort
    }

    ShareIntentPort <|.. InMemoryShareIntentAdapter
    ShareIntentPort <|.. MethodChannelShareIntentPort
    ShareSenderPort <|.. InMemoryShareSenderAdapter
    ShareSenderPort <|.. SharePlusShareSenderPort
    ShareIntentService --> ShareIntentPort
    ShareIntentService --> ShareSenderPort
```

| Implementation | Layer | What it talks to | When you get it |
| --- | --- | --- | --- |
| `InMemoryShareIntentAdapter` | `data/intents` | nothing — plain Dart collections and a broadcast `StreamController` | `ShareIntentService()` with no arguments |
| `MethodChannelShareIntentPort` | `platform/method_channel` | three Pigeon `BasicMessageChannel`s plus one `EventChannel` | `ShareIntentService.platform()` and the composition root |
| `InMemoryShareSenderAdapter` | `data/outbound` | nothing — one list of records | `ShareIntentService()` with no arguments |
| `SharePlusShareSenderPort` | `platform/share_plus` | `share_plus` (`SharePlus.instance`) | `ShareIntentService.platform()` and the composition root |

Sources: [share_intent_port.dart](lib/src/domain/intents/share_intent_port.dart#L1-L40), [share_sender_port.dart](lib/src/domain/outbound/share_sender_port.dart#L13-L54), [share_intent_service.dart](lib/src/share_intent_service.dart#L48-L60)

## The Inbound Double: Playing the Operating System

`InMemoryShareIntentAdapter` has two faces, and keeping them straight is the whole trick. The **consumer face** is the port itself: `getInitialSharedMedia()`, `recordSentMessage(...)`, `resetInitialSharedMedia()`, and `sharedMediaStream`. The **producer face** is three extra members the port does not declare — `storeInitial(media)` seeds the boot-time share (pass `null` to clear it), `emit(media)` pushes a live share onto the broadcast stream, and `sentMessageRecords` reads back everything recorded through `recordSentMessage`. On a device those three jobs belong to Android's `onNewIntent`, iOS's share extension, and the OS share-suggestion database; in a test they are three method calls.

| Member | Face | Role in a test |
| --- | --- | --- |
| `storeInitial(SharedMedia?)` | producer | pretend the app was cold-started from a share |
| `emit(SharedMedia)` | producer | pretend a share arrived while the app was running |
| `sentMessageRecords` | producer (read-back) | assert the sent-message argument mapping |
| `getInitialSharedMedia()` | port | read the seeded share, repeatably |
| `resetInitialSharedMedia()` | port | clear the seed; idempotent |
| `sharedMediaStream` | port | listen for `emit`ted shares |
| `recordSentMessage(...)` | port | append one record |

Sources: [in_memory_share_intent_adapter.dart](lib/src/data/intents/in_memory_share_intent_adapter.dart#L14-L69)

Two implementation details carry real weight. First, the initial share is stored as a field and returned by an `async` getter, so repeated reads hand back the *identical* instance until a reset clears it — the double reproduces the plugin's read-repeatably-until-reset contract rather than approximating it, and the suite pins that with an `identical(first, second)` assertion. Second, the stream is a `late final` memoized view over a broadcast controller, so `adapter.sharedMediaStream` always returns the same object; that mirrors the platform driver's `_sharedMediaStream ??=` memoization, which is why a test written against the double also documents the driver's contract.

Sources: [in_memory_share_intent_adapter.dart](lib/src/data/intents/in_memory_share_intent_adapter.dart#L15-L44), [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L102-L112), [intents_suite_test.dart](test/intents_suite_test.dart#L264-L284), [intents_suite_test.dart](test/intents_suite_test.dart#L358-L366)

`recordSentMessage` is where the double earns its keep as a **witness**. The port takes four human-named arguments, but the wire carrier is a `SharedMedia` whose fields are named differently; the double performs the same translation the platform driver performs, so the record you read back proves the mapping instead of restating it. A record built from `conversationName: 'Mom'` and `conversationImageFilePath: '/tmp/mom.png'` comes back with `speakableGroupName == 'Mom'` and `imageFilePath == '/tmp/mom.png'`, and omitted optionals come back `null`.

Sources: [in_memory_share_intent_adapter.dart](lib/src/data/intents/in_memory_share_intent_adapter.dart#L46-L61), [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L72-L89), [intents_suite_test.dart](test/intents_suite_test.dart#L298-L337)

## The Outbound Double: A Recording Surface That Always Says Yes

`InMemoryShareSenderAdapter` is smaller and stricter. Every call to `shareText` or `shareFiles` appends exactly one `ShareSendRecord` to a single timeline — text sends and file sends are not separated into two lists — and then resolves `ShareSendResult.success`. There is no channel to fail, so there is no failure to report; the double's own documentation says so and points you elsewhere when you need a failure outcome.

Each record is a snapshot of the arguments *as passed*, which is the property that makes assertions meaningful. `text` is non-null for a text send, `files` is non-empty for a file send, and omitted optionals appear as `null`, empty list, or empty map rather than as some invented default. Crucially, `files` and `mimeHints` are copied through `List.unmodifiable` / `Map.unmodifiable` at record time, so a caller that reuses and clears its list afterwards cannot rewrite history — and `records` itself is an unmodifiable view, so a test cannot accidentally reorder the timeline.

| Field | Type | Text send | File send |
| --- | --- | --- | --- |
| `text` | `String?` | the text | `null` |
| `subject` | `String?` | as passed, else `null` | as passed, else `null` |
| `files` | `List<String>` | empty | the paths, snapshotted |
| `mimeHints` | `Map<String, String>` | empty | per-path hints, snapshotted |
| `anchor` | `Rect?` | as passed, else `null` | as passed, else `null` |

Sources: [in_memory_share_sender_adapter.dart](lib/src/data/outbound/in_memory_share_sender_adapter.dart#L5-L34), [in_memory_share_sender_adapter.dart](lib/src/data/outbound/in_memory_share_sender_adapter.dart#L53-L79), [sender_suite_test.dart](test/sender_suite_test.dart#L157-L187)

The specification states this role directly: the adapter "MUST record every send request — text, subject, files, MIME hints, anchor — one record per call in call order, with omitted optionals recorded as null/empty, so package and app tests assert in pure Dart." That is a **recording** requirement, not a behavioural one, and it is the reason the double can be so thin.

Sources: [spec.md](specs/003-outbound-send-port/spec.md#L229-L233)

## How a Test Actually Drives Them

The canonical shape is short: construct the facade with no arguments, cast the exposed port to the concrete double when you need the producer face, act, then assert. The facade deliberately exposes `port` and `senderPort` as public final fields, so the cast is the intended route rather than a workaround.

```mermaid
sequenceDiagram
    participant T as Test
    participant S as ShareIntentService()
    participant A as InMemoryShareIntentAdapter
    T->>S: construct with no arguments
    S-->>T: port = InMemoryShareIntentAdapter
    T->>A: storeInitial(SharedMedia(content: 'boot'))
    T->>S: getInitialSharedMedia()
    S->>A: getInitialSharedMedia()
    A-->>T: the same instance, every read
    T->>S: resetInitialSharedMedia()
    T->>A: emit(SharedMedia(content: 'live'))
    Note over A: broadcast to current listeners only
    T->>A: sentMessageRecords
    A-->>T: one record per call, in order
```

The suite that ships with the package is the reference implementation of this shape. The inbound groups cover a fresh adapter reporting `null`, a seeded share served repeatably, reset being idempotent, the sent-message field mapping, broadcast delivery to two listeners, stream identity, and the no-replay rule for late subscribers. The facade group then re-runs the lifecycle *through* `ShareIntentService()` to prove the default binding is the double and that delegation is transparent.

Sources: [intents_suite_test.dart](test/intents_suite_test.dart#L257-L296), [intents_suite_test.dart](test/intents_suite_test.dart#L340-L407)

The same double scales up to a full widget test with no extra machinery. The example app accepts an injected `ShareIntentService`, so a test builds one over a fresh `InMemoryShareIntentAdapter`, pumps the app, taps the simulate buttons, and asserts both the rendered text and the recorded arguments — the widget test is described in the example as the executable documentation of the app.

Sources: [example/test/widget_test.dart](example/test/widget_test.dart#L11-L59), [example/lib/main.dart](example/lib/main.dart#L41-L53), [README.md](example/README.md#L41-L43)

## Choosing the Right Double

The in-memory adapters are not the only doubles in the suite, and knowing when *not* to use them is half the skill. Hand-rolled scripted ports sit alongside them for the cases the in-memory adapters deliberately cannot express.

| You need to… | Use | Why |
| --- | --- | --- |
| observe the receive pipeline end to end | `InMemoryShareIntentAdapter` | producer face drives real port calls |
| observe send arguments in pure Dart | `InMemoryShareSenderAdapter` | one record per call, snapshotted |
| make a send resolve `failure` | a hand-rolled scripted `ShareSenderPort` | the in-memory sender always succeeds |
| make a port read throw verbatim | a hand-rolled scripted `ShareIntentPort` | the double has no error channel |
| test the real channel + error envelopes | `MethodChannelShareIntentPort` over a mock messenger | only the driver speaks Pigeon |
| test `share_plus` parameter mapping | `SharePlus.custom` with a scripted `SharePlatform` | the driver's own seam |

Sources: [sender_suite_test.dart](test/sender_suite_test.dart#L20-L59), [intents_suite_test.dart](test/intents_suite_test.dart#L15-L60), [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L24-L31)

Note the asymmetry in the scripted fakes: each one memoizes its stream with `late final` and explains why in a comment — `StreamController.stream` returns a *new* view on every access, so a fake that returns it directly would silently violate the per-port stream-identity contract the real driver upholds. The in-memory adapter gets this right by construction, which is precisely why it is the better default and the scripted fakes are the exception.

Sources: [intents_suite_test.dart](test/intents_suite_test.dart#L19-L25)

## Guarantees, and the Honest Limits

The doubles are pure Dart in the strict sense: the inbound adapter imports only `dart:async` plus the domain entity and port, so nothing in it reaches for a channel, a plugin registry, or a platform constant. The outbound adapter does import `dart:ui` for `Rect`, so sender tests run under the Flutter test binding rather than the bare Dart VM — a small but real distinction when you decide where a new test file belongs.

| Property | Inbound double | Outbound double |
| --- | --- | --- |
| Reaches a platform channel | never | never |
| Deterministic ordering | records in call order | records in call order |
| Read-back is protected | unmodifiable view | unmodifiable view |
| Caller mutation can rewrite history | no (records are new entities) | no (files/hints snapshotted) |
| Can express failure | no | no — always `success` |
| Stream identity guaranteed | yes (`late final`) | not applicable |
| Pre-subscription events replayed | no (broadcast) | not applicable |

Sources: [in_memory_share_intent_adapter.dart](lib/src/data/intents/in_memory_share_intent_adapter.dart#L1-L4), [in_memory_share_sender_adapter.dart](lib/src/data/outbound/in_memory_share_sender_adapter.dart#L1-L3), [intents_suite_test.dart](test/intents_suite_test.dart#L368-L389)

Two habits keep tests built on these doubles clean. Construct a **fresh adapter per test** rather than sharing one, because there is no `reset()` that clears the record list — the initial share has a reset, the recorded history does not. And when you need the producer face, keep the cast local to the test that needs it; production code should only ever see the port, which is exactly how the example app decides it is in demo mode.

Sources: [in_memory_share_intent_adapter.dart](lib/src/data/intents/in_memory_share_intent_adapter.dart#L29-L41), [main.dart](example/lib/main.dart#L88-L96)

## Where to Go Next

The doubles are the test-side twin of the platform drivers, so the natural next reads are the two pages that describe their real-world counterparts and the contract they both satisfy: [ShareSendResult and the Single-Error-Path Contract](20-sharesendresult-and-the-single-error-path-contract) for why the sender double can only ever answer `success`, and [share_plus as a Hidden Implementation Detail](21-share_plus-as-a-hidden-implementation-detail) for the driver it stands in for. To see the doubles wired into an app rather than a test, read [Running the Example App in Platform and In-Memory Modes](7-running-the-example-app-in-platform-and-in-memory-modes). For the rules that decide which port binding wins, continue to [Composition Root and Lazy-Singleton Dependency Injection](11-composition-root-and-lazy-singleton-dependency-injection) and [Two Seams, One Facade: Port/Adapter Architecture Explained](10-two-seams-one-facade-port-adapter-architecture-explained).