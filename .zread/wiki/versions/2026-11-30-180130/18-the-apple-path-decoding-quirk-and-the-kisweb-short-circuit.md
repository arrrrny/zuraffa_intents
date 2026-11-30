Every attachment that crosses the native boundary arrives as a **string**, and on two of the three supported platforms that string is not a filesystem path — it is a *percent-encoded URI*. The decoder in `share_intents_wire.dart` therefore carries a platform-conditional branch that runs `Uri.decodeFull` on iOS and macOS only, gated by an injectable predicate whose default implementation must evaluate `kIsWeb` **before** it touches `dart:io`. This page dissects that quirk end to end: where the encoding originates in Swift, how the predicate is threaded through three distinct call sites, why the operand order of `!kIsWeb && (Platform.isIOS || Platform.isMacOS)` is load-bearing rather than stylistic, and which edges the predicate deliberately does **not** cover.

## The Wire Shape That Forces the Quirk

The quirk is not a Dart-side invention; it is a faithful compensation for an asymmetry in how the ported native plugins serialize an attachment. The iOS controller copies the shared item into the App Group container and then emits `newFileUrl.absoluteString` — Swift's `URL.absoluteString` renders a percent-encoded URI, so a file named `pic name.jpg` crosses the wire as `file:///var/mobile/pic%20name.jpg`. The macOS controller does the same with `destinationURL.absoluteString` and, in the plugin's URL handler, `url.absoluteString`. Android, by contrast, resolves a real filesystem path through `FileDirectory.getAbsolutePath(applicationContext, uri)` and passes it to `Messages.SharedAttachment.Builder().setPath(path)` untouched — no encoding, no scheme, nothing to undo. One decoder must therefore serve two incompatible path dialects, and the only discriminator available at decode time is the host platform.

```mermaid
flowchart LR
    subgraph Apple["iOS / macOS share extension"]
        A1["loadItem / loadFileRepresentation"] --> A2["copy into App Group container"]
        A2 --> A3["SharedAttachment(path: url.absoluteString)"]
    end
    subgraph Android["Android share intent"]
        B1["FileDirectory.getAbsolutePath(uri)"] --> B2["SharedAttachment.setPath(rawPath)"]
    end
    A3 --> C["BasicMessageChannel / EventChannel"]
    B2 --> C
    C --> D{"isAppleLikeUriPath()"}
    D -- "true" --> E["Uri.decodeFull(path)"]
    D -- "false" --> F["path kept verbatim"]
    E --> G["SharedAttachment.path"]
    F --> G
```

The table below is the complete emission inventory the decoder must reconcile; note that the encoded column is a property of the *native source*, not of the wire format, which is why the Dart side cannot detect the dialect from the payload alone.

| Platform | Native emission site | Encoded on the wire | Dart-side remedy |
| -- | -- | -- | -- |
| iOS | `SharedAttachment(path: newFileUrl.absoluteString)` in `handleImages`/`handleVideos`/`handleFiles`/`handleData` | Yes — `%20` and friends | `Uri.decodeFull` |
| macOS | `SharedAttachment(path: destinationURL.absoluteString)` and `path: url.absoluteString` in the plugin's `file://` branch | Yes | `Uri.decodeFull` |
| Android | `Messages.SharedAttachment.Builder().setPath(path)` fed by `FileDirectory.getAbsolutePath` | No — raw absolute path | None (verbatim) |

Sources: [ShareIntentIosViewController.swift](ios/zuraffa_intents/Sources/zuraffa_intents_models/ShareIntentIosViewController.swift#L214-L217), [ShareIntentMacosViewController.swift](macos/zuraffa_intents/Sources/zuraffa_intents_models/ShareIntentMacosViewController.swift#L126-L131), [ZuraffaIntentsPlugin.swift](macos/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L139-L144), [ZuraffaIntentsPlugin.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/ZuraffaIntentsPlugin.kt#L176-L181)

## The Predicate Gate: One Decision, Three Call Sites

The gate itself is a single top-level function with no state and no dependencies beyond the platform constants: `defaultIsAppleLikeUriPath()` returns `!kIsWeb && (Platform.isIOS || Platform.isMacOS)`. Its injectability is the architectural concession that makes the quirk testable at all — `decodeSharedMedia` accepts a `bool Function()?` and resolves it with a plain null-coalescing `??`, so a test can pin "decode" and "verbatim" behavior on any host without pretending to be an iPhone. The predicate is then invoked **per attachment**, inside the map closure, not once per payload; a predicate with side effects or a non-trivial cost would be evaluated N times for N attachments.

```mermaid
flowchart TD
    S["defaultIsAppleLikeUriPath()"] --> K{"kIsWeb"}
    K -- "true" --> R0["return false<br/>dart:io never evaluated"]
    K -- "false" --> P{"Platform.isIOS<br/>|| Platform.isMacOS"}
    P -- "true" --> R1["return true → decodeFull"]
    P -- "false" --> R2["return false → verbatim"]
```

Injection is not uniformly available, however, and the asymmetry is the single most important operational detail on this page. The codec's own `readValueOfType` hard-wires the default predicate for tag 128, and `getInitialSharedMedia` short-circuits on an already-decoded `SharedMedia` before the injected predicate is ever consulted. The stream path, by contrast, honors injection for every event.

| Call site | Location | Injectable | Behavioral consequence |
| -- | -- | -- | -- |
| Default resolution inside `decodeSharedMedia` | `isAppleLikeUriPath ?? defaultIsAppleLikeUriPath` | Yes (parameter) | Null means "use the platform default" |
| Per-attachment decode in `_decodeAttachment` | `appleLike() ? Uri.decodeFull(path) : path` | Yes (closure) | Evaluated once per attachment |
| Codec tag 128 (`SharedAttachment`) | `readValueOfType` case `kSharedAttachmentTag` | **No** | Always the platform default |
| Codec tags 129/130 (`SharedMedia`) | `readValueOfType` → `decodeSharedMedia(readValue(buffer))` | **No** | Always the platform default |
| `getInitialSharedMedia` | `if (result is SharedMedia) return result;` before decode | Yes, but bypassed for codec-decoded results | Injected predicate silently ignored on tagged replies |
| `sharedMediaStream` | `decodeSharedMedia(event, isAppleLikeUriPath: …)` | Yes | Every broadcast event honors injection |

Sources: [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L41-L46), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L78-L107), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L130-L141), [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L61-L70), [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L104-L112)

## Why `kIsWeb` Must Come First

Dart's `&&` is short-circuiting, which means the expression `!kIsWeb && (Platform.isIOS || Platform.isMacOS)` has a **strict evaluation order** with a safety property attached: when `kIsWeb` is true, the right operand is never evaluated, so the `dart:io` `Platform` getters are never reached. The source plugin this package replaces evaluated the platform check without that leading guard — a latent web crash that the port deliberately does not inherit. The spec states the requirement in exactly those terms, and the doc comment on the predicate repeats it as a design invariant rather than an implementation accident.

Two facts sharpen what this guard does and does not buy. First, `share_intents_wire.dart` imports `dart:io` unconditionally, so the guard is a **runtime ordering guarantee**, not a web-compilability enabler; web compilation is prevented structurally by the package declaring exactly three platforms (android, ios, macos) and by web being explicitly out of product scope. Second, `kIsWeb` is a compile-time constant from `package:flutter/foundation.dart`, so no in-process test can flip it — the ordering is pinned by contract and review, while the *result* of the default predicate is pinned executably against the test host's own copy of the same expression.

| Property | Consequence |
| -- | -- |
| `&&` short-circuits | `Platform` is unreachable when `kIsWeb` is true |
| `dart:io` imported unconditionally | The guard protects evaluation, not compilation |
| No web platform declared | Web builds are excluded before the guard matters |
| `kIsWeb` is a compile-time constant | The operand order itself is not runtime-testable |
| Default predicate mirrored in the test host | Drift in the default expression fails U25/U32 |

Sources: [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L10-L12), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L41-L46), [spec.md](specs/002-publishable-plugin/spec.md#L207-L214), [spec.md](specs/002-publishable-plugin/spec.md#L312-L314), [pubspec.yaml](pubspec.yaml#L18-L29), [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L49-L52)

## What the Predicate Does Not Cover

Three boundaries are worth internalizing before relying on decoded paths. The quirk applies to **attachments only** — `imageFilePath`, the sender-avatar path that rides the same nine-key map, is cast through verbatim and is never `decodeFull`-expanded, so any consumer that treats it as a filesystem path inherits whatever encoding the native side applied. Codec-decoded values bypass injection entirely, as the call-site table above shows: a port constructed with `isAppleLikeUriPath: () => false` still receives decoded paths when the reply arrives type-tagged, because `readValueOfType` resolves the default predicate and `getInitialSharedMedia` returns the resulting entity without re-decoding. Finally, `Uri.decodeFull` is the strict member of the decode family — it rejects malformed percent escapes rather than passing them through — and no test in this repository pins behavior for a path containing a stray `%`; that edge is unpinned rather than specified.

| Edge | Current behavior | Pinned by a test? |
| -- | -- | -- |
| `imageFilePath` on an Apple host | Verbatim, never decoded | No (decode is attachments-only by construction) |
| Injected predicate + type-tagged reply | Injection ignored; default applies | No |
| Malformed percent escape in `path` | `Uri.decodeFull` strictness applies | No |
| Predicate evaluated per attachment | N invocations for N attachments | Implicitly (single-attachment fixtures only) |

Sources: [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L84-L107), [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L66-L69), [u4_subject.dart](lib/tdd/002-publishable-plugin/u4_subject.dart#L8-L22)

## The Evidence Chain

The quirk is one of the most heavily defended behaviors in the spec-002 surface, which is appropriate given the spec calls it the #1 wire-compatibility hazard against the source plugin. The unit pin U4 exercises both predicate outcomes through the injectable seam and asserts the default predicate's shape; the acceptance pin A4 drives the same encoded map through a real `EventChannel` over a mocked messenger; U25 adds the host-relative assertion that the default agrees with `!kIsWeb && (Platform.isIOS || Platform.isMacOS)` on whatever machine runs the suite; and U32 verifies the stream decode under the *default* predicate, branching its expectation on the host. The mutation matrix confirms the pins have teeth: removing the `Uri.decodeFull` quirk and forcing the stream predicate to true are both recorded as KILLED, with byte-identical reverts.

| Pin | Location | What it locks |
| -- | -- | -- |
| U4 | `u4_test.dart` | Both predicate outcomes via injection; default predicate is callable |
| A4 | `a4_test.dart` | Encoded event path decoded end-to-end through the stream |
| U8 | `u8_test.dart` | Stream decode honors the injected predicate |
| U22 | `platform_interface_suite_test.dart` | Codec round-trip path assertion branches on the host |
| U25 | `platform_interface_suite_test.dart` | Default predicate equals the host's own expression |
| U32 | `platform_interface_suite_test.dart` | Live event decoded under the default predicate |
| Mutant U25 | `mutant-run.md` | Quirk removal is KILLED |
| Mutant U32 | `mutant-run.md` | Forced-true stream predicate is KILLED |

Sources: [u4_test.dart](test/tdd/002-publishable-plugin/u4_test.dart#L11-L36), [a4_test.dart](test/tdd/002-publishable-plugin/a4_test.dart#L13-L63), [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L250-L276), [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L600-L609), [mutant-run.md](specs/002-publishable-plugin/tdd/mutant-run.md#L22-L29), [cycle-log.md](specs/002-publishable-plugin/tdd/cycle-log.md#L286-L292), [cycle-log.md](specs/002-publishable-plugin/tdd/cycle-log.md#L604-L612)

## Reading Next

The quirk is one decode-time concern inside a larger inbound contract. For the envelope and channel vocabulary that carries these paths, continue with [Channel Names, Nine-Key Wire Maps, and the Type-Tagged Codec](16-channel-names-nine-key-wire-maps-and-the-type-tagged-codec); for how the pigeon reply shapes reach the same decoder, see [Pigeon Reply Envelopes: Result, Error, and Channel-Error Semantics](17-pigeon-reply-envelopes-result-error-and-channel-error-semantics); for the guarantees that make the per-event decode observable, see [Event-Channel Broadcast Guarantees and Stream Identity](19-event-channel-broadcast-guarantees-and-stream-identity). The cross-language drift that would silently change the encoded dialect is covered by [Enforcing Dart–Native Consistency Against Silent Drift](25-enforcing-dart-native-consistency-against-silent-drift).