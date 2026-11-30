This page explains the quality system that governs every behavioral change in `zuraffa_intents`: how a `spec.md` becomes a numbered behavior list, how each behavior is driven through red → green → refactor by a deterministic engine, and how every step leaves behind a hash-linked artifact that an auditor can re-verify from cold context. The scope is the **mechanism** — the grammar, the loop, the generated test/subject pairs, the receipt and ledger formats, and the audit gate. Mutation mechanics belong to [Mutation Testing and the Zero-Survived Standard](27-mutation-testing-and-the-zero-survived-standard); CI parity belongs to [Local Verification and CI Parity with scripts/local_ci.sh](9-local-verification-and-ci-parity-with-scripts-local-ci-sh).

The system rests on one premise, stated in the loop playbook and enforced everywhere else: **a green suite is not evidence**. A test written after the code, or one that passes the moment it is written, proves nothing. So the loop records the failure *before* the fix, and the audit re-checks that record against three independent sources that can disagree with each other.

Sources: [tdd-loop-playbook.md](.specify/extensions/tdd/templates/tdd-loop-playbook.md#L1-L17), [tdd-test-quality-rubric.md](.specify/extensions/tdd/templates/tdd-test-quality-rubric.md#L1-L12)

## Two Artifacts, Two Jobs: the Plan and the Proof

The feature directory carries a `tdd/` subtree whose two Markdown files are deliberately separate. The **test list** is the plan — every behavior the feature must exhibit, traced to the criterion it serves — and it is rewritten as understanding evolves. The **cycle log** is the evidence — what actually failed, what made it pass, what was refactored — and it is append only. The template's own summary is the sharpest statement of the design: *a list without a log is a wish, and a log without a list is a diary.*

```mermaid
graph TD
    SPEC["spec.md<br/>acceptance scenarios + FRs + Layer Contracts + Lanes"]
    TRACE["tdd/traceability.md<br/>statement to behavior, spec-hash"]
    ENG["tdd/04-ENGINE.md<br/>CORE lane plan"]
    SKIN["tdd/04-SKIN.md<br/>SKIN lane plan"]
    CONTRACT["tdd/04-CONTRACT.md<br/>engine/skin seam"]
    LIST["tdd/test-list.md<br/>meta-index by lane"]
    TASKS["tasks.md<br/>test task before impl task"]
    TESTS["test/tdd/FEATURE/ID_test.dart"]
    SUBJ["lib/tdd/FEATURE/ID_subject.dart"]
    LOG["tdd/cycle-log.md<br/>append only, hash chained"]
    STATE["tdd/run-state.json + artifacts.json"]
    VERIF["tdd/verification.md<br/>gate verdict"]

    SPEC --> TRACE
    SPEC --> ENG
    SPEC --> SKIN
    ENG --> CONTRACT
    SKIN --> CONTRACT
    ENG --> LIST
    SKIN --> LIST
    LIST --> TASKS
    LIST --> TESTS
    LIST --> SUBJ
    TESTS --> LOG
    SUBJ --> LOG
    LOG --> STATE
    STATE --> VERIF
    TRACE --> VERIF
```

In this repository the split is visible in the file inventory: `specs/001-intents-port/` holds `spec.md`, `tasks.md`, and a `tdd/` directory of eighteen files, of which only two are prose narratives and the rest are machine-readable state.

Sources: [tdd-test-list-template.md](.specify/extensions/tdd/templates/tdd-test-list-template.md#L1-L25), [tdd-test-list-template.md](.specify/extensions/tdd/templates/tdd-test-list-template.md#L161-L171)

## From Spec Grammar to Behavior IDs

Derivation is not left to an LLM's discretion. The `speckit.tdd.plan` command first checks whether the project is zuraffa-wired (`zfa --version` plus a `.zfa.json` presence test) and, when it is, dispatches to `zfa tdd plan` — the deterministic engine. The command's own rule is blunt: *the LLM never re-derives what zfa already derives*, and the fallback path is explicitly forbidden when zfa is available. Exit codes are a contract in their own right: `1` means derivation stopped honestly at a gap and must be reported verbatim rather than papered over, `2` is a spec grammar error, `3` is template-version drift.

The spec grammar that feeds this is `zuraffa-1.0`. In `001-intents-port/spec.md` the header declares the template version, and the body supplies four machine-consumable sections: **User Scenarios & Testing** with `**Type**: acceptance` markers on each scenario, **Functional Requirements** with `traces:` lines naming the owning symbol, **Layer Contracts** listing every signature per layer, and **Lanes** declaring which behaviors may touch Flutter. Those four sections are exactly what the routing engine reads.

| Spec section | Consumed as | 001 example |
| --- | --- | --- |
| Acceptance scenario + `**Type**: acceptance` | outer-loop behavior `A<n>` | AC-1 → `A1` |
| Functional requirement + `traces:` | inner-loop behavior `U<n>` | FR-001 → `U1` |
| Layer Contracts signature rows | routing evidence for unit lane | `ShareIntentPort` → `U6`–`U8` |
| Key Entities table | entity-pipeline routing | `SharedMedia` → `U4`, `U5` |
| Lanes block | engine/skin split, `flutter_allowed` | `CORE`, `flutter_allowed: false` |

`traceability.md` is the coverage proof that every requirement statement reaches a behavior. Its frontmatter records the counts (`statements: 17`, `automated: 17`, `manual: 0`, `open-gaps: 0`) and a `spec-hash`; the verify step re-checks that hash, so a spec edited after planning is drift and requires a re-plan. The table below it is the mechanical mapping — AC-1 through AC-8 to A1–A8, FR-001 through FR-009 to U1–U9 — with the spec line number for each statement.

Sources: [spec.md](specs/001-intents-port/spec.md#L1-L18), [spec.md](specs/001-intents-port/spec.md#L41-L54), [spec.md](specs/001-intents-port/spec.md#L242-L249), [traceability.md](specs/001-intents-port/tdd/traceability.md#L1-L33), [speckit.tdd.plan.md](.specify/extensions/tdd/commands/speckit.tdd.plan.md#L17-L53)

## The Loop: One Behavior, Red Before Green

`speckit.tdd.run` follows the same delegation rule: detect the engine, resolve the feature, then `zfa tdd run "$FEATURE_SLUG" --timeout 25`. The LLM's role narrows to two things — fixing code when zfa stops at an honest red, and handling escape hatches — with the explicit instruction to *re-dispatch, never continue by hand past a gate*.

```mermaid
flowchart TD
    START["next PENDING behavior"] --> GEN["zfa tdd gen ID<br/>test + subject stub"]
    GEN --> RED["zfa tdd verify-red ID"]
    RED --> CLS{"classification"}
    CLS -->|assertionFailure| MAKE["zfa tdd make ID<br/>smallest change"]
    CLS -->|compile-error| FIXT["fix test mechanics<br/>assertions unchanged"]
    CLS -->|runner-error| STOP["honest stop<br/>report, fix profile"]
    FIXT --> RED
    STOP --> RED
    MAKE --> GREEN["targeted run exit 0"]
    GREEN --> REFACTOR["zfa tdd refactor<br/>build + format + fix, re-proof"]
    REFACTOR --> TICK["tick tasks.md, mark done"]
    TICK -->|more behaviors| START
    TICK -->|none left| VERIFY["zfa tdd verify"]
```

The per-behavior step is deliberately small. The playbook's granularity rule is that a cycle completes in minutes; a red that has been red longer than that means the step was too big and should be split. The refactor step is fenced: refactoring happens only on green, and *if a refactor needs a test changed to stay green, it is not a refactor* — it is a behavior change requiring its own list item and its own red.

The honest-stop taxonomy in `speckit.tdd.run` is the operational heart of the loop, because each stop has exactly one sanctioned response.

| Stop | Meaning | Sanctioned response |
| --- | --- | --- |
| `verify-red` / `compile-error` | generated test does not compile | fix escaping/imports, never the assertions, then resume |
| `make` / `generation-error` | generator cannot express the subject | implement the minimal change that satisfies the certified red |
| `make` / `not-certified-red` | the red was not proven | inspect cycle log, fix, resume |
| `refactor` / `not-green` | suite went red during refactor | inspect, fix, resume |
| exit `2` or `3` | grammar or contract drift | report verbatim; spec or template problem, not a loop problem |

Sources: [speckit.tdd.run.md](.specify/extensions/tdd/commands/speckit.tdd.run.md#L20-L76), [tdd-loop-playbook.md](.specify/extensions/tdd/templates/tdd-loop-playbook.md#L19-L47), [tdd-loop-playbook.md](.specify/extensions/tdd/templates/tdd-loop-playbook.md#L154-L186)

## The Generated Pair: How an Honest Red Is Manufactured

Each behavior owns two generated files, and the pairing is what makes the red trustworthy. `zfa tdd gen A1` emits a test that imports a subject which does not yet implement anything, so the first execution fails through an **assertion** rather than a load error, a skip, or an uncaught exception.

```dart
// test/tdd/001-intents-port/a1_test.dart
final Object? result = (() {
  try {
    subject.subject_a1();
    return null;
  } on UnimplementedError catch (error) {
    return error;
  }
})();
expect(result, isNot(isA<UnimplementedError>()));
```

The paired subject is a minimal *compilable* stub — it satisfies the language but not the behavior, which is precisely the condition the playbook calls a valid red: a deliberate "not implemented" signal from a stub the test drives. The acceptance subject intentionally references no entity, use case, or repository, so it stands alone and cannot accidentally pass by exercising real code.

| File | Header marker | Role in the chain |
| --- | --- | --- |
| `test/tdd/<feature>/<id>_test.dart` | `GENERATED TEST` | carries `behavior_id`, `source_criterion`, `kind`, `description` |
| `lib/tdd/<feature>/<id>_subject.dart` | `GENERATED STUB` | the unit under test; replaced by a hand step or hand delta when the generator cannot express it |

Two escape hatches exist for when the generator's stub shape is wrong, and both are recorded as first-class evidence rather than silent edits. A **hand step** rewrites the subject against the real surface — `u6_subject.dart` returns a live `InMemoryShareIntentAdapter`, annotated `Hand step (U6:hand)` — and a **hand delta** batches such rewrites under one receipt, as `tdd_hand-delta-001-intents-port.json` does for nine subjects and nine tests at once, each with its post-edit SHA-256.

Sources: [a1_test.dart](test/tdd/001-intents-port/a1_test.dart#L1-L34), [a1_subject.dart](lib/tdd/001-intents-port/a1_subject.dart#L1-L27), [u6_subject.dart](lib/tdd/001-intents-port/u6_subject.dart#L1-L19), [2026-09-09T19-00-00.000000Z-tdd_hand-delta-001-intents-port.json](.zfa/receipts/2026-09-09T19-00-00.000000Z-tdd_hand-delta-001-intents-port.json#L1-L30)

## Lanes: Engine, Skin, and the Contract Seam

A feature that mixes pure logic with platform work is split by lane, and the split is enforced at plan time rather than by convention. The engine lane is pure Dart with a `noFlutter` guard that rejects any behavior referencing Flutter; the skin lane allows it; the `BOTH` lane is the seam, asserted on both sides. `04-CONTRACT.md` is the boundary document, and `test-list.md` degrades to a meta-index that points at the lane plans.

| Feature | CORE | SKIN | Engine receipt | Skin receipt |
| --- | --- | --- | --- | --- |
| `001-intents-port` | A1–A8, U1–U9 (17) | none (0) | `complete`, 17/17 done | `complete`, 0 behaviors |
| `002-publishable-plugin` | U2 (1) | A1–A8, U1, U3–U10 (17) | — | — |

The lane split also carries a routing audit trail. `04-ENGINE.md` ends with a **Routing provenance** block recording, per behavior, what the decision consulted — `route: A1 -> acceptance lane [declared: type marker, spec line 46]` versus `route: U1 -> unit lane (entity pipeline: SharedAttachmentType) [declared: contract row: SharedAttachmentType, spec line 238]`. The 002 skin plan shows the negative case working as designed: five behaviors are marked `refused` with a `danglingReference` reason, for example `U5` tracing to a signature the contract row does not declare.

Sources: [04-CONTRACT.md](specs/001-intents-port/tdd/04-CONTRACT.md#L1-L25), [test-list.md](specs/001-intents-port/tdd/test-list.md#L1-L15), [04-ENGINE.md](specs/001-intents-port/tdd/04-ENGINE.md#L62-L95), [04-SKIN.md](specs/002-publishable-plugin/tdd/04-SKIN.md#L36-L57), [04-engine-receipt.json](specs/001-intents-port/tdd/04-engine-receipt.json#L1-L35)

## The Evidence Chain: Hash-Linked, Append-Only, Replayable

The chain has four tiers, each answering a question the tier below cannot. The **cycle log** is the human-readable narrative, and every entry closes with a `prev-hash` / `hash` pair, so the file is a tamper-evident sequence — entry *n* binds to entry *n−1*, and the first entry's `prev-hash` is `genesis`. The **journal** is the machine-readable equivalent, one object per cycle with `cycle` (`engine` / `skin` / `meta`), `phase` (`drive` / `aggregate` / `prove`), `gate_state`, `violations`, `stopped_at`, per-behavior `counts`, and a `fingerprints` map of subject and test hashes. The **receipts** in `.zfa/receipts/` are `proof.v1` documents named `<ISO-timestamp>-<command>-<target>.json`, each pinning the generator version and a full snapshot plus SHA-256 of every file it touched. The **ledgers** record provenance and side effects.

```mermaid
graph LR
    LOG["cycle-log.md<br/>prev-hash / hash chain"]
    JOURNAL["journal.json<br/>cycle, phase, gate_state"]
    RECEIPT[".zfa/receipts/*.json<br/>proof.v1 + snapshots"]
    PROV["provenance-ledger.json<br/>adapter: gen or hand"]
    PASS["pass-registry.json<br/>formatter side effects"]
    ART["artifacts.json<br/>test/subject ownership"]
    VERIF["verification.md<br/>gate + spec_hash"]

    LOG --> JOURNAL
    JOURNAL --> RECEIPT
    RECEIPT --> PROV
    RECEIPT --> PASS
    RECEIPT --> ART
    PROV --> VERIF
    ART --> VERIF
    LOG --> VERIF
```

| Artifact | Format | Question it answers |
| --- | --- | --- |
| `tdd/cycle-log.md` | Markdown, hash-chained | what failed, with what command and output |
| `tdd/journal.json` | JSON, `schema: 1` | what the engine did, cycle by cycle, and where it stopped |
| `.zfa/receipts/*.json` | JSON, `schema: proof.v1` | which files changed, and their exact bytes at that moment |
| `tdd/provenance-ledger.json` | JSON, `realize-ledger.v1` | was this file generated or hand-written |
| `tdd/pass-registry.json` | JSON | what `dart format` / `dart fix --apply` touched, and when |
| `tdd/artifacts.json` | JSON | which test and subject belong to which behavior and criterion |
| `tdd/run-state.json` | JSON | current state per behavior (`done`, `dropped`) |
| `tdd/run-baseline.json` | JSON | suite state before the run, with failing test ids |
| `tdd/verification.md` | Markdown | the final gate verdict, bound to hashes |

The chain also records its own failures, which is what makes it credible. The first journal entry for `001-intents-port` is `result: runner-error`, `stopped_at: A1:verify-red`, with the violation `step_error=A1:verify-red outcome=runner-error exit=1` — the runner reported `runner exit: -1` and the engine wrote *no evidence* rather than a false red. Subsequent stops at `U1:make`, `U2:make`, and `U6:hand` are preserved in the same journal, followed by six `complete` cycles. The final engine entry closes with `done: 17`, `stopped_at: null`, and a fingerprint for every behavior.

Sources: [cycle-log.md](specs/001-intents-port/tdd/cycle-log.md#L145-L182), [journal.json](specs/001-intents-port/tdd/journal.json#L1-L83), [journal.json](specs/001-intents-port/tdd/journal.json#L295-L339), [2026-09-09T18-21-33.572822Z-tdd_verify-red-A1.json](.zfa/receipts/2026-09-09T18-21-33.572822Z-tdd_verify-red-A1.json#L1-L23), [provenance-ledger.json](specs/001-intents-port/tdd/provenance-ledger.json#L1-L20), [pass-registry.json](specs/001-intents-port/tdd/pass-registry.json#L1-L1)

## The Audit Gate: What `verification.md` Actually Certifies

`speckit.tdd.verify` dispatches to `zfa tdd verify --feature "$FEATURE_SLUG"` and then interprets a gate verdict. The gate fails closed: `preflight_red` refuses to audit a red suite, a surviving mutant exits `1` and appends one remediation task per survivor to `tasks.md`, and the remediation loop is capped at three passes. The rubric behind it enumerates five questions in order — did the tests come first, do they assert behavior, would they catch a bug, is every requirement covered, are they worth keeping — and grades from three independent sources whose disagreement is itself a finding: the cycle log (self-reported), git history (order of actual change), and the files as they stand (what is asserted today).

For `001-intents-port` the gate reads `pass`, with 44 mutants killed, 0 survived, 0 timed out, `mutation_score: 1.0000`, and `restoration_verified: true` across 17 subject files. The **Evidence binding** block is the part that makes the verdict non-transferable: it pins the `spec_hash` and a SHA-256 for every subject file, so the audit certifies *this* spec against *these* bytes. Change either and the binding no longer holds.

| Gate field | 001 value | 002 value |
| --- | --- | --- |
| `gate` | `pass` | `pass` |
| killed / survived / timed_out | 44 / 0 / 0 | 7 / 0 / 0 |
| `mutation_score` | 1.0000 | 1.0000 |
| restoration scope count | 17 | 18 |
| behaviors in scope | 17 | 18 |

Two limits of the current chain are visible in the artifacts themselves and worth knowing before you trust a green verdict. First, the **behavior-kind** classification is empty for every behavior in both features — `presence: 0`, `absence: 0`, `route-outcome: 0` — each annotated `not traced: no scenario-assertions header`, meaning the tests do not carry the header the classifier looks for. Second, in `002-publishable-plugin` the skin plan marks five behaviors `refused` for dangling references while `test-list.md` still lists them as SKIN behaviors and `verification.md` reports a pass; the plan and the meta-index disagree. Neither is a silent failure — both are printed in committed artifacts — but both mean the coverage claim is narrower than the file count suggests.

Sources: [speckit.tdd.verify.md](.specify/extensions/tdd/commands/speckit.tdd.verify.md#L31-L67), [tdd-test-quality-rubric.md](.specify/extensions/tdd/templates/tdd-test-quality-rubric.md#L31-L45), [tdd-test-quality-rubric.md](.specify/extensions/tdd/templates/tdd-test-quality-rubric.md#L189-L200), [verification.md](specs/001-intents-port/tdd/verification.md#L1-L59), [verification.md](specs/001-intents-port/tdd/verification.md#L114-L133), [verification.md](specs/002-publishable-plugin/tdd/verification.md#L1-L42)

## Reading This Repository's Three Features as a Maturity Gradient

The three feature directories are not three instances of the same process; they are three stages of it, and reading them in order shows what the chain looks like before, during, and after deterministic delegation.

| Feature | `spec.md` | `tasks.md` | `tdd/` | Evidence generation |
| --- | --- | --- | --- | --- |
| `001-intents-port` | 9 FRs, 8 ACs, lanes | all ticked, commit `dae9003` baseline | 18 files, gate `pass` | hand-written 19-behavior suite, then zfa 17-behavior suite |
| `002-publishable-plugin` | 10 FRs, 8 ACs, lanes | baseline ticked, RED/GREEN open | 18 files, gate `pass` | zfa, CORE/SKIN split |
| `003-outbound-send-port` | 6 FRs | setup + spec + red + green ticked | **absent** | pre-zfa hand-written suite `S1–S17` |

`001` is the only feature that carries **two evidence generations**. The original greenfield run wrote one 19-behavior suite (`test/intents_suite_test.dart`) whose honest red was a compile failure against an absent API — the cycle log records the first errors verbatim (`Type 'ShareIntentPort' not found.`) and the interpretation that *the compiler is the oracle; no test ran green against an unimplemented contract*. It then proved all 19 behaviors with deliberate mutants, 19/19 KILLED. The zfa generation that followed re-derived the same contract as 17 behaviors (A1–A8, U1–U9), one test and one subject per behavior, with per-cycle receipts. Both are committed; the older `mutant-run.md` and the newer `verification.md` coexist rather than one overwriting the other.

`003` is the instructive absence: it has a spec and a fully ticked task list including an observed red with the compiler errors quoted inline, but no `tdd/` directory at all — it predates the lane-split, per-behavior pipeline. Its tasks still follow the red→green ordering the discipline requires, which is why the ordering rule and the tooling are separable concerns.

Sources: [tasks.md](specs/001-intents-port/tasks.md#L1-L64), [cycle-log.md](specs/001-intents-port/tdd/cycle-log.md#L1-L48), [mutant-run.md](specs/001-intents-port/tdd/mutant-run.md#L1-L33), [tasks.md](specs/002-publishable-plugin/tasks.md#L1-L41), [tasks.md](specs/003-outbound-send-port/tasks.md#L1-L40)

## Wiring: How the Loop Is Invoked

The loop is not a suggestion in this repo. `.specify/extensions.yml` installs the `tdd` extension and binds `speckit.tdd.run` as a **non-optional** `before_implement` hook — the extension's own comment explains why: spec-kit only waits for a hook whose `optional` flag is false, and an optional pre-hook would print its offer while `/speckit.implement` writes the whole feature in the same run, which is the exact failure the hook exists to prevent. `speckit.tdd.plan` hangs off `after_tasks` and `speckit.tdd.verify` off `after_implement`, both optional.

Commands are never guessed. `.specify/memory/tdd-profile.md` is the single source of the runner (`flutter test`), the single-test form (`flutter test {file} --plain-name "{name}"`), the suite form, coverage, and a machine-readable `Keys` block — and spec-002's conversion from pure Dart to a Flutter plugin changed exactly one property of the loop, the runner, leaving every other property intact.

| Hook | Command | Optional | Effect |
| --- | --- | --- | --- |
| `after_tasks` | `speckit.tdd.plan` | yes | derive `tdd/test-list.md`, order `tasks.md` |
| `before_implement` | `speckit.tdd.run` | **no** | drive every behavior red→green before any implementation |
| `after_implement` | `speckit.tdd.verify` | yes | write `tdd/verification.md` with the gate verdict |

Sources: [extensions.yml](.specify/extensions.yml#L1-L49), [extension.yml](.specify/extensions/tdd/extension.yml#L35-L54), [tdd-profile.md](.specify/memory/tdd-profile.md#L1-L34)

## Where to Go Next

The evidence chain described here is the input to the audit that grades test *strength* rather than test *existence* — read [Mutation Testing and the Zero-Survived Standard](27-mutation-testing-and-the-zero-survived-standard) for how a surviving mutant is triaged and why the standard is zero. For the guard that keeps the suite honest about repository hygiene, see [Path-Dependency Guard and Fleet Mono-Version Alignment](28-path-dependency-guard-and-fleet-mono-version-alignment). To see the release gate that consumes a `pass` verdict, continue to [Platform Support Matrix and Publish Readiness Checklist](29-platform-support-matrix-and-publish-readiness-checklist). If you are new to the package rather than to its process, start instead at [Overview: The Inter-App Share Seam for the Zuraffa Ecosystem](1-overview-the-inter-app-share-seam-for-the-zuraffa-ecosystem) and work forward through the architecture pages.