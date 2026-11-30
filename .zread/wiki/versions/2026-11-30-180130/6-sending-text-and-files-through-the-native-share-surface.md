The send seam is the **outbound mirror of the receiving seam**: instead of asking the OS what was shared *to* you, you hand the OS a payload and let it present the native share sheet. This page is the complete recipe for that direction — the two facade methods, the four arguments they accept, the exact mapping onto the `share_plus` call, the iPad anchor contract, and the single-error-path outcome that makes the API safe to call without a `try`/`catch` at every site. Everything here rides `ShareSenderPort`, the send-side counterpart of the inbound `ShareIntentPort`, and nothing in this page requires you to add `share_plus` to your own `pubspec.yaml`.

Sources: [share_sender_port.dart](lib/src/domain/outbound/share_sender_port.dart#L13-L28), [share_intent_service.dart](lib/src/share_intent_service.dart#L20-L33)

## The Shape of the Send Seam

The seam is one interface with two methods, exposed on the same `ShareIntentService` facade you already use for receiving — there is deliberately **no second facade class**. The facade holds two ports (`port` for inbound, `senderPort` for outbound) and its send methods are pure delegation: they forward the named arguments verbatim and return whatever the port resolves.

```mermaid
flowchart TD
    A["App: user taps Share"] --> B["service.shareText(...) / shareFiles(...)"]
    B --> C["senderPort (ShareSenderPort)"]
    C --> D{"Which binding?"}
    D -->|"ShareIntentService.platform()"| E["SharePlusShareSenderPort"]
    D -->|"direct construction"| F["InMemoryShareSenderAdapter"]
    D -->|"registerShareIntentDependencies"| G["SharePlusShareSenderPort (lazy singleton)"]
    E --> H["share_plus ShareParams"]
    H --> I["Native share sheet"]
    F --> J["records.add(ShareSendRecord)"]
    I --> K["ShareSendResult.success / failure"]
    J --> K
```

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L34-L60), [share_intent_service.dart](lib/src/share_intent_service.dart#L95-L118)

## Step 1 — Bind the Service

The construction choice is identical to the inbound side, and it is the only decision you make before sending. `.platform()` binds the real `share_plus`-wrapping driver; direct construction binds the pure-Dart recorder; the composition root binds the platform driver as a lazy singleton so repeated `getIt` resolution yields the identical instance.

| Construction | `senderPort` binding | Where the send goes |
| ------------ | -------------------- | ------------------- |
| `ShareIntentService.platform()` | `SharePlusShareSenderPort` | The OS share sheet, via `share_plus` |
| `ShareIntentService()` | `InMemoryShareSenderAdapter` | An in-memory `records` list (tests, previews) |
| `registerShareIntentDependencies(getIt)` | `SharePlusShareSenderPort`, lazy singleton | The OS share sheet; the service is bound to both ports |

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L48-L60), [share_intent_service.dart](lib/src/share_intent_service.dart#L134-L150), [sender_suite_test.dart](test/sender_suite_test.dart#L237-L257)

## Step 2 — Send Text

Text is the smallest end-to-end proof of the seam: a deep link, a barcode payload, a plain string. Only `text` is required; `subject` populates the email subject field where the platform exposes one, and `anchor` is the iPad/macOS presentation rect.

```dart
final intents = ShareIntentService.platform();

final outcome = await intents.shareText(
  text: 'go.zuzu.dev/scan/abc',
  subject: 'Scan result',
  // anchor: senderRect,  // iPad popover / macOS picker only
);

if (outcome == ShareSendResult.success) {
  // The share sheet was presented. What the user did inside it is unknown.
}
```

| Argument | Required | Maps to `ShareParams` field | Notes |
| -------- | -------- | --------------------------- | ----- |
| `text` | yes | `text` | Rejected when empty — lands on the failure result, never a throw |
| `subject` | no | `subject` | `null` when omitted; the call still succeeds |
| `anchor` | no | `sharePositionOrigin` | A global `Rect`; ignored on devices without a popover |

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L91-L101), [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L33-L42), [spec.md](specs/003-outbound-send-port/spec.md#L23-L49)

## Step 3 — Send Files

Files take a list of **device paths**, not bytes — the same paths you would hand any file-sharing API. Each path becomes an `XFile`, and the optional `mimeHints` map pairs a path with the MIME type the share should declare for it.

```dart
await intents.shareFiles(
  files: ['/tmp/qr.png', '/tmp/receipt.pdf'],
  subject: 'Documents',
  mimeHints: {'/tmp/receipt.pdf': 'application/pdf'},
);
```

The hint semantics are worth internalizing precisely, because they are the one place where the package makes a routing decision on your behalf. A path with no entry in `mimeHints` is constructed with `mimeType: null`, which hands the extension lookup back to `share_plus`; a path with an entry gets that string verbatim. The two lists are built in a single collection comprehension, so **file order is preserved and hint pairing is positional by path**, never by index.

| Input | `XFile.mimeType` | Who decides the type |
| ----- | ---------------- | -------------------- |
| Path present in `mimeHints` | The hinted string, verbatim | You |
| Path absent from `mimeHints` | `null` | `share_plus`, from the file extension |
| `mimeHints` omitted entirely | `null` for every file | `share_plus`, per file |

Sources: [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L44-L60), [sender_suite_test.dart](test/sender_suite_test.dart#L281-L319)

## The Anchor Rect, and When to Bother

On iPad the share sheet is a **popover**, and a popover with no anchor renders at the platform default (centered) — functional, but visually detached from the control the user tapped. On macOS the same rect anchors the picker. Everywhere else it is inert. The rule is therefore simple: pass the sending widget's global rect on iPad and macOS, omit it otherwise, and omit it whenever no widget context exists. Both send kinds accept it, and `null` is a first-class value that resolves success.

| Situation | Pass `anchor`? | Result |
| --------- | -------------- | ------ |
| iPad, sharing from a button or card | Yes — that widget's global `Rect` | Popover grows from the control |
| macOS, sharing from a menu or toolbar | Yes | Picker anchors to the control |
| Android, or any non-popover surface | No | Inert either way |
| Background isolate, no widget tree | No | Platform default presentation |

Sources: [share_sender_port.dart](lib/src/domain/outbound/share_sender_port.dart#L30-L41), [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L40-L40), [spec.md](specs/003-outbound-send-port/spec.md#L80-L104)

## Reading the Outcome: One Error Path, Never a Throw

This is the contract that shapes every call site. `shareText` and `shareFiles` return `Future<ShareSendResult>` — an enum of exactly `success` and `failure` — and **no exception escapes the facade**. A failed platform channel, an unsupported platform, and rejected arguments (an empty `text`, an empty `files` list) all collapse into `ShareSendResult.failure`. The driver centralizes that translation in one `try`/`catch` around the underlying share call.

```mermaid
flowchart TD
    A["_present(ShareParams)"] --> B["await _sharePlus.share(params)"]
    B -->|"completes (any reason)"| C["ShareSendResult.success"]
    B -->|"throws"| D["assert: FlutterError.reportError<br/>(debug builds only)"]
    D --> E["ShareSendResult.failure"]
    C --> F["Caller: one path to handle"]
    E --> F
```

The subtle half of the contract is what `success` does **not** mean. The outcome is *"the share surface was presented"*, not a delivery receipt: a user who dismisses the sheet, and a share result the platform reports as unavailable, both resolve `success`, because the surface did appear and the package cannot observe what happened inside it. Any completion of the underlying call is success; only a throw is failure.

| Situation | Underlying behavior | Facade result |
| ------- | ------------------- | ------------- |
| User completes the share | Call completes | `success` |
| User dismisses the sheet | Call completes (`ShareResultStatus.dismissed`) | `success` |
| Platform reports unavailable | Call completes (`ShareResult.unavailable`) | `success` |
| Channel error / plugin exception | Call throws | `failure` |
| Unsupported platform | Call throws | `failure` |
| `shareText(text: '')` | `share_plus` rejects before the platform seam | `failure` |
| `shareFiles(files: [])` | `share_plus` rejects before the platform seam | `failure` |

Sources: [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L62-L80), [share_sender_port.dart](lib/src/domain/outbound/share_sender_port.dart#L3-L11), [sender_suite_test.dart](test/sender_suite_test.dart#L321-L383), [spec.md](specs/003-outbound-send-port/spec.md#L107-L140)

## Testing Sends Without a Device

Direct construction is not a fallback — it is the **test surface**. `InMemoryShareSenderAdapter` implements the same port, resolves `success` for every call, and appends one `ShareSendRecord` per send into a single timeline shared by text and file sends. Each record exposes `text`, `subject`, `files`, `mimeHints`, and `anchor` exactly as passed, with omitted optionals recorded as `null` or empty. Two details make the record trustworthy as a witness: `files` and `mimeHints` are snapshotted through `List.unmodifiable` / `Map.unmodifiable` at record time, so a caller mutating its list afterwards cannot rewrite history; and `records` is exposed as an unmodifiable view, so a test cannot reorder the timeline by accident.

```dart
final adapter = InMemoryShareSenderAdapter();
final service = ShareIntentService(senderPort: adapter);

await service.shareText(text: 'first');
await service.shareFiles(files: ['/tmp/a.png']);
await service.shareText(text: 'third');

expect(adapter.records.map((r) => r.text), ['first', null, 'third']);
expect(adapter.records[1].files, ['/tmp/a.png']);
```

Tests that need a *failure* outcome do not script it on the in-memory adapter — they hand-roll a small fake port that returns a scripted result, keeping the pure-Dart driver honest about its "always presents" role.

Sources: [in_memory_share_sender_adapter.dart](lib/src/data/outbound/in_memory_share_sender_adapter.dart#L11-L34), [in_memory_share_sender_adapter.dart](lib/src/data/outbound/in_memory_share_sender_adapter.dart#L45-L79), [sender_suite_test.dart](test/sender_suite_test.dart#L84-L189), [spec.md](specs/003-outbound-send-port/spec.md#L143-L182)

## Why `share_plus` Is Not Your Dependency

The driver wraps `share_plus` rather than growing a first-party `ACTION_SEND` / `UIActivityViewController` / `NSSharingServicePicker` channel — a plan-phase decision recorded in the spec, with the first-party channel kept as the deferred alternative. The practical consequence for you is a **smaller pubspec**: the send API is reached through the facade, so an app that adopts it can drop its own `share_plus` dependency and still ship text and file sends on all three plugin platforms. The dependency remains declared by this package, and the driver class is exported from the barrel, so the wrapping is an implementation detail of the seam rather than a hidden global.

Sources: [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L8-L31), [pubspec.yaml](pubspec.yaml#L31-L38), [zuraffa_intents.dart](lib/zuraffa_intents.dart#L25-L35), [spec.md](specs/003-outbound-send-port/spec.md#L219-L228)

## Troubleshooting

| Symptom | Likely cause | Check |
| ------- | ------------ | ----- |
| Every send returns `failure` | The bound port is the platform driver but the platform channel is not established | Confirm you used `.platform()` or the composition root, not a bare port |
| `failure` on a non-empty text send | `share_plus` rejected the params before the platform seam (empty string, empty file list) | Log the arguments; the seam is never reached in that case |
| Share sheet appears centered on iPad | No `anchor` was passed | Pass the sending widget's global `Rect` |
| Wrong app receives a file, or type is misread | No `mimeHints` entry for that path, so the extension decided | Add an explicit path → MIME entry |
| Sends succeed but nothing seems shared | Expected — `success` means "surface presented", not delivered | Do not treat `success` as a delivery receipt |
| Test records look mutated after the call | Not possible via the adapter — records snapshot at record time | Read `adapter.records`; the view is unmodifiable |
| No send API at all | The package version predates the outbound port | Check for `ShareSenderPort` in the barrel export |

Sources: [share_plus_share_sender_port.dart](lib/src/platform/share_plus/share_plus_share_sender_port.dart#L62-L80), [in_memory_share_sender_adapter.dart](lib/src/data/outbound/in_memory_share_sender_adapter.dart#L70-L77), [spec.md](specs/003-outbound-send-port/spec.md#L185-L197)

## Next Steps

You now have both directions of the seam: receiving on the inbound side and sending on the outbound side. Continue with [Recording Sent Messages to Drive Share-Menu Suggestions](5-recording-sent-messages-to-drive-share-menu-suggestions) to close the loop between what you send and what the OS suggests, or go deeper with [ShareSendResult and the Single-Error-Path Contract](20-sharesendresult-and-the-single-error-path-contract) and [share_plus as a Hidden Implementation Detail](21-share_plus-as-a-hidden-implementation-detail) for the design rationale. If you are wiring this into a real app, [Running the Example App in Platform and In-Memory Modes](7-running-the-example-app-in-platform-and-in-memory-modes) shows the two bindings side by side, and [Two Seams, One Facade: Port/Adapter Architecture Explained](10-two-seams-one-facade-port-adapter-architecture-explained) explains why there is no second facade class.