Every inbound operation in `zuraffa_intents` terminates in one of exactly four observable outcomes, and none of them is a raw value. The three pigeon `BasicMessageChannel`s behind `getInitialSharedMedia`, `recordSentMessage`, and `resetInitialSharedMedia` never reply with a bare `SharedMedia` or a bare `null`; they reply with a **two-slot envelope** — `{result: …}` or `{error: {code, message, details}}` — and the Dart driver adds a fourth outcome the natives cannot express at all: the **`channel-error`**, synthesized when the reply itself is `null`. This page documents that closed set of outcomes, the asymmetric ways the three native trees construct the envelope, and the exact mapping rules the driver applies. It is the semantic layer that sits directly on top of the channel names and codec described in [Channel Names, Nine-Key Wire Maps, and the Type-Tagged Codec](16-channel-names-nine-key-wire-maps-and-the-type-tagged-codec).

Sources: [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L9-L59), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L24-L31)

## The Closed Set of Four Outcomes

The contract is stated normatively once, in FR-005, and then inherited by reference: FR-006 and FR-007 both end with the clause "error/null replies follow FR-005 semantics." That single sentence is why the three operations share one error-mapping code path instead of three, and it is the reason a mutation that makes `_guard` swallow a wire error is killed by exactly one test rather than three. The four outcomes are not symmetric in origin — three are produced by the wire, one is produced by the driver — and conflating them is the most common source of incorrect error handling in consumer code.

| Outcome | Wire form | Produced by | Surfaced to Dart as |
|---|---|---|---|
| Success with payload | `{'result': <wire map \| entity \| null>}` | native `success(...)` / Swift `result` slot | `SharedMedia` or `null` |
| Success, void | `{'result': null}` | native `wrapped.put("result", null)` | normal completion of `Future<void>` |
| Native failure | `{'error': {'code', 'message', 'details'}}` | native `error(...)` / `FlutterError` | `PlatformException(code, message, details)` verbatim |
| Channel absent | *(no reply — `null`)* | the messenger, not the plugin | `PlatformException(code: 'channel-error')` |

The diagram below is the decision procedure the driver actually executes, in order. The ordering is load-bearing: the `null`-reply check precedes the `error` check, which precedes any inspection of `result`, so a reply that is simultaneously absent and unparseable can only ever be a channel-error.

```mermaid
flowchart TD
    A["await channel.send(message)"] --> B{"reply == null?"}
    B -->|"yes"| C["throw PlatformException<br/>code: 'channel-error'<br/>'Unable to establish connection on channel.'"]
    B -->|"no"| D{"reply['error'] != null?"}
    D -->|"yes"| E["_throwWireError(reply)<br/>PlatformException(code, message, details)"]
    D -->|"no"| F{"operation"}
    F -->|"getInitialSharedMedia"| G{"result == null?"}
    G -->|"yes"| H["return null"]
    G -->|"no"| I{"result is SharedMedia?"}
    I -->|"yes"| J["return result"]
    I -->|"no"| K["decodeSharedMedia(result)"]
    F -->|"recordSentMessage / reset"| L["complete normally<br/>(result slot ignored)"]
```

Sources: [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L35-L59), [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L61-L100)

## How Each Native Tree Builds the Envelope

The envelope is generated code, and the two generators disagree about one thing that matters: **whether the unused slot is present**. The Swift helper `wrapResult` always returns a dictionary containing *both* keys, with the unused one set to `nil` (which the standard codec serializes as `null`). The Java generator instead mutates a single `HashMap` along mutually exclusive branches, so a Java reply carries exactly one of the two keys and the other is simply **absent**. The Dart side is written to be indifferent to this difference — it tests `reply['error'] != null`, never `containsKey('error')` — which is precisely why the same driver can front both generators without a platform branch.

| Property | Swift (iOS / macOS) | Java (Android, Pigeon) |
|---|---|---|
| Envelope constructor | `wrapResult(result, error)` | `Map<String, Object> wrapped = new HashMap<>()` |
| Keys emitted | always `result` **and** `error` | exactly one of `result` / `error` |
| Unused slot | `nil` → serialized `null` | key absent |
| Error source | `AutoreleasingUnsafeMutablePointer<FlutterError?>` | `Result<T>.error(Throwable)` + `catch (Error \| RuntimeException)` |
| Reply call site | `callback(wrapResult(...))` | `reply.reply(wrapped)` |

The Swift helper is a four-line function duplicated verbatim in both Apple trees, and its `errorDict` construction is the only place the three-field error shape is defined on the Apple side: `code` from `error.code`, `message` from `error.message ?? NSNull()`, `details` from `error.details ?? NSNull()`. Because `message` and `details` are coalesced to `NSNull()` rather than omitted, a Swift error reply always presents all three fields to Dart, with `null` for the ones the plugin did not populate.

Sources: [ZuraffaIntentsApi.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsApi.swift#L12-L22), [ZuraffaIntentsApi.swift](macos/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsApi.swift#L5-L15), [Messages.java](android/src/main/java/dev/zuraffa/zuraffa_intents/Messages.java#L310-L339)

## The Result Slot Is Not One Type

The subtlest property of the envelope is that its `result` slot is **polymorphic across platforms**, and the driver's two-step decode is the accommodation. On Android, the pigeon handler puts the generated `Messages.SharedMedia` *object* into the map, so the codec writes it under tag `129` and the Dart `ShareIntentsApiCodec` reconstructs a real `SharedMedia` entity before the driver ever sees it. On iOS and macOS, the handler puts `output?.toDictionary()` — a **plain nine-key map** — into the slot, so the codec passes a `Map` through untouched and the driver must call `decodeSharedMedia` itself. Hence the branch at lines 66–69: `if (result is SharedMedia) return result;` followed by the map decode. Neither branch is defensive; each one is the *only* correct path for one generator.

| Platform | `result` slot content | Codec behaviour | Driver branch taken |
|---|---|---|---|
| Android | `Messages.SharedMedia` | tag `129` → `SharedMedia` | `result is SharedMedia` → returned directly |
| iOS | `[String: Any?]` from `toDictionary()` | plain map, no tag | `decodeSharedMedia(result, …)` |
| macOS | `[String: Any?]` from `toDictionary()` | plain map, no tag | `decodeSharedMedia(result, …)` |

This also explains why `getInitialSharedMedia` cannot be routed through `_guard`: it is the only operation whose `result` slot is semantically meaningful, and the only one that must distinguish "no stored share" (`{'result': null}` → `null`) from "channel missing" (`null` reply → throw). The void operations collapse both non-error cases into normal completion, so they need only the first two checks.

Sources: [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L61-L70), [Messages.java](android/src/main/java/dev/zuraffa/zuraffa_intents/Messages.java#L318-L329), [ZuraffaIntentsApi.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsApi.swift#L90-L95), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L130-L141)

## Channel-Error: The Outcome Only Dart Can Produce

`channel-error` has no native author. It exists because `BasicMessageChannel.send` returns `null` when **no handler is registered for the channel name** on the other side, and the driver refuses to interpret that as "no data." The canonical code and message are frozen in one place — `_channelError()` — and the spec pins the rationale in its edge-case list: a missing channel "becomes `PlatformException(code: 'channel-error')` — never a silent success."

There is a concrete, everyday lifecycle path that produces it, and it is worth internalizing because it looks like a plugin bug and is actually correct behaviour. Android's `onDetachedFromEngine` calls `Messages.ZuraffaIntentsApi.setup(binding.binaryMessenger, null)`, and the generated `setup` responds to a `null` api by calling `channel.setMessageHandler(null)` on all three channels. Any `getInitialSharedMedia` issued after engine detachment therefore receives a `null` reply and surfaces `channel-error` rather than a spurious `null` share. The same outcome arises on any platform when the host app never registered the plugin, or when a test constructs a port with a `binaryMessenger` that has no handler.

```mermaid
sequenceDiagram
    participant App
    participant Port as MethodChannelShareIntentPort
    participant Msg as BinaryMessenger
    participant Plugin as Native plugin

    App->>Port: getInitialSharedMedia()
    Port->>Msg: send(getInitialSharedMedia, null)
    Note over Msg,Plugin: engine detached → setup(messenger, null)<br/>→ setMessageHandler(null)
    Msg-->>Port: null
    Port-->>App: throw PlatformException('channel-error')
```

Sources: [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L47-L50), [ZuraffaIntentsPlugin.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/ZuraffaIntentsPlugin.kt#L42-L48), [Messages.java](android/src/main/java/dev/zuraffa/zuraffa_intents/Messages.java#L336-L338), [spec.md](specs/002-publishable-plugin/spec.md#L163-L167)

## Mapping a Wire Error: `_throwWireError` and the `Never` Device

A wire error is translated field-for-field with no interpretation: `code` is non-null-asserted and cast to `String`, `message` is passed through as `String?`, and `details` is forwarded as raw `Object?` with no type constraint at all. That last point is deliberate and observable in the tests — the acceptance suite sends `details: 42` and asserts the surfaced exception carries the integer `42`, while the platform suite sends `details: 'boom'` and asserts the string. The envelope's `details` slot is genuinely untyped on the wire, and the driver preserves that.

The function's return type is `Never`, and that is not decoration. Without it, the analyzer cannot know that `final result = reply['result']` is unreachable after the error branch, and the subsequent non-null reasoning about `reply` would have to be re-established. `Never` makes the throw a *flow-terminating* event, which is what allows the success path to be written as a straight line.

Two precision points follow from the non-null assertions. A reply of `{'error': {}}` — an error map with no `code` — does not surface as a `PlatformException`; it surfaces as a `TypeError` from the failed cast. Likewise, `_send` casts the entire reply to `Map<Object?, Object?>?`, so a native that replied with a bare entity (no envelope) would fail the cast rather than decode. Both are intentional loudness: the envelope is a structural contract, and structural violations fail at the boundary instead of being papered over.

Sources: [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L52-L59), [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L322-L360), [a1_test.dart](test/tdd/002-publishable-plugin/a1_test.dart#L45-L63)

## Error Code Vocabulary Differs by Platform

Because the envelope's `code` is populated by each generator rather than by a shared constant, the *values* an application may observe are platform-dependent — a fact that matters if consumer code branches on `e.code`. The Apple side uses the literal string `NATIVE_ERR` for both of its failure modes. The Android side derives the code from `exception.getClass().getSimpleName()`, so it is an exception class name, and it attaches a `details` string that concatenates the cause and the full stack trace.

| Platform | Failure | `code` | `message` | `details` |
|---|---|---|---|---|
| iOS | donation failed | `NATIVE_ERR` | `Error: donating insendmessage intent` | `null` |
| iOS | media arg absent | `NATIVE_ERR` | `Error: decoding SharedMedia` | `null` |
| macOS | *(no failure path — donation unimplemented)* | — | — | — |
| Android | any `RuntimeException` / `Error` | simple exception class name | `exception.toString()` | `"Cause: …, Stacktrace: …"` |
| any | channel unregistered | `channel-error` | `Unable to establish connection on channel.` | `null` |

The practical consequence is that `channel-error` is the only code with a stable cross-platform meaning; `NATIVE_ERR` and the Java class names are diagnostic strings, not a contract. Applications that need uniform failure semantics should treat every `PlatformException` from the inbound port as "the platform refused or failed" and branch on `channel-error` alone.

Sources: [ZuraffaIntentsPlugin.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L282-L297), [ZuraffaIntentsPlugin.swift](macos/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L185-L189), [Messages.java](android/src/main/java/dev/zuraffa/zuraffa_intents/Messages.java#L385-L391)

One structural caveat in the iOS donation path deserves explicit mention because it is visible in the code and not in any test. `recordSentMessage` installs the error write inside the `interaction.donate(completion:)` closure, but the pigeon handler builds the envelope immediately after the call returns (`callback(wrapResult(nil, error))` at line 113). The synchronous `else` branch — the absent-media case at lines 294–297 — is therefore the only iOS error that is guaranteed to be present in the envelope; a failure reported from the donation completion writes the pointer after the reply has already been constructed. The macOS implementation is a declared no-op, so it always replies `{result: nil, error: nil}` and the Dart call completes successfully. Neither behaviour is a defect in the Dart layer; both are properties of the ported native code that the envelope faithfully reports.

Sources: [ZuraffaIntentsPlugin.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L261-L298), [ZuraffaIntentsApi.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsApi.swift#L104-L114)

## The Void Path: `_guard`

`recordSentMessage` and `resetInitialSharedMedia` share a single wrapper, `_guard`, which accepts a thunk returning the reply map and applies exactly two checks — null reply, then error — discarding the `result` slot entirely. This is the concrete implementation of "a `{result: null}` reply completes normally": the driver does not require the result to be `null`, it requires only that it not be an error. A native that replied `{result: 'anything'}` to `resetInitialSharedMedia` would still complete normally, and no test asserts otherwise, because the void contract has no payload to validate.

The wrapper also keeps the two operations one line long, which is what makes the FR-005 inheritance structurally visible rather than merely documented: there is one error mapper, one channel-error factory, and one place where a reply is interpreted.

Sources: [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L72-L100), [spec.md](specs/002-publishable-plugin/spec.md#L222-L234)

## What the Envelope Does Not Cover

Two adjacent transports deliberately sit outside this contract, and the boundary is sharp. The **event channel** (`dev.zuraffa.zuraffa_intents/sharedMediaStream`) carries no envelope at all: the natives push `eventSink?.success(media.toMap())`, a bare nine-key map, and the driver maps it straight through `decodeSharedMedia` with no error or channel-error branch — see [Event-Channel Broadcast Guarantees and Stream Identity](19-event-channel-broadcast-guarantees-and-stream-identity). The **outbound send seam** inverts the policy: `share_plus`'s `PlatformException`, including a `channel-error` raised by its own platform channel, is caught and collapsed into `ShareSendResult.failure` so that no exception escapes to the caller — see [ShareSendResult and the Single-Error-Path Contract](20-sharesendresult-and-the-single-error-path-contract). The same `PlatformException` type therefore means "throw" on the inbound seam and "resolve to failure" on the outbound one, which is the single most important asymmetry to carry across from this page.

Sources: [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L102-L112), [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L60-L75)

## The Evidence That Pins These Semantics

The four outcomes are pinned by a behaviour-per-outcome test set, written test-first and re-verified by deliberate mutation. Each row below names the mutant that must die for the corresponding semantic to be considered enforced; the run reports 21/21 killed with zero survivors on the spec-002 surface.

| Behaviour | What it pins | Killing mutant |
|---|---|---|
| U26 / A1 | `{result: wire map}` decodes; `{result: null}` → `null` | null result mapped to `SharedMedia()` instead of `null` |
| U27 / A1 | error fields surface verbatim, `details` untyped | error message replaced with `'swallowed'` |
| U28 | null reply → `channel-error` + canonical message | code `'channel-error'` → `'channel_error'` |
| U29 / U6 | single-element `[SharedMedia]` envelope, argument mapping | `conversationName` mapped to the wrong carrier field |
| U30 / U6 / U7 | `_guard` throws on wire errors and null replies | `_guard` swallows wire errors |
| U31 / U7 | reset sends a `null` payload | reset sends a `'reset'` payload |

The TDD subjects for these behaviours are one-line constructors over `MethodChannelShareIntentPort`, so the tests exercise the real driver against a mocked `BinaryMessenger` rather than a re-implementation of the mapping — which is why a mutant in the driver dies and a mutant in a test double would not.

Sources: [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L279-L551), [u5_test.dart](test/tdd/002-publishable-plugin/u5_test.dart#L25-L82), [u6_test.dart](test/tdd/002-publishable-plugin/u6_test.dart#L25-L75), [u7_test.dart](test/tdd/002-publishable-plugin/u7_test.dart#L26-L57), [mutant-run.md](specs/002-publishable-plugin/tdd/mutant-run.md#L23-L39)

## Where to Go Next

With the reply semantics established, the remaining inbound concerns are independent of it. Read [The Apple Path Decoding Quirk and the kIsWeb Short-Circuit](18-the-apple-path-decoding-quirk-and-the-kisweb-short-circuit) for what happens to attachment paths inside the `result` payload once the envelope has been unwrapped, then [Event-Channel Broadcast Guarantees and Stream Identity](19-event-channel-broadcast-guarantees-and-stream-identity) for the transport that has no envelope. For the send direction, where the same `PlatformException` is deliberately *not* thrown, continue to [ShareSendResult and the Single-Error-Path Contract](20-sharesendresult-and-the-single-error-path-contract). To see how the literals and codec underneath this layer are single-sourced and drift-checked, return to [Channel Names, Nine-Key Wire Maps, and the Type-Tagged Codec](16-channel-names-nine-key-wire-maps-and-the-type-tagged-codec).