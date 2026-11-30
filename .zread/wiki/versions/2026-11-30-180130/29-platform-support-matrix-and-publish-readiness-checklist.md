This page answers two beginner-level questions that decide whether `zuraffa_intents` can ship: **which operating systems the package actually supports**, and **what must be true before `flutter pub publish` is allowed to run**. The package deliberately supports a narrow, proven surface — Android, iOS, and macOS — and it backs that claim with executable checks rather than prose, so the support matrix and the release gate are the same artifact viewed from two angles. Everything below is drawn from the repository's own manifests, CI workflow, and test suite.

Sources: [pubspec.yaml](pubspec.yaml#L1-L58), [PUBLISH_READINESS.md](PUBLISH_READINESS.md#L31-L64)

## The Support Matrix at a Glance

The matrix is short by design. Each supported platform is a real native implementation reachable through one Dart facade, and each row of the table below maps to a concrete directory in the repository.

| Platform | Status | Native implementation | Minimum OS | Build system | Artifact that declares it |
| --- | --- | --- | --- | --- | --- |
| Android | ✅ full | Kotlin plugin `ZuraffaIntentsPlugin` + Pigeon Java | API 16 (compile SDK 36, Java 11) | Gradle Kotlin DSL | `android/build.gradle.kts` |
| iOS | ✅ full | Swift plugin, URL-scheme shares + intent donation | iOS 15.6, Swift 5.9 | CocoaPods **and** SPM | `ios/zuraffa_intents.podspec`, `ios/zuraffa_intents/Package.swift` |
| macOS | ✅ full | Swift plugin, same wire contract as iOS | macOS 12.0, Swift 5.9 | CocoaPods **and** SPM | `macos/zuraffa_intents.podspec`, `macos/zuraffa_intents/Package.swift` |
| Linux / Windows / Web | ❌ not supported | none — stubs removed | — | — | absent from `pubspec.yaml` |

"Full" means the platform participates in **both** directions of the seam: receiving shares (boot-time initial share plus the live broadcast stream) and sending text or files out through the native share surface. The README states this explicitly for all three platforms, and the outbound side rides `share_plus` as an internal implementation detail so consumers do not need their own dependency.

Sources: [README.md](README.md#L29-L40), [android/build.gradle.kts](android/build.gradle.kts#L1-L35), [ios/zuraffa_intents.podspec](ios/zuraffa_intents.podspec#L1-L25), [macos/zuraffa_intents.podspec](macos/zuraffa_intents.podspec#L1-L25)

The three native trees are not independent codebases — they are three adapters behind one Dart contract, which is why the matrix can be verified from Dart alone.

```mermaid
flowchart LR
  subgraph Dart["Dart package (lib/)"]
    W["wire module + method-channel driver"]
    F["ShareIntentService facade"]
  end
  A["android/ Kotlin + Pigeon Java"]
  I["ios/ Swift (podspec + SPM)"]
  M["macos/ Swift (podspec + SPM)"]
  A --> W
  I --> W
  M --> W
  W --> F
  F --> P["pub.dev: zuraffa_intents"]
```

Sources: [pubspec.yaml](pubspec.yaml#L18-L29), [lib/src/platform/wire/share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L1-L10)

## Why the Matrix Stops at Three Platforms

The package began as a port of `zikzak_share_handler`, and the port intentionally dropped the platforms that only had stubs. The changelog records the decision plainly: Linux, Windows, and web stubs were removed to focus on the mobile and desktop platforms where share intents have real OS-level support. The specification turns that decision into a hard requirement — **FR-001** says the package declares *exactly three* platforms and carries *no* web, Linux, or Windows surface and no `flutter_web_plugins` dependency.

Sources: [CHANGELOG.md](CHANGELOG.md#L109-L117), [specs/002-publishable-plugin/spec.md](specs/002-publishable-plugin/spec.md#L180-L188)

For a beginner this is the most important architectural fact on the page: **absence is a requirement, not an oversight**. If you add a `web:` block to `pubspec.yaml` to "make the web build work", you break a published contract that the test suite enforces. The historical task list still mentions a six-platform conversion and an unchecked web-plugin task, but the specification is the authoritative source and it says three.

Sources: [specs/002-publishable-plugin/tasks.md](specs/002-publishable-plugin/tasks.md#L7-L11), [specs/002-publishable-plugin/tasks.md](specs/002-publishable-plugin/tasks.md#L26-L30)

## Anatomy of a Publishable Plugin

Publishing a Flutter plugin means shipping the Dart package **plus** every native manifest a consumer's build will read. The tree below shows only the publish-relevant surface; each native directory exists because a specific file in `pubspec.yaml` points at it.

```
zuraffa_intents/
├── pubspec.yaml                  # version, SDK floors, plugin platform map
├── CHANGELOG.md                  # head entry must equal the pubspec version
├── LICENSE                       # MIT
├── README.md                     # platform matrix + migration guide
├── analysis_options.yaml         # lints/recommended; excludes native trees
├── build.yaml                    # zorphy + json_serializable codegen
├── dart_test.yaml                # concurrency 4, 30s timeout
├── android/
│   ├── build.gradle.kts          # namespace, compileSdk 36, minSdk 16
│   └── src/main/
│       ├── AndroidManifest.xml   # empty by design (AGP8-safe)
│       ├── java/…/Messages.java  # Pigeon-generated API
│       └── kotlin/…/ZuraffaIntentsPlugin.kt
├── ios/
│   ├── zuraffa_intents.podspec   # :ios, '15.6', Swift 5.9
│   └── zuraffa_intents/Package.swift
├── macos/
│   ├── zuraffa_intents.podspec   # :osx, '12.0', Swift 5.9
│   └── zuraffa_intents/Package.swift
├── example/                      # publish_to: none, path: ../
├── scripts/
│   ├── check_path_deps.py        # CI base guard
│   └── local_ci.sh               # local CI parity runner
└── test/                         # 59 behaviors + bootstrap smoke
```

Two details in that tree surprise beginners. First, the plugin's own `AndroidManifest.xml` is intentionally empty — the example app's manifest is where `ACTION_SEND` / `ACTION_SEND_MULTIPLE` intent filters live, because an app, not a library, declares what it can receive. Second, the podspecs and `Package.swift` files are not optional extras: `pubspec.yaml` names the podspec path for each Apple platform, and a test asserts those files exist on disk.

Sources: [android/src/main/AndroidManifest.xml](android/src/main/AndroidManifest.xml#L1-L3), [example/android/app/src/main/AndroidManifest.xml](example/android/app/src/main/AndroidManifest.xml#L1-L40), [pubspec.yaml](pubspec.yaml#L18-L29)

## The Publish Gate

Release readiness is not a document you read once; it is a workflow that runs on every push and pull request. The gate has two lanes because the suite exercises platform-conditional logic — the Apple-like URI path predicate is true on macOS and false on Linux — so both halves must run before a release.

```mermaid
flowchart TD
  A["push to master/main or pull_request"] --> B["matrix: ubuntu-latest + macos-latest"]
  B --> C["python3 scripts/check_path_deps.py"]
  C -->|exit 1| X["RED: path dependency escapes the repo"]
  C -->|exit 0| D["flutter pub get"]
  D --> E["flutter analyze --fatal-infos"]
  E --> F["flutter test"]
  F --> G{"matrix.os == ubuntu-latest?"}
  G -->|yes| H["flutter pub publish --dry-run"]
  G -->|no| I["macOS lane done"]
  H --> J["ready for flutter pub publish"]
```

The ordering is deliberate and load-bearing. The path-dependency guard runs **before** `flutter pub get` because a sibling `path:` override that only resolves on a developer checkout kills dependency resolution, and a red base then blocks every later pull request. The dry-run is gated to the Linux lane, so a macOS-only failure cannot hide a packaging problem.

Sources: [.github/workflows/test.yml](.github/workflows/test.yml#L1-L49), [scripts/check_path_deps.py](scripts/check_path_deps.py#L1-L30)

Because private repositories have no GitHub Actions budget, `scripts/local_ci.sh` reproduces the same gate locally. It does not duplicate the workflow — it parses `.github/workflows/*` at run time, selects the workflow matching the simulated event, and executes its steps in order, so editing the workflow changes the local run with no second copy to drift. It is equally honest about what it cannot reproduce: Linux itself, GitHub contexts and secrets, `uses:` actions, and container jobs are skipped or asserted with the reason printed rather than guessed.

Sources: [scripts/local_ci.sh](scripts/local_ci.sh#L1-L58)

## The Readiness Checklist, Item by Item

The audit checklist has eight boxes. The valuable part for a beginner is the third column: for most items, a test or a CI step already proves the box, so you never have to trust a checkbox.

| # | Checklist item | What proves it | Enforced by |
| --- | --- | --- | --- |
| 1 | LICENSE file present | `LICENSE` exists (MIT text) | manual — no automated type check |
| 2 | README complete with migration guide | platform matrix + `zikzak_share_handler` mapping table | manual |
| 3 | CHANGELOG matches version | head entry `## 7.6.1` equals pubspec version | test **U37** |
| 4 | repository / issue_tracker in pubspec | both URLs present verbatim | test **U36** |
| 5 | All tests passing | `flutter test` (59 behaviors + bootstrap) | CI both lanes |
| 6 | `flutter analyze` clean | `--fatal-infos` in CI | CI both lanes |
| 7 | Platform consistency (U38–U41) | channel literals, plugin classes, payload keys | test suite |
| 8 | dry-run validates | `flutter pub publish --dry-run` | CI Ubuntu lane |

U36 is stricter than the checklist suggests: it also requires a `flutter: ">=3.44.0"` floor, a description of at most 180 characters, and the exact rebranded `pluginClass` and Android `package` values. U37 additionally verifies that all four Apple manifest paths — two podspecs and two `Package.swift` files — exist before it compares the changelog head to the version.

Sources: [PUBLISH_READINESS.md](PUBLISH_READINESS.md#L54-L62), [test/platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L666-L724)

The consistency tests are the quiet backbone of the matrix. U38 pins the event-channel literal identically across the Dart wire module and all three native plugins; U39 does the same for the three Pigeon API channel literals across Dart, Pigeon Java, and both Swift APIs; U40 asserts the rebranded plugin classes exist and that zero `zikzak` / `ShareHandler` identifiers survive anywhere in the native trees; U41 checks that every Dart wire key appears in each native `toMap` / `toDictionary`. Together they make a native rename a failing test instead of a silent desynchronization.

Sources: [test/platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L726-L843), [test/platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L845-L860)

## Version Surfaces and the Mono-Version Policy

The fleet runs a **mono-version policy**: every package in the Zuraffa family shares one version number, bumped with `../zuraffa/scripts/update_fleet.sh <version>`, and whenever the version changes the README install guide must be updated in the same change. That policy creates several version strings that must agree, which is exactly where beginners get burned.

| Surface | Current value | Location |
| --- | --- | --- |
| Package version | `7.6.1` | `pubspec.yaml` |
| Example version | `7.6.1` | `example/pubspec.yaml` |
| CHANGELOG head | `## 7.6.1` | `CHANGELOG.md` |
| README install constraint | `^7.3.8` | `README.md` |
| iOS podspec version | `1.0.0` | `ios/zuraffa_intents.podspec` |
| macOS podspec version | `1.0.0` | `macos/zuraffa_intents.podspec` |
| `zuraffa` constraint | `^7.6.1` | `pubspec.yaml` |
| Dart / Flutter floors | `^3.13.1` / `>=3.44.0` | `pubspec.yaml` |
| Example SDK floor | `^3.13.2` | `example/pubspec.yaml` |

Only one of those rows is machine-checked. U37 compares the CHANGELOG head to the pubspec version, so the `7.6.1` / `7.6.1` pair is safe; the README constraint, the podspec versions, and the audit document are not covered by any test and must be verified by hand before publishing.

Sources: [PUBLISH.md](PUBLISH.md#L1-L7), [pubspec.yaml](pubspec.yaml#L1-L16), [example/pubspec.yaml](example/pubspec.yaml#L1-L8)

## Known Drift to Close Before You Publish

The repository is in good shape, but a pre-publish review surfaces five mismatches that no automated gate catches. None of them blocks `flutter pub publish --dry-run`; all of them affect what a consumer sees.

| Item | Current state | Why it matters | How to close |
| --- | --- | --- | --- |
| License type | `LICENSE` is MIT, but both podspecs declare `BSD-3-Clause` | CocoaPods consumers read the wrong license | align podspec `s.license` with the MIT file |
| Podspec version | `1.0.0` in both podspecs vs `7.6.1` in pubspec | Pod consumers resolve a stale version | bump podspec `s.version` with the fleet |
| README install | `^7.3.8` vs package `7.6.1` | violates the mono-version policy | update the snippet in the same release change |
| Audit document | `PUBLISH_READINESS.md` records version `1.0.0`, dated 2026-09-08 | the readiness record is stale | refresh or archive after the release |
| Task text | `tasks.md` says "six platforms" and lists an unchecked web plugin | contradicts FR-001's three-platform rule | treat the spec as authoritative |

The license drift has a clear history: the changelog records a deliberate `BSD-3-Clause → MIT` relicense to match the fleet standard, and the podspecs were simply never updated. The version drift is the same class of problem the mono-version policy exists to prevent.

Sources: [LICENSE](LICENSE#L1-L3), [CHANGELOG.md](CHANGELOG.md#L83-L89), [ios/zuraffa_intents.podspec](ios/zuraffa_intents.podspec#L5-L24), [macos/zuraffa_intents.podspec](macos/zuraffa_intents.podspec#L5-L24), [PUBLISH_READINESS.md](PUBLISH_READINESS.md#L1-L10)

## Pre-Publish Runbook

Run these in order from the repository root. Steps 1–5 are exactly what CI runs, so a green local pass predicts a green build; step 6 is the mono-version obligation that no tool performs for you.

1. `flutter pub get` — resolve dependencies exactly as CI does.
2. `python3 scripts/check_path_deps.py` — confirm no `path:` dependency leaves the repo; expect `0 outside the repo`.
3. `flutter analyze --fatal-infos` — the same strictness as CI, where infos are fatal.
4. `flutter test` — 59 behaviors plus the bootstrap smoke test.
5. `flutter pub publish --dry-run` — validate the archive without uploading.
6. Bump the fleet with `../zuraffa/scripts/update_fleet.sh <version>`, then update the README install snippet to that same version in the same change.
7. `flutter pub publish` — only after steps 1–6 are green.

If you prefer one command that mirrors CI, use `./scripts/local_ci.sh` (add `--plan` to print the steps without running them, or `--job test` to run a single job). Remember that the local runner cannot reproduce the Linux host, so the Ubuntu-only dry-run step is the one part of the gate you should still run explicitly.

Sources: [README.md](README.md#L171-L192), [scripts/local_ci.sh](scripts/local_ci.sh#L14-L24), [PUBLISH.md](PUBLISH.md#L6-L7)

## Troubleshooting the Gate

| Symptom | Most likely cause | Fix |
| --- | --- | --- |
| `flutter pub get` fails only in CI | a sibling `path:` override added by fleet alignment | drop the override; `check_path_deps.py` names the offender |
| `check_path_deps.py` exits 2 | no `pubspec.yaml` under the root, or wrong root | run it from the repo root |
| U36 fails | missing `repository` / `issue_tracker`, long description, wrong plugin class | correct `pubspec.yaml` |
| U37 fails | CHANGELOG head does not equal the pubspec version | add the release entry |
| U38 / U39 fail | a channel literal drifted between Dart and native | align all four files |
| U40 fails | leftover `zikzak` / `ShareHandler` identifier | complete the rebrand |
| dry-run warns about uncommitted files | the tree is dirty | commit before publishing |
| macOS lane green, Ubuntu lane red | packaging issue invisible on macOS | read the Ubuntu dry-run log |

Sources: [scripts/check_path_deps.py](scripts/check_path_deps.py#L140-L170), [test/platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L666-L724), [.github/workflows/test.yml](.github/workflows/test.yml#L29-L48)

## Where to Go Next

The support matrix is the *output* of the architecture, so the natural next read is the structural explanation: [Two Seams, One Facade: Port/Adapter Architecture Explained](10-two-seams-one-facade-port-adapter-architecture-explained) shows why three native adapters can share one contract. To understand how the gate is produced and enforced, read [Spec-Driven TDD: Specs, Tasks, and the Evidence Chain](26-spec-driven-tdd-specs-tasks-and-the-evidence-chain) and [Mutation Testing and the Zero-Survived Standard](27-mutation-testing-and-the-zero-survived-standard). For the two guards that protect the release path specifically, see [Path-Dependency Guard and Fleet Mono-Version Alignment](28-path-dependency-guard-and-fleet-mono-version-alignment) and [Enforcing Dart–Native Consistency Against Silent Drift](25-enforcing-dart-native-consistency-against-silent-drift). Finally, [Local Verification and CI Parity with scripts/local_ci.sh](9-local-verification-and-ci-parity-with-scripts-local_ci-sh) turns this checklist into a repeatable local habit.