# zuraffa_intents example

A fully working share-intents app and offline verification suite for **android, ios and macos**. It binds
the real platform driver through the plugin's composition root and exercises
every operation the plugin exposes:

| Plugin operation | Where in the app / suite |
| --- | --- |
| `getInitialSharedMedia` | the "Boot-time initial share" card (read on start; refresh icon re-reads) & `REQ-04`/`REQ-06`/`REQ-10` |
| `resetInitialSharedMedia` | the sweep icon on that card & `REQ-04`/`REQ-06` |
| `sharedMediaStream` | the "Live share stream" feed — every incoming share is appended & `REQ-04`/`REQ-06` |
| `recordSentMessage` | the form — all four arguments (`conversationIdentifier`, `conversationName`, `conversationImageFilePath`, `serviceName`) & `REQ-04`/`REQ-06` |
| `AppFailure` / `IntentsFailure` | surfaced in the error banner as `code: message` (e.g. `intents.channel_error`) |
| `ShareCommand`, `ShareCommandGateway`, `IntentsModule`, `IntentsUseCases` | `test/example_verification_test.dart` (`REQ-02`, `REQ-05`, `REQ-06`) |
| `ShareDeepLinkIngress` / `defaultShareDeepLinkResolver` | `test/example_verification_test.dart` (`REQ-07`) |
| `ShareUiProjection` (`incomingShareUiProjection`, `outgoingShareUiProjection`) | `test/example_verification_test.dart` (`REQ-08`) |
| `ShareIntentsApiCodec`, wire constants, `decodeSharedMedia` | `test/example_verification_test.dart` (`REQ-09`) |
| `MockIntentsPort`, `ShareFixtures`, `MockScenarioPolicy` (`testing.dart`) | `test/example_verification_test.dart` (`REQ-11`) |

The **in-memory demo** switch (app bar) swaps the platform driver for the
pure-Dart `InMemoryShareIntentAdapter`, whose producer side powers the
"Simulate boot share" / "Simulate live share" buttons — the full receive
flow, try-able without an OS share sheet.

## Setup & Verification

```sh
# 1. Verify root pubspec has no leaked path: overrides
python3 ../scripts/check_path_deps.py

# 2. Format, analyze & run all offline verification tests
flutter pub get
dart format --output=none --set-exit-if-changed lib/main.dart test/
flutter analyze --fatal-infos
flutter test --concurrency=2 test/widget_test.dart test/example_verification_test.dart
```

## Run Interactive App

```sh
flutter pub get
flutter run            # pick an android / ios / macos device
```

## Verification Matrix (`REQ-01..REQ-12`)

| ID | Feature Area | Public Surface | Assertions | Status |
| -- | ------------ | -------------- | ---------- | ------ |
| REQ-01 | Share Entities & Enum | `SharedAttachmentType`, `SharedAttachment`, `SharedMedia` | Wire/JSON round-trip, null-clearing `copyWith`, equality, all enum values | PASS |
| REQ-02 | `ShareCommand` Union & Codecs | `ShareCommand`, 6 `*Command` subtypes, `ShareCommandWireCodecs` | Exhaustive switch, `intentDigest`, `toWire`/`fromWire`, codec table round-trip | PASS |
| REQ-03 | Failures, Ports & Send Result | `IntentsFailureCodes`, `IntentsFailure`, `IntentsPort`, `ShareIntentPort`, `ShareSenderPort`, `ShareSendResult`, `requireSharePresented` | Failure code parity, `requireSharePresented` maps `failure` to `Err` | PASS |
| REQ-04 | In-Memory Adapters & Record | `InMemoryShareIntentAdapter`, `InMemoryShareSenderAdapter`, `ShareSendRecord` | Inbound boot/reset/stream/record + outbound text/files recording | PASS |
| REQ-05 | `IntentsModule` & `IntentsUseCases` | `IntentsModule`, `IntentsUseCases` | Module `start`/`stop`, constructor-injected port, exposed use cases | PASS |
| REQ-06 | Use Cases & `ShareCommandGateway` | `ShareCommandOutcome` (+3 subtypes), `ShareCommandGateway`, 6 `*UseCase` classes | Gateway dispatches all 6 commands; use cases honor cancellation | PASS |
| REQ-07 | Cold-Start Deep-Link Ingress | `ShareDeepLinkResolver`, `ShareDeepLinkIngress`, `defaultShareDeepLinkResolver` | Cold-start URL resolves to navigation call; null/non-URI skips safely | PASS |
| REQ-08 | Privacy-Safe UI Projections | `ShareUiProjection`, `incomingShareUiProjection`, `outgoingShareUiProjection` | Strips private payload content/paths/ids; wire/JSON round-trip | PASS |
| REQ-09 | Wire Constants, Codec & Quirk | 4 `k*Channel`, 3 `k*Tag`, `ShareIntentsApiCodec`, `defaultIsAppleLikeUriPath`, `sharedAttachmentWireMap`, `sharedMediaWireMap`, `decodeSharedMedia` | Tags 128/129/130 round-trip, plain-map decode, Apple URI decode quirk | PASS |
| REQ-10 | Platform Drivers & Service | `MethodChannelShareIntentPort`, `SharePlusShareSenderPort`, `ZuraffaIntentsPlatform`, `MethodChannelZuraffaIntentsPlatform`, `ShareIntentService` | Fake messenger round-trip, unsupported platform check, service wiring | PASS |
| REQ-11 | Testing Barrel & Scenarios | `MockIntentsPort`, `ShareFixtures`, `MockScenarioPolicy` | Deterministic fixtures; all 5 scenario policies (`happyPath`..`cancelled`) | PASS |
| REQ-12 | Example Audit Fixes & Widget Flow | `example/pubspec.yaml`, `example/README.md`, `example/lib/main.dart`, `example/test/widget_test.dart` | Aligned `zuraffa_core`, updated README, `check_path_deps.py` + tests pass | PASS |

## Receiving real shares per platform

- **Android** — works out of the box: the app's manifest declares
  `ACTION_SEND` / `ACTION_SEND_MULTIPLE` intent filters, so the app appears
  in the share sheet; the plugin reads the activity intent on launch
  (boot-time share) and on `onNewIntent` (live shares while running).
- **iOS** — receiving from the share sheet requires a **Share Extension**
  target that hands the payload to the app (the standard
  `zikzak_share_handler` setup this plugin replaces). Add the extension in
  Xcode and forward to `ZuraffaIntentsPlugin`; then share into the app.
- **macOS** — same as iOS: add a Share Extension in
  `macos/Runner.xcodeproj`, or use the in-memory demo mode to explore the
  API surface.

The tests under `test/` drive the complete flow offline: `widget_test.dart`
verifies boot share → reset → live event → record → channel-error banner, and
`example_verification_test.dart` verifies every symbol across
`zuraffa_intents.dart` and `testing.dart`.
