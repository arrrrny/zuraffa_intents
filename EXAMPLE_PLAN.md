---
schema_version: 1
repo: arrrrny/zuraffa_intents
layout: single-flutter
primary_package: zuraffa_intents@8.0.0-dev.66
generated_from_commit: aacbdc4
existing_example_status: partial
packages:
  - name: zuraffa_intents
    path: .
    kind: flutter
    example_dir: example
    entrypoint: example/lib/main.dart
total_requirements: 12
---

# Example Plan — zuraffa_intents

## 1. Package Mission, Ecosystem Role & Repo Rules

- **Mission**: The inter-app share seam for the Zuraffa ecosystem (replacing `zikzak_share_handler`): receive boot-time initial shares and live share streams, record sent messages for OS share-menu conversation suggestions, and send text/files outbound through the native share surface (`share_plus` encapsulated internally) — all behind typed `Result<T, AppFailure>` ports, Zorphy commands/entities, privacy-safe UI projections, and a deep-link ingress helper.
- **Ecosystem role**: Single federated-free Flutter plugin (Android, iOS, macOS in one package) built on `zuraffa_core` (v8 kernel), `zorphy`, and `zorphy_annotation`. Ships at `8.0.0-dev.66`.
- **Package & barrel inventory**:
  - `zuraffa_intents` (`.`) — **2 public barrels**:
    - `zuraffa_intents.dart`: 95 symbols (57 primary, 38 Zorphy companions across 10 parents).
    - `testing.dart`: 2 primary symbols (`MockIntentsPort`, `ShareFixtures`) + re-exports `MockScenarioPolicy` from `package:zuraffa_core/testing.dart`.
  - Total primary symbols across both barrels: **59**.
  - No CLI executables (`bin/` is empty). Has committed `api.txt` golden (755 lines).
- **Mandatory repo rules** (from `AGENTS.md`, `README.md`, and `~/.agents/AGENTS.md`):
  - Zorphy/zfa CLI generation rule: never hand-write `$Entity`/`$Command` specs or hand-edit `*.zorphy.dart` parts (`share_command.zorphy.dart`, `shared_attachment.zorphy.dart`, `shared_media.zorphy.dart`, `share_ui_projection.zorphy.dart`).
  - `scripts/check_path_deps.py` guard: no `path:` dependency may leak into the root publishable `pubspec.yaml` (`example/pubspec.yaml` uses `path: ../` as the local example consumer).
  - Misfire rule: stop immediately on any failure, file an issue (`arrrrny/zuraffa` for framework misfires, `arrrrny/zuraffa_intents` for repo misfires), apply a minimal documented workaround linking the issue, and continue.
  - Typed `Result<T, AppFailure>` boundaries and cooperative `ZfaContext.cancellation` everywhere.
  - Test concurrency cap: `flutter test --concurrency=2`.
  - Local CI: `./scripts/local_ci.sh`.
  - Spelling rule: GitHub owner is `arrrrny` (exactly four `r`s).

## 2. Current Example Audit & Pub.dev Compliance Gap

The repository already ships a 2-file Flutter example (`example/lib/main.dart` 347 lines + `example/test/widget_test.dart` 94 lines = 441 lines), with valid `publish_to: 'none'` and `path: ../`, **but it covers only 6 / 59 primary symbols (10.2%)**, misses the entire `testing.dart` barrel, omits the outbound send API (`shareText`/`shareFiles`), `IntentsModule`, `IntentsUseCases`, `ShareCommand` sealed union, `ShareDeepLinkIngress`, `ShareUiProjection`, and platform wire/codec constants.

| Check | Current State | Required Target | Gap? |
| ----- | ------------- | --------------- | ---- |
| Example directory location | `example/` exists at repo root (correct for `single-flutter`) | Pub.dev-discoverable `example/` at repo root | No |
| `example/pubspec.yaml` | Present (`publish_to: 'none'`, `path: ../`), **stale `zuraffa_core: ^8.0.0-dev.51`** (vs `8.0.0-dev.66`) | Align `zuraffa_core` constraint with repo version line | Yes |
| `example/README.md` | Present, **outdated**: cites `PlatformException` instead of `AppFailure`/`IntentsFailure` and omits outbound `shareText`/`shareFiles`, `IntentsModule`, `IntentsUseCases`, `ShareUiProjection`, `ShareDeepLinkIngress`, and `testing.dart` | Full feature x surface x assertion table covering both barrels and run commands | Yes |
| Entrypoint (`lib/main.dart`) | `example/lib/main.dart` (347 lines) — exercises inbound receive + `recordSentMessage` + demo switch, but no outbound send panel or projection card | Extend UI or companion verification suite to exercise all 59 primary symbols | Yes |
| Headless verification test (Flutter/plugins) | `example/test/widget_test.dart` (94 lines, covers 6/59 symbols); missing `example/test/example_verification_test.dart` | `example/test/example_verification_test.dart` passing under `flutter test --concurrency=2` | Yes |
| Primary API coverage | 6 / 59 primary symbols covered (6 / 57 in `zuraffa_intents.dart`, 0 / 2 in `testing.dart`) | 100% (59 / 59) across both barrels | Yes |

### Already Covered vs Missing Across Both Barrels

- **Already covered** (6 primary symbols in `zuraffa_intents.dart`): `InMemoryShareIntentAdapter`, `SharedAttachmentType`, `SharedAttachment`, `SharedMedia`, `ShareIntentsApiCodec`, `ShareIntentService`.
- **Missing from `zuraffa_intents.dart`** (51 primary symbols):
  - `application` (15): `ShareCommandOutcome`, `ShareCommandMedia`, `ShareCommandAcknowledged`, `ShareCommandShares`, `ShareCommandGateway`, `ReadInitialShareUseCase`, `ResetInitialShareUseCase`, `WatchSharesUseCase`, `RecordSentMessageUseCase`, `SendTextUseCase`, `SendFilesUseCase`, `IntentsUseCases`, `ShareDeepLinkResolver`, `ShareDeepLinkIngress`, `defaultShareDeepLinkResolver`.
  - `data` (2): `ShareSendRecord`, `InMemoryShareSenderAdapter`.
  - `domain` (15): `ShareCommand`, `ReceiveInitialShareCommand`, `ResetInitialShareCommand`, `WatchSharesCommand`, `RecordSentMessageCommand`, `ShareTextCommand`, `ShareFilesCommand`, `ShareCommandWireCodecs`, `IntentsFailureCodes`, `IntentsFailure`, `IntentsPort`, `ShareIntentPort`, `ShareSendResult`, `ShareSenderPort`, `requireSharePresented`.
  - `module` (1): `IntentsModule`.
  - `platform` (15): `MethodChannelShareIntentPort`, `SharePlusShareSenderPort`, `kSharedMediaStreamChannel`, `kGetInitialSharedMediaChannel`, `kRecordSentMessageChannel`, `kResetInitialSharedMediaChannel`, `kSharedAttachmentTag`, `kSharedMediaTag`, `kSharedMediaLegacyTag`, `defaultIsAppleLikeUriPath`, `sharedAttachmentWireMap`, `sharedMediaWireMap`, `decodeSharedMedia`, `ZuraffaIntentsPlatform`, `MethodChannelZuraffaIntentsPlatform`.
  - `projection` (3): `ShareUiProjection`, `incomingShareUiProjection`, `outgoingShareUiProjection`.
- **Missing from `testing.dart`** (2 primary symbols + 1 re-export): `MockIntentsPort`, `ShareFixtures`, and re-exported `MockScenarioPolicy`.

## 3. Execution & Verification Harness

```bash
# 1. Verify root pubspec has no leaked path: overrides
python3 scripts/check_path_deps.py

# 2. Code generation (only if modifying Zorphy archetypes in lib/)
# dart run build_runner build --delete-conflicting-outputs

# 3. Format, analyze & run example verification tests
cd example
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test --concurrency=2 test/widget_test.dart test/example_verification_test.dart
```

- **Exit-code & output contract**: Prints `[PASS] REQ-XX: <title>` for each requirement, `[WORKAROUND arrrrny/zuraffa_intents#N]` or `[BLOCKED arrrrny/zuraffa_intents#N]` if an issue was filed, and ends with `ALL CHECKS PASSED` (exit 0). Any unexpected assertion failure exits non-zero.
- **Offline determinism strategy**: Use `InMemoryShareIntentAdapter`, `InMemoryShareSenderAdapter`, `MockIntentsPort` (`MockScenarioPolicy`), and `ShareFixtures` for pure-Dart application/domain/module/projection tests; use `TestDefaultBinaryMessengerBinding` mock handlers for `MethodChannelShareIntentPort`, `MethodChannelZuraffaIntentsPlatform`, and `ShareIntentsApiCodec`; inject a fake `SharePlus` or fake `ShareSenderPort` so zero OS share sheets or native plugins are invoked.

## 4. Exhaustive Requirements Matrix

| ID | Package / Barrel | Feature Area | Public Surface | Core Assertions | Status |
| -- | ---------------- | ------------ | -------------- | --------------- | ------ |
| REQ-01 | `zuraffa_intents` / `zuraffa_intents.dart` | Share Entities & Enum | `SharedAttachmentType`, `SharedAttachment`, `SharedMedia` | Wire/JSON round-trip, null-clearing `copyWith`, equality, all enum values | PASS |
| REQ-02 | `zuraffa_intents` / `zuraffa_intents.dart` | `ShareCommand` Union & Codecs | `ShareCommand`, 6 `*Command` subtypes, `ShareCommandWireCodecs` | Exhaustive switch, `intentDigest`, `toWire`/`fromWire`, codec table round-trip | PASS |
| REQ-03 | `zuraffa_intents` / `zuraffa_intents.dart` | Failures, Ports & Send Result | `IntentsFailureCodes`, `IntentsFailure`, `IntentsPort`, `ShareIntentPort`, `ShareSenderPort`, `ShareSendResult`, `requireSharePresented` | Failure code parity, `requireSharePresented` maps `failure` to `Err` | PASS |
| REQ-04 | `zuraffa_intents` / `zuraffa_intents.dart` | In-Memory Adapters & Record | `InMemoryShareIntentAdapter`, `InMemoryShareSenderAdapter`, `ShareSendRecord` | Inbound boot/reset/stream/record + outbound text/files recording | PASS |
| REQ-05 | `zuraffa_intents` / `zuraffa_intents.dart` | `IntentsModule` & `IntentsUseCases` | `IntentsModule`, `IntentsUseCases` | Module `start`/`stop`, constructor-injected port, exposed use cases | PASS |
| REQ-06 | `zuraffa_intents` / `zuraffa_intents.dart` | Use Cases & `ShareCommandGateway` | `ShareCommandOutcome` (+3 subtypes), `ShareCommandGateway`, 6 `*UseCase` classes | Gateway dispatches all 6 commands; use cases honor cancellation | PASS |
| REQ-07 | `zuraffa_intents` / `zuraffa_intents.dart` | Cold-Start Deep-Link Ingress | `ShareDeepLinkResolver`, `ShareDeepLinkIngress`, `defaultShareDeepLinkResolver` | Cold-start URL resolves to navigation call; null/non-URI skips safely | PASS |
| REQ-08 | `zuraffa_intents` / `zuraffa_intents.dart` | Privacy-Safe UI Projections | `ShareUiProjection`, `incomingShareUiProjection`, `outgoingShareUiProjection` | Strips private payload content/paths/ids; wire/JSON round-trip | PASS |
| REQ-09 | `zuraffa_intents` / `zuraffa_intents.dart` | Wire Constants, Codec & Quirk | 4 `k*Channel`, 3 `k*Tag`, `ShareIntentsApiCodec`, `defaultIsAppleLikeUriPath`, `sharedAttachmentWireMap`, `sharedMediaWireMap`, `decodeSharedMedia` | Tags 128/129/130 round-trip, plain-map decode, Apple URI decode quirk | PASS |
| REQ-10 | `zuraffa_intents` / `zuraffa_intents.dart` | Platform Drivers & Service | `MethodChannelShareIntentPort`, `SharePlusShareSenderPort`, `ZuraffaIntentsPlatform`, `MethodChannelZuraffaIntentsPlatform`, `ShareIntentService` | Fake messenger round-trip, unsupported platform failure, service wiring | PASS |
| REQ-11 | `zuraffa_intents` / `testing.dart` | Testing Barrel & Scenarios | `MockIntentsPort`, `ShareFixtures`, `MockScenarioPolicy` | Deterministic fixtures; all 5 scenario policies (`happyPath`..`cancelled`) | PASS |
| REQ-12 | `zuraffa_intents` / `example/` | Example Audit Fixes & Widget Flow | `example/pubspec.yaml`, `example/lib/main.dart`, `example/README.md`, `example/test/widget_test.dart` | Aligned `zuraffa_core`, updated README, `check_path_deps.py` + tests pass | PASS |

### REQ-01: Core Share Entities & `SharedAttachmentType` Zorphy Archetypes

- **Package & Barrel(s)**: `zuraffa_intents` — `package:zuraffa_intents/zuraffa_intents.dart`
- **Target Example File(s)**: `example/test/example_verification_test.dart`
- **Public Surface Covered**: `SharedAttachmentType`, `SharedAttachment`, `SharedMedia` (plus generated Zorphy companions)
- **Scenario to Implement**: Construct `SharedMedia` with all 9 fields populated and with minimal all-null fields, attach every `SharedAttachmentType` (`audio`, `file`, `image`, `video`), round-trip via `toJson()`/`fromJson()` and `toWire()`/`fromWire()`, and exercise `copyWith` clearing nullable fields.
- **Assertions Required**:
  - All 9 fields round-trip losslessly across both JSON and wire codecs.
  - `copyWith` clears nullable fields cleanly (`content`, `subject`, `attachments`).
  - Corrupt wire maps return typed boundary errors instead of throwing.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Check `recipientIdentifiers` containing `null` elements round-trips cleanly.
  - Verify `SharedAttachmentType` declaration-order indices match wire map expectations.

### REQ-02: `ShareCommand` Sealed Union & `ShareCommandWireCodecs`

- **Package & Barrel(s)**: `zuraffa_intents` — `package:zuraffa_intents/zuraffa_intents.dart`
- **Target Example File(s)**: `example/test/example_verification_test.dart`
- **Public Surface Covered**: `ShareCommand`, `ReceiveInitialShareCommand`, `ResetInitialShareCommand`, `WatchSharesCommand`, `RecordSentMessageCommand`, `ShareTextCommand`, `ShareFilesCommand`, `ShareCommandWireCodecs` (plus generated Zorphy companions)
- **Scenario to Implement**: Construct all 6 concrete `ShareCommand` variants, verify exhaustive pattern matching, compute `intentDigest()`, round-trip every command through `toWire()`/`fromWire()` and `ShareCommandWireCodecs.table`, and test corrupt maps.
- **Assertions Required**:
  - All 6 variants decode back to their exact subtype with equality preserved via `ShareCommandWireCodecs.table`.
  - `intentDigest()` is deterministic for equal commands and distinct for differing payloads.
  - Corrupt command maps fail with typed boundary errors.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Check `ShareFilesCommand` with empty `mimeHints` vs populated `mimeHints` round-trip.
  - Check nullable `subject` / `serviceName` / `conversationImageFilePath` clearing via `copyWith`.

### REQ-03: Failure Vocabulary, Port Interfaces & `requireSharePresented`

- **Package & Barrel(s)**: `zuraffa_intents` — `package:zuraffa_intents/zuraffa_intents.dart`
- **Target Example File(s)**: `example/test/example_verification_test.dart`
- **Public Surface Covered**: `IntentsFailureCodes`, `IntentsFailure`, `IntentsPort`, `ShareIntentPort`, `ShareSenderPort`, `ShareSendResult`, `requireSharePresented`
- **Scenario to Implement**: Build every `IntentsFailure` (`channelError`, `malformedPayload`, `unsupportedPlatform`) and assert its `.code` matches `IntentsFailureCodes`; exercise `requireSharePresented` on `Ok(ShareSendResult.success)`, `Ok(ShareSendResult.failure)`, and `Err(AppFailure)`.
- **Assertions Required**:
  - `IntentsFailure` factories emit exact `IntentsFailureCodes` values.
  - `requireSharePresented(Ok(ShareSendResult.failure))` converts to `Err(AppFailure)` while `success` stays `Ok`.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Confirm `IntentsFailure.channelError` preserves custom optional `code` parameter when passed.

### REQ-04: In-Memory Inbound & Outbound Adapters

- **Package & Barrel(s)**: `zuraffa_intents` — `package:zuraffa_intents/zuraffa_intents.dart`
- **Target Example File(s)**: `example/lib/main.dart`, `example/test/example_verification_test.dart`
- **Public Surface Covered**: `InMemoryShareIntentAdapter`, `InMemoryShareSenderAdapter`, `ShareSendRecord`
- **Scenario to Implement**: Exercise `InMemoryShareIntentAdapter` (`storeInitial`, repeatable `getInitialSharedMedia`, `resetInitialSharedMedia`, live `emit` on `sharedMediaStream`, `recordSentMessage` -> `sentMessageRecords`), and exercise `InMemoryShareSenderAdapter` (`shareText` with `subject`+`anchor`, `shareFiles` with `mimeHints`+`anchor`) asserting captured `ShareSendRecord` entries.
- **Assertions Required**:
  - Boot-time share is readable multiple times until `resetInitialSharedMedia`.
  - Live `emit` delivers events in order to stream subscribers.
  - `InMemoryShareSenderAdapter.records` captures exact `text`, `subject`, `files`, `mimeHints`, and `anchor`.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Verify `recordSentMessage` stores all 4 arguments accurately without dropping `serviceName` or `conversationImageFilePath`.

### REQ-05: `IntentsModule` & `IntentsUseCases` Composition

- **Package & Barrel(s)**: `zuraffa_intents` — `package:zuraffa_intents/zuraffa_intents.dart`
- **Target Example File(s)**: `example/test/example_verification_test.dart`
- **Public Surface Covered**: `IntentsModule`, `IntentsUseCases`
- **Scenario to Implement**: Instantiate `IntentsModule(port: MockIntentsPort(...))`, assert `id == IntentsModule.moduleId`, call `start(context)`, access `useCases!`, execute read/reset/watch/record/send operations through `IntentsUseCases`, and call `stop()`.
- **Assertions Required**:
  - `module.isStarted` transitions properly across `start` -> `stop`.
  - `module.useCases` exposes non-null `gateway`, `port`, and all 6 typed use cases.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Check whether `module.useCases` is cleared or safe after `module.stop()`.

### REQ-06: Individual Use Cases & `ShareCommandGateway`

- **Package & Barrel(s)**: `zuraffa_intents` — `package:zuraffa_intents/zuraffa_intents.dart`
- **Target Example File(s)**: `example/test/example_verification_test.dart`
- **Public Surface Covered**: `ShareCommandOutcome`, `ShareCommandMedia`, `ShareCommandAcknowledged`, `ShareCommandShares`, `ShareCommandGateway`, `ReadInitialShareUseCase`, `ResetInitialShareUseCase`, `WatchSharesUseCase`, `RecordSentMessageUseCase`, `SendTextUseCase`, `SendFilesUseCase`
- **Scenario to Implement**: Submit all 6 `ShareCommand` variants through `ShareCommandGateway.submit` and exhaustively match `ShareCommandOutcome` (`ShareCommandMedia`, `ShareCommandAcknowledged`, `ShareCommandShares`); also invoke each of the 6 `*UseCase` classes directly including cancelled `ZfaContext`.
- **Assertions Required**:
  - Every `ShareCommand` returns its matching `ShareCommandOutcome` subtype.
  - Cancelled `ZfaContext` ends unary calls and `WatchSharesUseCase` stream with typed cancellation failure.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Check that `WatchSharesUseCase` closes cleanly when `context.cancellation` fires while idle.

### REQ-07: Cold-Start Deep-Link Ingress

- **Package & Barrel(s)**: `zuraffa_intents` — `package:zuraffa_intents/zuraffa_intents.dart`
- **Target Example File(s)**: `example/test/example_verification_test.dart`
- **Public Surface Covered**: `ShareDeepLinkResolver`, `ShareDeepLinkIngress`, `defaultShareDeepLinkResolver`
- **Scenario to Implement**: Test `defaultShareDeepLinkResolver` with a valid `https://` URI, a non-URI plain string, and null content; wire `ShareDeepLinkIngress` with a `MockIntentsPort` and a fake `ZfaNavigationPort` and run `handleColdStart(context)` for both resolvable and non-resolvable shares.
- **Assertions Required**:
  - Resolvable share triggers the fake `ZfaNavigationPort` with the exact parsed `Uri`.
  - Plain text or empty boot share returns `Ok` without invoking navigation.
  - Custom `ShareDeepLinkResolver` overrides the default behavior.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Verify whether `handleColdStart` handles malformed percent-encoding without throwing `FormatException`.

### REQ-08: Privacy-Safe UI Projections

- **Package & Barrel(s)**: `zuraffa_intents` — `package:zuraffa_intents/zuraffa_intents.dart`
- **Target Example File(s)**: `example/test/example_verification_test.dart`
- **Public Surface Covered**: `ShareUiProjection`, `incomingShareUiProjection`, `outgoingShareUiProjection` (plus generated Zorphy companions)
- **Scenario to Implement**: Build a `SharedMedia` carrying sensitive `content`, `senderIdentifier`, `recipientIdentifiers`, and attachment file paths; project it through both `incomingShareUiProjection` and `outgoingShareUiProjection`; round-trip the projection via `toWire()`/`fromWire()` and `toJson()`/`fromJson()`.
- **Assertions Required**:
  - Projected output retains only `attachmentCount`, `attachmentKinds`, `hasRecipients`, `hasSubject`, `hasText`, and `source` (`incoming` vs `outgoing`).
  - Serialized projection JSON/wire maps contain zero private text, paths, or identifiers.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Verify `attachmentCount == 0` and `attachmentKinds.isEmpty` when `SharedMedia.attachments` is `null`.

### REQ-09: Platform Channels, Wire Constants, Codec & Decode Quirk

- **Package & Barrel(s)**: `zuraffa_intents` — `package:zuraffa_intents/zuraffa_intents.dart`
- **Target Example File(s)**: `example/test/example_verification_test.dart`
- **Public Surface Covered**: `kSharedMediaStreamChannel`, `kGetInitialSharedMediaChannel`, `kRecordSentMessageChannel`, `kResetInitialSharedMediaChannel`, `kSharedAttachmentTag`, `kSharedMediaTag`, `kSharedMediaLegacyTag`, `ShareIntentsApiCodec`, `defaultIsAppleLikeUriPath`, `sharedAttachmentWireMap`, `sharedMediaWireMap`, `decodeSharedMedia`
- **Scenario to Implement**: Assert exact channel strings and tag numbers (128, 129, 130); encode/decode `SharedAttachment` and `SharedMedia` through `ShareIntentsApiCodec` using `WriteBuffer`/`ReadBuffer`; compare `sharedAttachmentWireMap` / `sharedMediaWireMap` (all 9 keys present, nulls preserved); decode both tagged payloads and plain maps via `decodeSharedMedia` with `isAppleLikeUriPath` returning `true` vs `false`; call `defaultIsAppleLikeUriPath()`.
- **Assertions Required**:
  - All 9 `SharedMedia` keys are always present in `sharedMediaWireMap` (even when `null`).
  - `ShareIntentsApiCodec` round-trips tags 128/129/130 without data loss.
  - Percent-encoded paths decode only when `isAppleLikeUriPath()` returns `true`.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Probe `decodeSharedMedia` with invalid/non-map input to ensure it surfaces a typed error rather than a raw cast failure.

### REQ-10: Platform Drivers & `ShareIntentService`

- **Package & Barrel(s)**: `zuraffa_intents` — `package:zuraffa_intents/zuraffa_intents.dart`
- **Target Example File(s)**: `example/test/example_verification_test.dart`
- **Public Surface Covered**: `MethodChannelShareIntentPort`, `SharePlusShareSenderPort`, `ZuraffaIntentsPlatform`, `MethodChannelZuraffaIntentsPlatform`, `ShareIntentService`
- **Scenario to Implement**: Mock the Pigeon channels and EventChannel via `TestDefaultBinaryMessengerBinding`, drive `MethodChannelShareIntentPort` and `MethodChannelZuraffaIntentsPlatform` (including `supported: false` yielding `IntentsFailureCodes.unsupportedPlatform`), exercise `SharePlusShareSenderPort` error/fake path offline, verify `ZuraffaIntentsPlatform.instance` override and `reset()`, and test `ShareIntentService.platform(binaryMessenger: ...)` plus direct constructor injection.
- **Assertions Required**:
  - `MethodChannelShareIntentPort` decodes initial share, emits live share, records sent message, and resets initial share cleanly over mocked channels.
  - `supported: false` returns `Err` carrying `IntentsFailureCodes.unsupportedPlatform` (never raw `MissingPluginException`).
  - `ShareIntentService` delegates both inbound and outbound calls cleanly.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Check whether `MethodChannelZuraffaIntentsPlatform.dispose()` cancels stream resources cleanly without throwing.

### REQ-11: `testing.dart` Barrel (`MockIntentsPort`, `ShareFixtures`, `MockScenarioPolicy`)

- **Package & Barrel(s)**: `zuraffa_intents` — `package:zuraffa_intents/testing.dart`
- **Target Example File(s)**: `example/test/example_verification_test.dart`
- **Public Surface Covered**: `MockIntentsPort`, `ShareFixtures`, re-exported `MockScenarioPolicy`
- **Scenario to Implement**: Import `package:zuraffa_intents/testing.dart` alone, inspect `ShareFixtures` deterministic values, and instantiate `MockIntentsPort` across all `MockScenarioPolicy` modes (`happyPath`, `empty`, `failure`, `timeout`, `cancelled`), verifying both inbound and outbound operations.
- **Assertions Required**:
  - `testing.dart` exposes `MockIntentsPort`, `ShareFixtures`, and `MockScenarioPolicy`.
  - Every `MockScenarioPolicy` value yields the expected deterministic `Ok` or `Err(AppFailure)` result.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Verify `MockIntentsPort` honors `MockScenarioPolicy.empty` by returning `Ok(null)` for `getInitialSharedMedia`.

### REQ-12: Example App Audit Fixes & Full-Flow Verification

- **Package & Barrel(s)**: `zuraffa_intents` — `example/`
- **Target Example File(s)**: `example/pubspec.yaml`, `example/lib/main.dart`, `example/README.md`, `example/test/widget_test.dart`, `example/test/example_verification_test.dart`
- **Public Surface Covered**: Full `ShareIntentsApp` UI flow + pub.dev example metadata + `scripts/check_path_deps.py`
- **Scenario to Implement**: Align stale `zuraffa_core: ^8.0.0-dev.51` in `example/pubspec.yaml`, replace legacy `PlatformException` mentions in `example/README.md` with `AppFailure` / `IntentsFailure`, document outbound send, module, use cases, projections, and `testing.dart`, run `python3 scripts/check_path_deps.py`, and run both `test/widget_test.dart` and `test/example_verification_test.dart` under `flutter test --concurrency=2`.
- **Assertions Required**:
  - `python3 scripts/check_path_deps.py` exits 0.
  - Both widget and verification test suites pass at `--concurrency=2`.
  - Verification runner prints `[PASS] REQ-01` through `[PASS] REQ-12` and ends with `ALL CHECKS PASSED`.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Verify `example/pubspec.lock` remains untracked per repo policy (`#27`).

## 5. Public API Coverage Accounting

| Package | Barrel | Total Symbols | Primary Symbols | Zorphy Companions (Parents) | Covered by REQs | Unaccounted |
| ------- | ------ | ------------- | --------------- | --------------------------- | --------------- | ----------- |
| `zuraffa_intents` | `zuraffa_intents.dart` | 95 | 57 | 38 (10: `ShareCommand`, `ReceiveInitialShareCommand`, `ResetInitialShareCommand`, `WatchSharesCommand`, `RecordSentMessageCommand`, `ShareTextCommand`, `ShareFilesCommand`, `SharedAttachment`, `SharedMedia`, `ShareUiProjection`) | `REQ-01..REQ-10`, `REQ-12` | `0` |
| `zuraffa_intents` | `testing.dart` | 2 (+1 re-export) | 2 | 0 (0) | `REQ-11` | `0` |

## 6. Gap & Workaround Log

Appended in real time by `package-example-build` whenever a real package or ecosystem misfire is discovered and filed via `/oracle-create-issue`.

| Req ID | Owning Repo | Misfire Summary | Issue (`/oracle-create-issue`) | Workaround / Status |
| ------ | ----------- | --------------- | ------------------------------ | ------------------- |
