The outbound send seam makes one promise that shapes every call site in a consuming app: a send either **presents the native share surface** or it **fails**, and it never throws. This page dissects that promise — the two-valued `ShareSendResult` outcome, the single error path that collapses channel failures, unsupported platforms, and rejected arguments into one `failure` value, and the reason the outcome is deliberately *not* a delivery receipt.

## The Two-Valued Outcome

`ShareSendResult` is an enum with exactly two members, and the narrowness is the design. There is no third state for "user shared", "user dismissed", or "partially delivered", because none of those facts are observable through the seam in a platform-portable way. The doc comment states the boundary explicitly: the result reports that the share surface **was presented**, not that anything was actually shared — spec 1205 FR-1's "share surface presented", not a delivery receipt.

```dart
enum ShareSendResult { success, failure }
```

The consequence for callers is a binary branch with no ambiguity: `success` means the sheet came up and the call completed; `failure` means it did not. Because the enum is the *only* return type of both send methods, there is no secondary channel (no `throws`, no `Either`, no error object) through which a caller could accidentally observe a different failure shape. Sources: [share_sender_port.dart](lib/src/domain/outbound/share_sender_port.dart#L3-L11)

## The Single-Error-Path Contract

The contract is stated once, in the port's own documentation, and every implementation is bound by it: **implementations resolve `ShareSendResult.failure` instead of throwing**. The enumerated causes are deliberately broad — a failed channel, an unsupported platform, and rejected arguments all land on the one failure result, so callers own a single error path. This is acceptance scenario 4 of the send spec, and the motivation is migration safety: the send API replaces a `try`/`catch` data source whose contract was `Future<bool>`, and if the port re-threw, every call site would need its own guard and that boolean contract could not survive the move unchanged.

The contract is asymmetric in a way that matters. Completion is success, *any* completion: the driver maps a completed share call — the user finishing, or dismissing, the sheet — to `success`. Only an escaping exception becomes `failure`. There is no error taxonomy to switch on, no error code to inspect, and no partial-success state to reconcile.

Sources: [share_sender_port.dart](lib/src/domain/outbound/share_sender_port.dart#L13-L28), [spec.md](specs/003-outbound-send-port/spec.md#L112-L127)

## How the Contract Is Enforced at the Seam

The enforcement point is a single private method on the platform driver, `_present`, through which both `shareText` and `shareFiles` route. The shape is a bare `try`/`catch`: the awaited share call either returns — mapped to `success` — or throws — caught, optionally reported, and mapped to `failure`. Because both public methods funnel through this one chokepoint, the contract cannot be satisfied by one method and violated by the other.

```mermaid
flowchart TD
    A["shareText / shareFiles"] --> B["_present(ShareParams)"]
    B --> C{"await share(params)"}
    C -->|completes| D["ShareSendResult.success"]
    C -->|throws| E["catch (error, stackTrace)"]
    E --> F{"debug build?"}
    F -->|yes| G["FlutterError.reportError<br/>(assert-wrapped)"]
    F -->|no| H["silent"]
    G --> I["ShareSendResult.failure"]
    H --> I
```

The `catch` is intentionally untyped — it catches *everything*, which is precisely what "one error path" requires. A `PlatformException` from a dead channel, an `ArgumentError` from share_plus's own parameter validation, and a platform-support error are indistinguishable at this boundary by design; all three are the same `failure`. In debug builds the swallowed cause is surfaced through an `assert`-wrapped `FlutterError.reportError` so the failure is diagnosable during development; in release builds the assert body is stripped and the one-error-path contract stays silent. Sources: [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L8-L23), [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L62-L80)

## What Lands on Failure vs. Success

The table below is the complete decision surface a caller can encounter. Note that the left column is *cause*, not *category* — the contract deliberately erases the distinction between causes once they reach the caller.

| Trigger at the seam | Outcome | Rationale |
| --- | --- | --- |
| Share call completes normally | `success` | Surface was presented; completion is all the port observes |
| User dismisses the sheet | `success` | Dismissal happens *after* presentation; not observable |
| Platform reports share unavailable | `success` | The surface still presented |
| Channel error / plugin exception | `failure` | The one error path |
| Unsupported platform | `failure` | Same error path |
| Empty text (`shareText(text: '')`) | `failure` | share_plus rejects before the platform seam |
| Empty file list (`shareFiles(files: [])`) | `failure` | Rejected arguments, same error path |

The bottom two rows are the ones that surprise developers most: an *argument* problem is reported identically to an *infrastructure* problem. The spec's edge-case section names the empty-string case explicitly and routes it to "the one error path: a failure result, never a thrown exception." Sources: [spec.md](specs/003-outbound-send-port/spec.md#L185-L197), [spec.md](specs/003-outbound-send-port/spec.md#L219-L228)

## Why Not a Delivery Receipt

The refusal to report delivery is a portability decision, not an omission. What the user does inside the native share surface — which app they pick, whether they send, whether they cancel — is not a fact the caller can rely on across platforms. The port therefore does not pretend to know it. This keeps `ShareSendResult` honest on all three plugin platforms with one semantic, and it is why `ShareResultStatus.dismissed` and `ShareResult.unavailable` from the underlying plugin both collapse to `success`: the surface *was* presented, and the user's subsequent action is a delivery detail the port does not report.

The practical implication for an app is that `failure` means "the share sheet did not come up — surface this to the user or log it", and `success` means "the sheet came up — do not infer that anything was sent." Analytics that need delivery confirmation must be collected inside the target app, not inferred from this result. Sources: [share_sender_port.dart](lib/src/domain/outbound/share_sender_port.dart#L5-L11), [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L17-L23)

## The Contract Under Test

The single-error-path contract is verified by four focused behaviors in the send suite, each of which drives the driver through the scripted `SharePlatform` seam and asserts the *outcome*, never an exception.

| Test | Scripts | Asserts |
| --- | --- | --- |
| S14 | A `PlatformException` from the share seam | Resolves `failure`; no exception escapes |
| S15 | `shareFiles(files: [])` | Resolves `failure`; the platform seam is never reached |
| S16 | Dismissed and unavailable `ShareResult`s | Both resolve `success` — not a delivery receipt |
| S17 | `shareText(text: '')` | Resolves `failure`; the platform seam is never reached |

S15 and S17 are the strongest evidence that the contract is structural rather than incidental: they prove the failure originates in share_plus's *pre-seam* validation, is caught by the same bare `catch`, and produces the same `failure` — while the scripted platform records zero invocations. S16 is the counterweight, proving the contract does not over-report failure when the sheet did appear. Sources: [sender_suite_test.dart](test/sender_suite_test.dart#L321-L383)

## Caller Obligations

Because the seam never throws, the caller's obligation is a single `switch` on the result — no `try`/`catch`, no error-code handling, no `rethrow` guard. The facade adds no translation layer: `ShareIntentService.shareText` and `shareFiles` return the port's future unchanged, so the outcome the driver produces is the outcome the app receives. The one thing a caller must *not* do is treat `success` as confirmation of delivery; the type system cannot prevent that inference, which is why the doc comments on both the enum and the driver repeat the "presented, not delivered" framing at every level of the stack. Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L91-L118)

## Where to Go Next

The outcome type is only half the outbound story. To see how the driver hides the third-party plugin behind the port, continue to [share_plus as a Hidden Implementation Detail](21-share_plus-as-a-hidden-implementation-detail). For the pure-Dart double that always resolves `success` and records requests for assertion, read [In-Memory Adapters as Pure-Dart Test Doubles](22-in-memory-adapters-as-pure-dart-test-doubles). To understand the inbound seam whose error semantics this send side deliberately does *not* mirror, see [Pigeon Reply Envelopes: Result, Error, and Channel-Error Semantics](17-pigeon-reply-envelopes-result-error-and-channel-error-semantics). For the architectural frame that places both seams under one facade, return to [Two Seams, One Facade: Port/Adapter Architecture Explained](10-two-seams-one-facade-port-adapter-architecture-explained).