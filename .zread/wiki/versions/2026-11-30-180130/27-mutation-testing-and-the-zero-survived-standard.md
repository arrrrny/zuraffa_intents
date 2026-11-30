This page documents the second half of the repository's quality system: the mechanical proof that the test suite would actually *catch* a defect, rather than merely executing the lines around it. Where [Spec-Driven TDD: Specs, Tasks, and the Evidence Chain](26-spec-driven-tdd-specs-tasks-and-the-evidence-chain) explains how red and green evidence is produced, mutation testing explains how the **teeth** of that evidence are verified. The repository holds a single, non-negotiable threshold — **zero survived mutants** — and records the evidence for it in two independent instruments: hand-injected deliberate mutants over the production surface, and the `mutation_test` tool run over the generated per-behavior subjects.

Sources: [mutant-run.md](specs/002-publishable-plugin/tdd/mutant-run.md#L1-L13), [verification.md](specs/002-publishable-plugin/tdd/verification.md#L9-L13)

## The Question Mutation Testing Answers

Coverage reports whether a line ran. It cannot distinguish a test that asserts the observable outcome from a test that asserts nothing at all — a tautology, a vacuous guard, or an assertion that would still pass if the implementation were deleted. Mutation testing closes that gap by making a small, behavior-violating change to the implementation and requiring the suite to fail; the change is the **mutant**, and a mutant that survives is a specific bug the suite would ship. The project's quality rubric states the standard directly: the score is a number, but a survivor is a finding, and a survivor inside a behavior marked `DONE` is a `HIGH` finding because that test does not test what it claims.

Sources: [tdd-test-quality-rubric.md](.specify/extensions/tdd/templates/tdd-test-quality-rubric.md#L131-L148)

The repository runs two instruments against that question, and they cover different surfaces. The **deliberate-mutant matrix** is a hand-authored table of one mutant per behavior, injected into the real production files and reverted byte-for-byte; it is the instrument that reaches packaging metadata, generated JSON, and native source. The **tool run** is `dart run mutation_test`, driven by `zfa tdd verify`, scoped to the generated subject files under `lib/tdd/<feature>/`; it produces the machine-counted buckets (`killed`, `survived`, `timed_out`) and the `mutation_score` recorded in `verification.md`. Both must land on zero survivors before the gate reports `pass`.

Sources: [mutant-run.md](specs/001-intents-port/tdd/mutant-run.md#L25-L32), [verification.md](specs/001-intents-port/tdd/verification.md#L9-L13), [pubspec.yaml](pubspec.yaml#L40-L48)

```mermaid
graph LR
    subgraph Deliberate["Deliberate-mutant matrix (hand-authored)"]
        D1["one mutant per behavior"] --> D2["real production file"]
        D2 --> D3["targeted test must FAIL"]
        D3 --> D4["git checkout revert<br/>byte-verified"]
    end
    subgraph Tool["mutation_test run (zfa tdd verify)"]
        T1["generated subject files<br/>lib/tdd/&lt;feature&gt;/"] --> T2["killed / survived / timed_out"]
        T2 --> T3["mutation_score"]
    end
    D4 --> GATE{"survived == 0 ?"}
    T3 --> GATE
    GATE -->|yes| PASS["gate: pass"]
    GATE -->|no| FAIL["exit 1 → remediation tasks"]
```

## The Deliberate-Mutant Protocol

Every deliberate mutant follows the same four-phase protocol, and the protocol header is part of the artifact rather than an oral tradition: **baseline PASS → inject → targeted FAIL (KILLED) → `git checkout` revert, byte-verified**. The baseline must be green on the clean tree before injection, the injected anchor must be unique in its subject file, the revert must be byte-identical to the committed tree, and any survivor or any revert drift exits non-zero. The runner is a script in the agent workspace (`mutant_matrix_intents.py` for spec-001, `mutant_matrix_publishable.py` for spec-002), invoked per behavior through the profile's single-test command — `dart test test/intents_suite_test.dart --plain-name "<id>:"` for the pure-Dart spec, `flutter test test/platform_interface_suite_test.dart --plain-name "<id>:"` after the plugin conversion.

Sources: [mutant-run.md](specs/002-publishable-plugin/tdd/mutant-run.md#L1-L7), [mutant-run.md](specs/001-intents-port/tdd/mutant-run.md#L25-L32), [tdd-profile.md](.specify/memory/tdd-profile.md#L18-L33)

```mermaid
flowchart TD
    A["clean tree"] --> B["run baseline: targeted test must PASS"]
    B -->|red| X["abort: suite is not green"]
    B -->|green| C["inject mutant at a unique anchor"]
    C --> D["run the behavior's targeted test"]
    D -->|passes| S["SURVIVED → exit non-zero"]
    D -->|fails| E["git checkout -- &lt;subject&gt;"]
    E --> F{"revert byte-identical<br/>to committed tree?"}
    F -->|no| R["revert drift → exit non-zero"]
    F -->|yes| G["record row: baseline PASS / KILLED / revert PASS"]
```

The protocol's insistence on a *unique* anchor and a *byte-verified* revert is what makes the matrix trustworthy as evidence rather than anecdote: a mutant injected at an ambiguous anchor could be a no-op, and an unverified revert leaves the tree contaminated for every later row. The rubric generalizes the same discipline to projects without a mutation tool — break the implementation in one small way, confirm a test fails, restore exactly, and record which behaviors were sampled so the report does not read as exhaustive when it was not.

Sources: [tdd-test-quality-rubric.md](.specify/extensions/tdd/templates/tdd-test-quality-rubric.md#L152-L168), [tdd-stack-profile.md](.specify/extensions/tdd/templates/tdd-stack-profile.md#L243-L246)

## The Mutant Taxonomy

The two matrices together sample every architectural layer the package exposes, and the row descriptions are written as *semantic* mutations — "drops the key", "uses the legacy tag", "swallows the error" — rather than as line edits. That phrasing is what makes a survivor diagnosable: the row names the behavior that should have caught it.

| Layer | Representative mutants | Spec | Verdict |
| --- | --- | --- | --- |
| Entity vocabulary & equality | enum constant renamed `audio` → `sound`; `copyWith` ignores the new field; `==` drops a field check | 001 (U1–U3, U7–U8) | KILLED |
| Generated JSON fidelity | `toJson` emits a constant path; loses the null-aware `?subject` entry; constant `senderIdentifier` | 001 (U4–U6) | KILLED |
| In-memory adapter semantics | fabricates a default media for a fresh store; `storeInitial` stores null; reset self-assigns; prepend instead of append | 001 (U9–U13) | KILLED |
| Stream contract | `.broadcast()` degraded to single-subscription; per-access rebuild; `emit` double-fires | 001 (U14–U16) | KILLED |
| Facade delegation | service returns null without consulting the port; drops `serviceName`; returns `Stream.empty()` | 001 (U17–U19) | KILLED |
| Wire maps & codec | `path` key dropped; `subject` key omitted (nine-key invariant); legacy tag 130 instead of 129; nullability cast; `decodeFull` quirk removed | 002 (U20–U25) | KILLED |
| Pigeon reply envelopes | null result mapped to `SharedMedia()`; wire error replaced with `'swallowed'`; channel-error code drift; `_guard` swallows errors | 002 (U26–U30) | KILLED |
| Lifecycle & stream identity | reset sends a payload; quirk predicate forced true; stream memoization dropped | 002 (U31–U33) | KILLED |
| Composition root | `platform()` binds the in-memory adapter; root binds the adapter as the port | 002 (U34–U35) | KILLED |
| Packaging & cross-language | web `pluginClass` renamed; CHANGELOG version drift; event-channel literal drift; pigeon channel literal drift; Kotlin rebrand reverted | 002 (U36–U40) | KILLED |

Sources: [mutant-run.md](specs/001-intents-port/tdd/mutant-run.md#L3-L23), [mutant-run.md](specs/002-publishable-plugin/tdd/mutant-run.md#L15-L37)

Two rows deserve emphasis because they are the ones a review process reliably misses. **U23** mutates `recipientIdentifiers` to `cast<String>()`, which still compiles — `List<String?>` is assignable through the cast — and dies only at runtime on the null element; the matrix records this as "the honest nullability kill". **U40** mutates the ported Kotlin subject rather than the Dart side, reintroducing the legacy `zikzak` channel literal, proving the consistency suite reads the real native files instead of a Dart mirror; that cross-language contract is the subject of [Enforcing Dart–Native Consistency Against Silent Drift](25-enforcing-dart-native-consistency-against-silent-drift).

Sources: [mutant-run.md](specs/002-publishable-plugin/tdd/mutant-run.md#L43-L49)

## The Zero-Survived Gate

The tool-side gate is `zfa tdd verify`, dispatched from the spec-kit TDD extension when `.zfa.json` is present. It refuses to audit a red suite (`preflight_red`), runs `dart run mutation_test`, and writes `specs/<feature>/tdd/verification.md` with a gate verdict, the mutation buckets, restoration evidence, repro diagnostics, and a per-subject evidence binding. The verdict table is small and closed.

| Verdict | Exit | Meaning | Required response |
| --- | --- | --- | --- |
| `pass` | 0 | killed > 0, survived = 0, timed_out = 0, restoration verified | report counts and verification path |
| `preflight_red` | non-zero | the suite is red; there is nothing to audit | return to `/speckit.tdd.run` |
| mutation survived | 1 | at least one mutant survived — a test is weak | report the per-mutant table, append one remediation task per survivor |
| grammar / contract drift | 2 or 3 | the verify contract itself moved | report verbatim |

Sources: [speckit.tdd.verify.md](.specify/extensions/tdd/commands/speckit.tdd.verify.md#L37-L60)

The remediation loop is bounded on purpose: append one task per finding ("strengthen `<test>` to kill `<mutant>`"), drive them through the run loop as new behaviors, re-verify, and cap at three passes before reporting the verdict as-is. A survivor is never reclassified as an equivalent mutant to make the gate green — the rubric requires the judgment to be recorded *with* the survivor, not substituted for it.

Sources: [speckit.tdd.verify.md](.specify/extensions/tdd/commands/speckit.tdd.verify.md#L62-L67), [tdd-test-quality-rubric.md](.specify/extensions/tdd/templates/tdd-test-quality-rubric.md#L141-L150)

## Restoration and Evidence Binding

A mutation run mutates the tree, so the record must prove the tree came back. `verification.md` carries a dedicated restoration section: `restoration_verified: true`, a scope count (17 subjects for spec-001, 18 for spec-002), and an explicit note that the scope is **subjects only, never tests** — the audit may not repair itself by editing the assertions it is grading. Repro diagnostics name the exact command (`dart run mutation_test`), the exit code, the elapsed seconds, the report path under `.dart_tool/zfa/tdd-verify-report/`, and the per-behavior preflight scope that ran before the mutants (bug #924).

Sources: [verification.md](specs/002-publishable-plugin/tdd/verification.md#L63-L92), [verification.md](specs/001-intents-port/tdd/verification.md#L61-L89)

Evidence binding (bug #837) then pins the audit to the artifacts it judged: a `spec_hash` for the specification and one `subject_hash` per subject file. Because the subject hash is recorded, a later change to a subject invalidates the mutation evidence rather than silently re-scoping it — the same mechanism that produces `subject-drift` in the run loop when a certified subject is edited after its green evidence was captured.

Sources: [verification.md](specs/002-publishable-plugin/tdd/verification.md#L118-L138), [cycle-log.md](specs/002-publishable-plugin/tdd/cycle-log.md#L64-L66)

## Reading the Recorded Scores

Both features currently sit at the standard. The two instruments report different magnitudes because they sample different surfaces, and the table below is the honest reading of the record.

| Feature | Deliberate matrix | Tool: killed | survived | timed_out | score | elapsed |
| --- | --- | --- | --- | --- | --- | --- |
| `001-intents-port` | 19/19 KILLED | 44 | 0 | 0 | 1.0000 | 772 s |
| `002-publishable-plugin` | 21/21 KILLED | 7 | 0 | 0 | 1.0000 | 146 s |

Sources: [mutant-run.md](specs/001-intents-port/tdd/mutant-run.md#L25-L32), [verification.md](specs/001-intents-port/tdd/verification.md#L9-L13), [mutant-run.md](specs/002-publishable-plugin/tdd/mutant-run.md#L39-L41), [verification.md](specs/002-publishable-plugin/tdd/verification.md#L113-L116)

The asymmetry is structural, not a gap. Spec-002's tool run is smaller because most of its behaviors are packaging, wiring, and native-consistency assertions whose subjects are fixtures rather than branching logic; the deliberate matrix is what covers that surface, which is exactly why rows U36–U40 exist and why U40 mutates Kotlin. Conversely, spec-001's 44 tool kills reflect a larger generated-JSON and entity surface — the `zorphy`/`json_serializable` builders configured for `lib/src/**` and `test/**` are precisely the generated code the U4–U6 mutants target.

Sources: [build.yaml](build.yaml#L1-L20), [mutant-run.md](specs/002-publishable-plugin/tdd/mutant-run.md#L33-L41)

Determinism is enforced by the runner configuration rather than assumed: `dart_test.yaml` sets `concurrency: 4`, `timeout: 30s`, and `retry: 0`. A mutant kill that depends on a retry is not a kill, and a mutant that times out is bucketed separately from one that survives — the three buckets exist so that "no verdict" is never folded into "caught".

Sources: [dart_test.yaml](dart_test.yaml#L1-L9), [verification.md](specs/002-publishable-plugin/tdd/verification.md#L9-L13)

## What the Standard Does Not Cover

Three limits are explicit in the repository's own records, and stating them is part of the standard rather than a concession. First, **mutation is not in CI**: the workflow runs the path-dependency guard, `flutter analyze --fatal-infos`, `flutter test`, and a publish dry-run, with no mutation step, and `PUBLISH_READINESS.md` lists "Set up CI/CD to run tests + mutation testing" as a post-publish follow-up. The gate is therefore a local, feature-completion audit, not a per-commit one.

Sources: [test.yml](.github/workflows/test.yml#L37-L48), [PUBLISH_READINESS.md](PUBLISH_READINESS.md#L244-L246)

Second, **the local CI runner inherits that scope**: `scripts/local_ci.sh` executes the workflow's own steps rather than a second copy of them, so it reproduces the analyze/test/publish gate faithfully and mutation remains outside both. That is a deliberate parity property — the local run answers "is CI green?" and nothing more.

Sources: [local_ci.sh](scripts/local_ci.sh#L1-L12)

Third, **an unscoped score is not comparable to anything**, and equivalent mutants — changes with no observable effect — must be judged rather than reported raw. The rubric requires the score to be published with its scope and the tool's version, and the stack profile requires mutation runs to be scoped to changed files because a whole-repo run is a CI job, not a loop step. The recorded `1.0000` values are comparable across the two features only because both name their scope: generated subjects for the tool, the enumerated behavior set for the matrix.

Sources: [tdd-test-quality-rubric.md](.specify/extensions/tdd/templates/tdd-test-quality-rubric.md#L141-L150), [tdd-stack-profile.md](.specify/extensions/tdd/templates/tdd-stack-profile.md#L162-L163)

## Operating the Standard

For a contributor changing behavior, the loop is mechanical. Run the feature's gate, read the buckets, and treat a survivor as a test defect rather than a mutant artifact.

```mermaid
flowchart TD
    A["zfa tdd verify --feature &lt;slug&gt;"] --> B{"preflight green?"}
    B -->|no| C["fix the suite first"]
    B -->|yes| D["dart run mutation_test"]
    D --> E{"survived == 0<br/>and timed_out == 0?"}
    E -->|yes| F["gate pass → record verification.md"]
    E -->|no| G["read per-mutant table"]
    G --> H["append 'strengthen &lt;test&gt; to kill &lt;mutant&gt;'"]
    H --> I["drive via tdd run → re-verify (≤3 passes)"]
```

| Symptom | Diagnosis | Action |
| --- | --- | --- |
| `preflight_red` | the suite is already failing | fix the red suite; mutation cannot be audited on red |
| survivor inside a `DONE` behavior | the test does not assert the outcome it claims | strengthen the assertion, never the mutant's classification |
| `timed_out` bucket non-zero | the mutant hangs rather than failing | treat as unproven; the kill is not established |
| revert drift reported | the subject did not return to its committed bytes | restore with `git checkout --` and re-run the row |
| `subject-drift` on a later `make` | the certified subject shape changed after green evidence | re-certify with `tdd verify-red <id> --re-certify`, then re-make |
| score differs from a previous run | scope or tool version changed | publish scope and version alongside the score |

Sources: [speckit.tdd.verify.md](.specify/extensions/tdd/commands/speckit.tdd.verify.md#L41-L67), [cycle-log.md](specs/002-publishable-plugin/tdd/cycle-log.md#L73-L80)

One version note is worth carrying in the profile: `.specify/memory/tdd-profile.md` records the mutation tool as `^1.8.0`, while `pubspec.yaml` pins `mutation_test: ^1.8.1` after the 1.0.3 constraint-only refresh. The pin is authoritative; the profile line is a lagging transcription, and the score's comparability depends on the resolved version being recorded with it.

Sources: [tdd-profile.md](.specify/memory/tdd-profile.md#L10-L16), [pubspec.yaml](pubspec.yaml#L40-L48), [CHANGELOG.md](CHANGELOG.md#L71-L74)

## Where to Go Next

The mutation standard is the last mechanical link in a chain that begins with the specification. Read [Spec-Driven TDD: Specs, Tasks, and the Evidence Chain](26-spec-driven-tdd-specs-tasks-and-the-evidence-chain) for how red and green evidence is captured before any mutant is injected, then [Enforcing Dart–Native Consistency Against Silent Drift](25-enforcing-dart-native-consistency-against-silent-drift) for the consistency suite that kills the U38–U40 row group. For the parity boundary of the local gate, see [Local Verification and CI Parity with scripts/local_ci.sh](9-local-verification-and-ci-parity-with-scripts-local_ci-sh), and for the release-side checklist that still lists mutation in CI as a follow-up, see [Platform Support Matrix and Publish Readiness Checklist](29-platform-support-matrix-and-publish-readiness-checklist).