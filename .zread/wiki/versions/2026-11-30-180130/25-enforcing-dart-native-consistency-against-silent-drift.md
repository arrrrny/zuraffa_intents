This page documents the enforcement apparatus that keeps the Dart half of `zuraffa_intents` and its three ported native halves (Kotlin, iOS Swift, macOS Swift) from drifting apart without any signal. The scope is deliberately narrow: **the mechanisms, their strength boundaries, and the evidence that they actually bite** — not the wire format itself, which is covered in [Channel Names, Nine-Key Wire Maps, and the Type-Tagged Codec](16-channel-names-nine-key-wire-maps-and-the-type-tagged-codec), nor the native plugin internals, covered in [Android Kotlin Plugin and Dynamic Shortcut Donation](23-android-kotlin-plugin-and-dynamic-shortcut-donation) and [iOS and macOS Swift Plugins, URL Schemes, and Intent Donation](24-ios-and-macos-swift-plugins-url-schemes-and-intent-donation). The premise of everything below is a structural asymmetry: the Dart side is compiled and executed on every commit, and the native sides are not compiled at all in this repository's CI, so the only automated thing standing between a correct seam and a silently broken one is a **test that reads native source as text**.

## The Structural Asymmetry That Makes Drift Silent

The CI workflow runs a two-lane matrix (`ubuntu-latest`, `macos-latest`) whose steps are `check_path_deps.py`, `flutter pub get`, `flutter analyze --fatal-infos`, `flutter test`, and a Linux-only `flutter pub publish --dry-run`. There is no `xcodebuild`, no Gradle assemble, no `swift build` step anywhere in the pipeline, and there cannot be one: the spec records that the environment has no Android/iOS/macOS toolchains and that the natives are a faithful port pinned by the consistency suite rather than by a compiler. The consequence is precise and worth stating in the first paragraph of any reasoning about this codebase: **a renamed channel literal, a reordered `if` branch, or a re-introduced force-unwrap in Swift produces a green build and a broken app**, because the code that would fail is never built and the process that would crash runs inside a host `.appex`, not inside the Dart test binary.

The diagram below shows where the blind spot sits relative to the gate. The prerequisite is simply that `flutter test` executes Dart and reads files; it does not link or run native code.

```mermaid
flowchart LR
    subgraph Gate["CI gate — .github/workflows/test.yml"]
        A["flutter analyze"] --> B["flutter test"]
        B --> C["pub publish --dry-run"]
    end
    subgraph DartHalf["Dart half — compiled on every commit"]
        W["wire/share_intents_wire.dart<br/>channel literals + wire maps"]
        P["method_channel_share_intent_port.dart"]
    end
    subgraph NativeHalf["Native halves — never compiled in this repo"]
        K["Kotlin plugin + Messages.java"]
        I["iOS Swift plugin + SharedModels.swift"]
        M["macOS Swift plugin + SharedModels.swift"]
    end
    B -->|"executes"| W
    B -->|"executes"| P
    B -.->|"reads as text: U38..U42, A7, U10"| K
    B -.->|"reads as text: bug guards"| I
    B -.->|"reads as text: bug guards"| M
    W ==>|"identical literals at runtime"| K
    W ==>|"identical literals at runtime"| I
    W ==>|"identical literals at runtime"| M
```

What the gate can and cannot establish is therefore not a matter of diligence but of mechanism, and the split is clean enough to tabulate. Everything in the left column is enforced by execution; everything in the right column is enforced, if at all, by string matching over source files.

| CI proves by execution | CI cannot prove, ever |
| -- | -- |
| Dart wire maps, codec, and driver behaviour | That Kotlin/Swift compiles |
| Pure-Dart port and facade contracts | That a Swift branch is reachable |
| Package declaration and file existence | That an `.appex` hand-off delivers |
| That a native source file contains a literal | That the literal is used on the live path |

Sources: [test.yml](.github/workflows/test.yml#L16-L48), [spec.md](specs/002-publishable-plugin/spec.md#L302-L309), [macos-open-prompt-suppression/test.md](.specify/bugs/macos-open-prompt-suppression/test.md#L14-L20)

## Three Enforcement Classes, One Per Drift Surface

The suite does not use one technique for everything; it uses the **weakest technique that still kills the drift class in question**, and the choice is systematic. Cross-language *identifier* drift is killed by equality assertions over literals. *Payload shape* drift is killed by key-set assertions in both directions. *Intra-native behavioural* drift — the class a compiler would normally catch — is killed by textual contract pins that assert source shape, branch order, and the absence of hazardous constructs. A fourth, smaller class covers packaging declarations, ensuring the native trees the other three classes read actually exist and are declared.

The relationship diagram below maps each drift surface to its enforcement class and the file that carries it. Read it as a coverage map: every arrow is a place where a silent change becomes a red test.

```mermaid
flowchart TB
    D1["Drift: channel literal renamed<br/>on one side only"] --> C1["Class A — literal equality"]
    D2["Drift: payload key added/renamed<br/>on one side only"] --> C2["Class B — key-set parity"]
    D3["Drift: Swift/Kotlin behaviour<br/>reverted or reordered"] --> C3["Class C — textual contract pin"]
    D4["Drift: native tree undeclared<br/>or deleted"] --> C4["Class D — declaration existence"]
    C1 --> T1["U38, U39, A7"]
    C2 --> T2["U21 + U41"]
    C3 --> T3["extension_intent_guard,<br/>macos_file_url_shadowing,<br/>macos_open_prompt, U42"]
    C4 --> T4["U36, U37, U10(d)"]
```

| Class | Invariant enforced | Mechanism | Representative test | Drift it catches |
| -- | -- | -- | -- | -- |
| A | The same channel literal exists in Dart and in every native carrier | `contains` on each file's source | `U38`, `U39`, `A7` | A rename on one side; a rebrand regression |
| B | The nine payload keys exist on both sides | Dart emits exactly nine; each native `toMap`/`toDictionary` contains all nine | `U21`, `U41` | A dropped or renamed field that would silently decode as `null` |
| C | Native source retains a specific shape, order, or absence | Scoped body slicing, index comparison, `isNot(contains(...))` | `macos_file_url_shadowing_test.dart`, `U42` | A reverted fix; a shadowing branch order; a force-unwrap |
| D | The natives are declared and present on disk | `File(...).existsSync()`, pubspec line checks | `U36`, `U37`, `U10` | A missing podspec or `Package.swift` |

Sources: [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L726-L897), [a7_test.dart](test/tdd/002-publishable-plugin/a7_test.dart#L13-L63), [u10_test.dart](test/tdd/002-publishable-plugin/u10_test.dart#L51-L85), [spec.md](specs/002-publishable-plugin/spec.md#L250-L259)

## Anatomy of a Textual Contract Pin

A naive pin is `expect(source, contains('dismissWithError()'))`, and it is nearly worthless: it passes if the token exists anywhere in the file, including in a dead function, a comment, or the wrong controller. The guards in this repo are built to a higher standard, and the difference is entirely in **how the assertion's subject is scoped**. Two helpers do the scoping. `_functionBody(path, signature)` locates a Swift function by its signature and slices forward to the next `\n    public func ` declaration, so assertions run against one function body rather than the whole file. `_firstCheckIndex(path, type)` returns the index of the first `hasItemConformingToTypeIdentifier(<type>)` check and asserts that index is non-negative, so a renamed type fails with a named reason instead of an index of `-1` silently ordering "before" everything.

The canonical example of a fully anchored pin is `U42`, which pins the macOS lifecycle-delegate selector. It asserts the presence of `@objc(handleOpenURLs:)`, then asserts the **exact adjacency** of the pin and the hook declaration as a single concatenated needle, then asserts the declaration's index is greater than the pin's index, then slices the body and asserts the slice did not escape into a neighbouring function. The reason string states the design intent outright: *somewhere-after alone would miss the skew case where the selector gets pinned onto an earlier method*. The assertion ladder below is the reusable form of that reasoning.

| Assertion strength | Example | What still slips through |
| -- | -- | -- |
| Whole-file `contains` | `source contains 'handleUrl(url: url, setInitialData: true)'` | The call exists in an unreachable function |
| Scoped body `contains` | `_functionBody(...)` contains `dismissWithError()` | The call sits in the wrong branch of the body |
| Presence + absence pair | `contains 'extensionContext?.inputItems'` **and** `isNot(contains 'extensionContext!')` | A second force-unwrap written differently |
| Index ordering | `_firstCheckIndex(fileURLType) < _firstCheckIndex(urlContentType)` | Nothing — this is the strongest form used here |
| Adjacency-anchored needle | `'$pin\n    public func handleOpen(_ urls: [URL]) -> Bool'` | Nothing; a moved pin fails |

Sources: [extension_intent_guard_test.dart](test/extension_intent_guard_test.dart#L20-L33), [macos_file_url_shadowing_test.dart](test/macos_file_url_shadowing_test.dart#L20-L32), [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L922-L959)

## Ordering Invariants: Branch Order as Wire Semantics

Some drift is not a missing token but a **reordered pair of tokens**, and the guards treat order as a first-class contract. The macOS file-URL shadowing guard exists because `public.file-url` conforms to `public.url`: when the URL conformance check runs first, every shared file matches the URL branch, the App Group copy in `handleFiles` is never reached, and the raw sender path crosses into the host app. The assertion is a comparison of two indices, `fileBranch < urlBranch`, with a reason string that names the conformance relationship rather than the symptom. Crucially, the same ordering is pinned a second time for iOS and labelled `(regression)`, so a future macOS-only edit cannot be "fixed" by breaking the Apple twin.

The same file demonstrates the second ordering-adjacent technique: **the copy must happen inside the provider completion**. The pin asserts `continuation.resume(returning: self.copySharedFile(at: tempURL` appears in the source, with the reason that the provider-vended URL is only valid until the block returns, so hoisting the copy out of the closure reintroduces the lifetime bug. That is a temporal invariant expressed as a textual one, and it is the clearest illustration of why these tests read source: the property being protected is not observable from Dart at all.

| Invariant | Assertion form | Failure mode if reverted |
| -- | -- | -- |
| Files checked before URLs (macOS) | index of `fileURLType` check < index of `urlContentType` check | Shared files take the URL path; App Group copy skipped |
| Files checked before URLs (iOS) | same, labelled regression | The Apple twin silently diverges |
| Copy inside the load completion | `contains 'continuation.resume(returning: self.copySharedFile(at: tempURL'` | Provider URL used after its lifetime ends |
| Selector pinned above the hook | adjacency needle + index ordering | Engine probes `handleOpenURLs:`, class exports `handleOpen:` |

Sources: [macos_file_url_shadowing_test.dart](test/macos_file_url_shadowing_test.dart#L36-L88), [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L933-L949)

## Absence Assertions and the Force-Unwrap Family

The third technique is the **negative assertion**, and the extension-intent guard is built almost entirely from it. The header states the crash semantics precisely: `NSExtensionContext.intent` is documented only for the Share extension point and throws an uncaught Objective-C exception from any other one, while `extensionContext!.inputItems[0]` traps on an empty or late items array. The guard therefore asserts `isNot(contains('inputItems[0]'))`, `isNot(contains('extensionContext!'))`, and a non-optional-to-optional signature change (`getNewFileUrl(fileName: String) -> URL?` present, the non-optional form absent). Each negative assertion is paired with a positive one so the fix cannot be achieved by deleting the feature: the allowlist check must exist *and* `extensionContext?.intent as? INSendMessageIntent` must still be read, and the silent-return path must be replaced by `dismissWithError()` rather than removed.

| Hazard in native source | Pin | Why the negative form is required |
| -- | -- | -- |
| `inputItems[0]` force-subscript | `isNot(contains('inputItems[0]'))` | Crashes the extension on an empty or late items array |
| `extensionContext!` force-unwrap | `isNot(contains('extensionContext!'))` | The error path itself becomes a second crash |
| Non-optional `getNewFileUrl` | optional signature present, non-optional absent | `containerURL` is nil without a team-prefixed App Group id |
| `components(separatedBy: "=")[1]` | `isNot(...)` plus `contains('components.count > 1')` | Any parameter without `=` traps |
| Inline default `OpenConfiguration()` | `isNot(contains(...))` | Reintroduces the cross-app confirmation prompt |
| Silent `return` on empty items | body contains `dismissWithError()` / `completeRequest` | The share sheet stays on screen forever |

Sources: [extension_intent_guard_test.dart](test/extension_intent_guard_test.dart#L1-L9), [extension_intent_guard_test.dart](test/extension_intent_guard_test.dart#L90-L163), [macos_file_url_shadowing_test.dart](test/macos_file_url_shadowing_test.dart#L90-L125), [macos_open_prompt_test.dart](test/macos_open_prompt_test.dart#L30-L46)

## Key-Set Parity: Nine Keys, Three Languages, Two Directions

Payload drift is handled by a pair of tests whose **directions are intentionally asymmetric**, and understanding that asymmetry is the difference between reading the suite and understanding it. On the Dart side, `U21` asserts the wire map's key set is *exactly* the nine names, with nulls preserved, for both a fully populated and a minimal `SharedMedia`. On the native side, `U41` iterates those same nine names and asserts each appears in the Java `toMapResult.put("<key>"` form and in the `"<key>":` form in both Swift `toDictionary()` implementations. The Dart side is a closed-set assertion; the native side is an open-set assertion.

That combination is deliberate. A key **missing** natively is the dangerous case — the Dart decoder reads by name, so the field arrives `null` and the app loses a subject or a sender identifier with no error. A key **added** natively is harmless, because nothing on the Dart side enumerates the native map. Pinning both directions would therefore buy nothing and would fail on any legitimate native-only addition. The table below states the contract in the form useful when extending the payload.

| Direction | Assertion | Detects | Tolerates |
| -- | -- | -- | -- |
| Dart → wire | exactly nine keys, nulls preserved | An added or dropped Dart field | Nothing; the set is closed |
| Native → Dart | each of the nine keys present in each native emitter | A renamed or dropped native field | Extra native-only keys |

Sources: [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L98-L135), [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L845-L897), [Messages.java](android/src/main/java/dev/zuraffa/zuraffa_intents/Messages.java#L215-L223), [SharedModels.swift](ios/zuraffa_intents/Sources/zuraffa_intents_models/SharedModels.swift#L103-L112), [SharedModels.swift](macos/zuraffa_intents/Sources/zuraffa_intents_models/SharedModels.swift#L93-L105)

## Single-Sourcing the Literals, Then Pinning Them Twice

The wire module declares each channel name once as a top-level constant and states the policy in its own library doc: *wire identifiers are single-sourced here on purpose: the natives carry the same literals, and drift is a failing test, not a code review*. The generated TDD subjects do not copy the strings — `subject_a7()` and `subject_u10()` return the production constants `kSharedMediaStreamChannel`, `kGetInitialSharedMediaChannel`, `kRecordSentMessageChannel`, and `kResetInitialSharedMediaChannel` directly. This matters because it removes an entire drift surface: there is no second Dart-side copy of the literal that could disagree with the first.

The same invariant is then pinned by **two independent test paths**. The spec-level suite (`U38`, `U39`) reads the Dart wire module and the native files and compares literals. The generated acceptance test `A7` obtains the literals through the subject indirection and scans the same native carriers, and `U10` covers the rebrand and declaration clauses. The redundancy is not accidental duplication: the two paths have different subjects, different failure surfaces, and different maintenance owners, so deleting or breaking one file does not remove the gate. The module interaction below shows the two paths converging on the same native files.

```mermaid
flowchart LR
    K["kSharedMediaStreamChannel<br/>+ 3 pigeon constants"] --> S["a7_subject / u10_subject"]
    K --> D["share_intents_wire.dart"]
    S --> A7["A7 test"]
    S --> U10["U10 test"]
    D --> U38["U38 / U39"]
    A7 --> F["native carriers:<br/>Kotlin plugin, Messages.java,<br/>iOS+macOS Plugin.swift,<br/>iOS+macOS Api.swift"]
    U10 --> F
    U38 --> F
```

Sources: [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L1-L8), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L19-L39), [a7_subject.dart](lib/tdd/002-publishable-plugin/a7_subject.dart#L10-L16), [u10_subject.dart](lib/tdd/002-publishable-plugin/u10_subject.dart#L10-L16), [a7_test.dart](test/tdd/002-publishable-plugin/a7_test.dart#L29-L62)

## Negative Controls: The Anti-Decorative Rule

A pin that has never been observed failing is not a gate; it is a comment with an `expect` around it. The project's answer is the **negative control**, recorded as a ritual in each bug's test report: restore the pre-fix native file over the fixed one, run the guard, confirm the expected assertions fail, then restore the fixed file and confirm the tree is byte-identical. The macOS open-prompt report is explicit that all three assertions fail on the reverted hunk — not one — *so the guard is a real gate and not a test that passes vacuously against the bug*. The `U42` report is equally concrete: on the parent commit the guard reports `Expected: a value greater than or equal to <0> / Actual: <-1>`, because `indexOf('@objc(handleOpenURLs:)')` found nothing.

The loop below is the discipline in full. Its terminal condition is not "tests pass" but "tests pass **and** the revert was byte-identical", which is what makes the evidence chain auditable rather than anecdotal.

```mermaid
flowchart LR
    A["Guard green on fixed tree"] --> B["Restore pre-fix native file"]
    B --> C["Run guard: expected N failures"]
    C --> D{"All targeted<br/>assertions red?"}
    D -- "no" --> E["Pin is decorative —<br/>rewrite the assertion"]
    E --> A
    D -- "yes" --> F["Revert native file<br/>byte-for-byte"]
    F --> G["git diff empty?<br/>guard green again"]
    G --> H["Record red/green in<br/>.specify/bugs/<slug>/test.md"]
```

| Guard | Negative control evidence | Green after restore |
| -- | -- | -- |
| `macos_open_prompt_test.dart` | Reverted hunk → all 3 assertions fail | `+3: All tests passed!` |
| `U42` selector pin | Parent commit → `Actual: <-1>` | `+23: All tests passed!` |
| `macos_file_url_shadowing_test.dart` | `master` → `+1 -4` (branch order still URL-first) | `+5: All tests passed!` |

Sources: [macos-open-prompt-suppression/test.md](.specify/bugs/macos-open-prompt-suppression/test.md#L22-L30), [macos-open-prompt-suppression/test.md](.specify/bugs/macos-open-prompt-suppression/test.md#L40-L56), [macos-open-url-receive/test.md](.specify/bugs/macos-open-url-receive/test.md#L10-L29), [macos-file-url-shadowing/test.md](.specify/bugs/macos-file-url-shadowing/test.md#L10-L22)

## Mutation Evidence for the Consistency Contract

The negative control proves a pin bites on the *historical* bug. Mutation testing proves it bites on *arbitrary* drift, and the spec-002 mutant run contains a dedicated row group for exactly this page's subject. Three mutants target the cross-language contract: the Dart event channel literal is mutated to `…/sharedMediaStreamX` and killed by `U38`; a pigeon literal is mutated to `…getInitialSharedMediaX` and killed by `U39`; and — most tellingly — the **Kotlin** subject is mutated so the rebrand is reverted and a `zikzak` literal is reintroduced, killed by `U40`. The run reports 21/21 killed, 0 survived, and its notes state the conclusion in the same terms this page uses: *Dart/native channel drift is killed by the suite, not by code review*, and the Kotlin mutant proves *the consistency suite reads the real native files*.

| Mutant | Subject mutated | Target | Verdict |
| -- | -- | -- | -- |
| U38 | Dart wire module | `U38` | KILLED |
| U39 | Dart wire module | `U39` | KILLED |
| U40 | Android Kotlin plugin | `U40` | KILLED |

Sources: [mutant-run.md](specs/002-publishable-plugin/tdd/mutant-run.md#L35-L48), [spec.md](specs/002-publishable-plugin/spec.md#L250-L259)

## Guards That Guard Themselves

Two smaller properties keep the apparatus from decaying into vacuity, and both are worth copying into any similar suite. First, **corpus-existence assertions**: `U10` asserts `expect(nativeFiles, isNotEmpty)` before iterating, because a loop over an empty directory would otherwise pass while asserting nothing; the file-slice helpers assert their needles were found with a named reason, so a rename fails loudly instead of producing an index of `-1` that orders before everything. Second, **slice-escape assertions**: `U42` slices the hook body and then asserts the slice does not contain `func application(`, which detects the case where the body boundary was computed wrongly and the assertions ran against a neighbouring function.

The remaining honest limit is the one the reports state themselves: none of this proves the runtime hand-off. The macOS open-prompt report is blunt that *the prompt is not observed disappearing* and that runtime confirmation is the acceptance criterion of the issue, deferred to a host `.appex` rebuild; the open-URL report concedes there is *no end-to-end macOS hand-off* and that what is proven is the selector mechanism, checked at runtime rather than by reading a header. The textual pin is a **proxy with a known and documented gap**, and its value comes from the gap being written down next to the assertion rather than discovered in production.

| Accepted limitation | Consequence | Where it is recorded |
| -- | -- | -- |
| No Swift/Kotlin compilation in CI | A pin can pass on code that does not compile | Spec "Out of scope"; bug reports' honest-limits sections |
| Textual pins break on reformatting | A legitimate rename requires updating the pin | By design — the pin is the change detector |
| No end-to-end hand-off proof | Runtime delivery is unverified from this repo | `macos-open-url-receive/test.md` |
| Whole-file `contains` is weaker than an AST | Mitigated by scoping helpers and adjacency needles | Assertion ladder in this page |

Sources: [u10_test.dart](test/tdd/002-publishable-plugin/u10_test.dart#L21-L36), [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L951-L959), [macos-open-prompt-suppression/test.md](.specify/bugs/macos-open-prompt-suppression/test.md#L86-L97), [macos-open-url-receive/test.md](.specify/bugs/macos-open-url-receive/test.md#L86-L96)

## Where to Go Next

To understand the seam these guards protect at the design level, read [Two Seams, One Facade: Port/Adapter Architecture Explained](10-two-seams-one-facade-port-adapter-architecture-explained) and [Layer Map: Domain, Data, and Platform Responsibilities](12-layer-map-domain-data-and-platform-responsibilities). For the payload vocabulary whose order and key set are pinned here, see [Attachment Type Declaration Order as Wire Vocabulary](14-attachment-type-declaration-order-as-wire-vocabulary) and [Channel Names, Nine-Key Wire Maps, and the Type-Tagged Codec](16-channel-names-nine-key-wire-maps-and-the-type-tagged-codec). The native carriers under the pins are documented in [Android Kotlin Plugin and Dynamic Shortcut Donation](23-android-kotlin-plugin-and-dynamic-shortcut-donation) and [iOS and macOS Swift Plugins, URL Schemes, and Intent Donation](24-ios-and-macos-swift-plugins-url-schemes-and-intent-donation). For the methodology that makes a pin's red phase admissible evidence, see [Spec-Driven TDD: Specs, Tasks, and the Evidence Chain](26-spec-driven-tdd-specs-tasks-and-the-evidence-chain) and [Mutation Testing and the Zero-Survived Standard](27-mutation-testing-and-the-zero-survived-standard); for the adjacent guard that protects the checkout rather than the wire, see [Path-Dependency Guard and Fleet Mono-Version Alignment](28-path-dependency-guard-and-fleet-mono-version-alignment); and for reproducing the whole gate on a laptop, see [Local Verification and CI Parity with scripts/local_ci.sh](9-local-verification-and-ci-parity-with-scripts-local_ci-sh).