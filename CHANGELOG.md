## 8.0.0-dev.72 - 2026-12-30

Release 8.0.0-dev.72: core/codegen 8.0.0-dev.72, zorphy 3.11.8, zuraffa_ci 1.5.13, mutation_test 2.0.11, mutation_gate 0.20.2

## 8.0.0-dev.70 - 2026-12-28

Mono-version alignment to 8.0.0-dev.70 (zuraffa_core ^8.0.0-dev.70, zorphy 3.11.7, zuraffa_ci 1.5.12, mutation_gate 0.20.1, mutation_test 2.0.9).

## 8.0.0-dev.66 - 2026-12-25

8.0.0-dev.66 train line (core/codegen/zuraffa/flutter dev.66), zorphy 3.11.4, mutation_gate 0.19.0, mutation_test 2.0.7, zuraffa_ci 1.5.8.

## 8.0.0-dev.63 - 2026-12-23

dev.63 release: zorphy 3.11.2, zuraffa_ci 1.5.7, mutation_test 2.0.5, mutation_gate 0.18.7

## 8.0.0-dev.61 - 2026-12-23

dev.61 release: zorphy 3.11.1, zuraffa_ci 1.5.5, mutation_test 2.0.4, mutation_gate 0.18.6

## 8.0.0-dev.60 - 2026-12-22

dev.60 release: zorphy 3.11.0, zuraffa_ci 1.5.4, mutation_test 2.0.3, mutation_gate 0.18.5

## 8.0.0-dev.59 - 2026-12-22

dev.59 release: zorphy 3.11.0, zuraffa_ci 1.5.4, mutation_test 2.0.3, mutation_gate 0.18.5

## 8.0.0-dev.58 - 2026-12-21

- Mono-version fleet alignment to 8.0.0-dev.58; internal dependencies refreshed; xml override 7.1.0.

## 8.0.0-dev.51 - 2026-12-20

8.0.0-dev.51: fleet mono-version alignment, plus the v8-gap hardening of the
intents package: every lint suppression removed, complete Zorphy parts with a
freshness gate, and a passing `zfa proof check`.

## 8.0.0-dev.47 - 2026-12-17

8.0.0-dev.47: zorphy 3.9.6 line alignment

## 8.0.0-dev.46 - 2026-12-17

8.0.0-dev.46: carry the closed-upstream fix #2156 so locked consumers can proceed

## 8.0.0-dev.45 - 2026-12-17

Zuraffa 8.0.0-dev.45: zorphy ^3.9.5, zuraffa_core ^8.0.0-dev.45

## 8.0.0-dev.37 - 2026-12-13

The v8 migration of the share seam (issue #30). The public v7 facade
(`ShareIntentService`, `ShareIntentPort`, `ShareSenderPort`, the method-channel
driver and the wire codec) stays source-compatible, but v8 is a breaking
release around it:

- `registerShareIntentDependencies` is removed — compose through
  `IntentsModule` (a `ZfaModule`) or construct `ShareIntentService` with the
  ports you want.
- `SharedMedia(...)` / `SharedAttachment(...)` are now
  `SharedMedia.fromTrusted(...)` / `SharedAttachment.fromTrusted(...)`.
- `SharedMedia.fromJson` / `SharedAttachment.fromJson` return a `Result`
  instead of throwing.
- `get_it` and `json_annotation` are dropped from the package and the example.

See the README's "Migrating to v8" section. Everything below is additive.

- **Typed v8 port**: `IntentsPort` / `ZuraffaIntentsPlatform` take a trailing
  `ZfaContext` and answer `Future<Result<T, AppFailure>>` (or a cancellation-
  aware `Stream`). Channel errors normalize into the kernel failure
  vocabulary: `MissingPluginException` → `intents.unsupported_platform`,
  malformed payloads → `intents.malformed_payload`, channel errors →
  `intents.channel_error`.
- **Domain commands**: `@ZorphyIntent` command family (`ShareCommand` and its
  leaves) separates validated commands from platform-share payloads.
- **UseCase boundary**: `ShareCommandGateway`, `ReadInitialShareUseCase`,
  `ResetInitialShareUseCase`, `WatchSharesUseCase`,
  `RecordSentMessageUseCase`, `SendTextUseCase`, `SendFilesUseCase` and the
  `IntentsUseCases` bundle. No platform callback writes to a widget.
- **`IntentsModule implements ZfaModule`** (`id: zuraffa_intents`) with the
  kernel's `registerDescriptors` / `configure` / `start` / `stop` lifecycle.
- **Mock-first testing**: deterministic `ShareFixtures`, `MockIntentsPort`
  driven by `MockScenarioPolicy` (happyPath, empty, failure, timeout,
  cancelled) and the privacy-filtered `ShareUiProjection` UI projection.
- **zorphy 3.8.1**: entities migrated to the v3 archetypes
  (`@ZorphyValue`) and regenerated; `zuraffa_core 8.0.0-dev.37` replaces
  `zuraffa`; `get_it` is removed from the package and the example.
- **zorphy 3.8.2 floor** (#35): `zorphy` / `zorphy_annotation` raised to
  `^3.8.2`, the v8 release baseline, so no zorphy 2.x constraint remains in
  the published graph.

## 7.6.1 - 2026-11-20

7.6.1: pub.dev score improvements across the fleet — added a pana-recognized example/README.md to 12 packages (zuraffa_observability, session, storage, graphql, minio, tui, ffi, vendure, flutter, inappwebview, ocr, purchase); cleared all analyzer infos in zuraffa and zuraffa_flutter (deprecated flutter/material.dart -> material_ui, withOpacity -> withValues) for 50/50 static analysis.

## 7.6.0 - 2026-11-19

Fleet release 7.6.0: zuraffa_observability moves its OTel base to dartastic_opentelemetry with a sealed test-capture seam + facade re-exports (issue #4); zuraffa_vendure + zuraffa_graphql adopt graphql_plus ^5.3.0; fleet-wide zorphy/zorphy_annotation raised to ^2.5.1 with all entities regenerated from scratch.

## 7.5.1 - 2026-11-17

- **iOS share VC hardening (arrrrny/zik_zak#893, fixed there in zik_zak#892)**:
  `ShareIntentIosViewController.saveSharedMedia()` no longer calls
  `NSExtensionContext.intent` off the share extension point — the property
  THROWS an uncaught ObjC exception from extension points that don't declare
  it (documented only for Share/Intents), SIGSEGV-ing the extension process
  on iOS 26 before the handoff ever ran (observed as a dead Action-extension
  row in a consumer app). The extension point is read from the bundle's
  `NSExtension` → `NSExtensionPointIdentifier` dictionary (the documented
  location; the flat key stays as a fallback) and `.intent` is called only
  for `com.apple.share-services`. Also hardened both platforms'
  `handleInputItems()` against an empty/late `inputItems` array (the
  `extensionContext!.inputItems[0]` force-subscript crashed the same way) —
  and that path now fails LOUDLY (an error alert on iOS, an os_log error plus
  `completeRequest` on macOS) instead of leaving the share sheet up with no
  feedback.

## 7.5.0 - 2026-11-15

Release 7.5.0: Signal-backed view-state migration template with SignalScope ownership (#2076); signal listener/subscription cleanup on eager-delivery throw (#2081, #2083); UseCase/StreamUseCase catch-all SEVERE logs now carry the cause (#2077, #2079); dependencies upgraded and pinned to latest resolvable.

## 7.4.2 - 2026-11-13

- Mono-version fleet alignment to 7.4.2; internal dependencies refreshed; xml override 7.1.0.

## 7.4.1 - 2026-11-11

Fleet release 7.4.1: core adds zfa tunnel (Cloudflare-hosted MCP servers), MCP streamable-HTTP transport with usecase tools, blocking lifecycle hooks (#2032), typed tool param coercion (#2061); whole fleet mono-aligned to 7.4.1.

## 7.3.6 - 2026-11-02

- Mono-version fleet alignment to 7.3.6; internal dependencies refreshed; xml override 7.1.0.

## 7.3.2 - 2026-10-31

- **Outbound send port (spec 1205, issue #9, PR #10)**: `ShareSenderPort`
  + `ShareSendResult` in `lib/src/domain/outbound/`, `InMemoryShareSenderAdapter`
  in `lib/src/data/outbound/`, and the `share_plus`-wrapping
  `SharePlusShareSenderPort` platform driver in `lib/src/platform/share_plus/`.
  `ShareIntentService` exposes `shareText`/`shareFiles` (optional subject,
  per-path MIME hints, optional iPad anchor rect) over the same facade and
  construction pattern as the receiving seam; the outcome is the share surface
  being presented, not a delivery receipt, and the one error path resolves
  failure instead of throwing. `share_plus` is now an internal implementation
  detail of this package.
- Mono-version fleet alignment: the whole zuraffa family ships at 7.3.2.
- `zuraffa` dependency constraint unified to ^7.3.2; README install guide
  refreshed to 7.3.2.

## 7.3.0 - 2026-10-28

- Mono-version fleet alignment: the whole zuraffa family ships at 7.3.0 together with the core.
- `zuraffa` dependency constraints unified to ^7.3.0; cross-family constraints move with the release.
- Fleet-wide `dependency_overrides: xml: 7.1.0`; README install guides refreshed to 7.3.0.

## 7.2.0 - 2026-10-28

- Mono-version fleet alignment: the whole zuraffa family now ships at the same version as the core.
- `zuraffa` dependency constraint unified to ^7.2.0 across the fleet.
- zuraffa_storage now wraps the maintained `zuraffa_minio` fork instead of the abandoned `minio` package (xml 7 compatible).
- Fleet-wide `dependency_overrides: xml: 7.1.0` policy; README install guides refreshed to the release version.

## 1.0.3

- Constraint-only refresh: `get_it` `^9.3.0`, `build_runner` `^2.16.2`,
  `mutation_test` `^1.8.1`. No code changes.

## 1.0.2

- Widen `zuraffa` to `^7.0.0` — the package imports no zuraffa symbols
  (constraint-only change, no code changes); keeps the fleet resolvable on
  zuraffa 7 without an override.

## 1.0.1

- **Built on the published `zuraffa` framework (^6.2.2)** — fleet-wide
  constraint sync.
- **Relicensed BSD-3-Clause → MIT** to match the Zuraffa fleet standard.
- Spec re-certification: full zfa TDD cycle re-run on both specs
  (spec-001 19 behaviors, spec-002 18 behaviors, mutation 1.0).

## 1.0.0

- Initial release: the incoming-share seam for the Zuraffa ecosystem.
- Replaces `zikzak_share_handler` end to end: receive shared text/media
  (boot-time initial share + live broadcast stream) and record sent messages
  for share-menu suggestions, with the same argument mapping and wire
  contract.
- Pure-Dart core (spec-001): `SharedAttachmentType` / `SharedAttachment` /
  `SharedMedia` zorphy entities with JSON round-trips, `ShareIntentPort`,
  `InMemoryShareIntentAdapter`, `ShareIntentService`, GetIt composition root
  — 19 TDD behaviors, deliberate-mutant matrix 0 SURVIVED.
- Platform-interface layer (spec-002): Pigeon-shaped `ZuraffaIntentsApi`
  channels (result/error/channel-error semantics), type-tagged
  `ShareIntentsApiCodec` (128/129/130), iOS/macOS `Uri.decodeFull`
  attachment-path quirk behind a `kIsWeb`-short-circuited injectable
  predicate, `sharedMediaStream` EventChannel lazy singleton, platform
  composition-root wiring — 22 TDD behaviors (U20–U41), deliberate-mutant
  matrix 0 SURVIVED.
- Native implementations ported from the proven `zikzak_share_handler`
  sources: Android (Kotlin + Pigeon Java), iOS/macOS (Swift, SPM
  `Package.swift` **and** CocoaPods podspecs — the source shipped only a
  dangling podspec reference).
- Platform support: Android, iOS, macOS only. Linux/Windows/web stubs removed
  to focus on proven mobile+desktop platforms where share intents have OS-level
  support.
- Publish-ready: BSD-3 license, migration README, `flutter pub publish
  --dry-run` clean.
