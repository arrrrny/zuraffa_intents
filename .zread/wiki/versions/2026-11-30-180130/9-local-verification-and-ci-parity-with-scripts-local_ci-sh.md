This page is about answering one question with evidence rather than hope: **"is CI green?"** In this repository the hosted answer is worthless — GitHub Actions is billing-blocked on the private repos, so every workflow run ends in roughly three seconds with **zero steps executed**, and the red check is noise rather than signal. `scripts/local_ci.sh` exists to make the question answerable on your own machine by running the *same* gate, and its central design decision is that it does not reimplement the gate: it parses `.github/workflows/*` at run time, selects the workflow that would run for the event you are simulating, and executes that workflow's jobs and steps in order. Edit the workflow and the local run changes with it, so there is no second copy to drift from.

Sources: [local_ci.sh](scripts/local_ci.sh#L1-L12), [AGENTS.md](AGENTS.md#L154-L160)

## The Parity Model in One Picture

Parity here is not "run the same commands." It is a layered claim, and the script is explicit about which layer it can and cannot honour. The **step set** is identical because it is read from the workflow file itself; the **expressions** are evaluated by a small local interpreter; the **platform** is admittedly different and is announced on startup rather than papered over. Everything the host cannot reproduce becomes a printed `SKIP`, a printed `note`, or an `advisory` — never a guessed value and never a silent pass.

```mermaid
flowchart TD
    A["./scripts/local_ci.sh"] --> B["pick_workflow(event)"]
    B --> C["parse YAML subset"]
    C --> D["expand strategy.matrix"]
    D --> E{"step type"}
    E -->|"run:"| F["expand ${{ }} + env chain"]
    E -->|"uses:"| G["toolchain assert / no-op note"]
    F --> H["bash -e -o pipefail -c"]
    H --> I{"exit code"}
    I -->|"0"| J["✓ ran"]
    I -->|"!= 0"| K{"all paths gitignored?"}
    K -->|"yes"| L["⚠ LOCAL ONLY"]
    K -->|"no"| M{"continue-on-error?"}
    M -->|"yes"| N["⚠ advisory"]
    M -->|"no"| O["✗ failed → exit 1"]
    G --> P["✓ checked / ⚠ advisory / SKIP"]
```

Sources: [local_ci.sh](scripts/local_ci.sh#L1984-L2015), [local_ci.sh](scripts/local_ci.sh#L1870-L1918), [local_ci.sh](scripts/local_ci.sh#L1374-L1410)

## The Gate This Repo Actually Has

There is exactly one workflow, `test.yml`, and it is small enough to hold in your head — which is precisely why local parity is tractable here. It triggers on `push` to `master`/`main` and on every `pull_request`, runs a two-entry `os` matrix with `fail-fast: false`, and executes six steps, one of which is Linux-only.

| # | Step | Kind | Local behaviour |
|---|---|---|---|
| 1 | `actions/checkout@v4` | `uses:` | Emulated: the repo *is* the workspace root; a `with: path:` is staged as a temporary symlink |
| 2 | `python3 scripts/check_path_deps.py` | `run:` | Executed verbatim |
| 3 | `subosito/flutter-action@v2` (`channel: stable`, `cache: true`) | `uses:` | Becomes a local `flutter --version` assertion; `stable` is a floating pin, so only presence is checked |
| 4 | `flutter pub get` | `run:` | Executed verbatim |
| 5 | `flutter analyze --fatal-infos` | `run:` | Executed verbatim |
| 6 | `flutter test` | `run:` | Executed verbatim |
| 7 | `flutter pub publish --dry-run` | `run:` | Executed on the `ubuntu-latest` combo only — `if: matrix.os == 'ubuntu-latest'` evaluates **false** for the macOS combo and true for the Linux one |

The matrix expands as a cross product, so a bare `./scripts/local_ci.sh` runs the whole job **twice**, once per OS label, and the `runs-on` value is only a label locally: an `ubuntu-`/`macos-` label runs on your host without comment, a `windows` label is skipped outright, and anything else prints a note that the host is being used anyway.

Sources: [test.yml](.github/workflows/test.yml#L1-L49), [local_ci.sh](scripts/local_ci.sh#L1064-L1093), [local_ci.sh](scripts/local_ci.sh#L1885-L1918)

## First Contact: `--list`, Then `--plan`

Start with the two flags that execute nothing. `--list` prints the repo root, every workflow file with its triggers and job ids, and marks unreadable YAML instead of guessing at it. `--plan` goes one level deeper: it walks the selected workflow, expands the matrix, evaluates every `if:`, and prints each step's resolved command with its working directory — then returns before `stream_command` is ever called, ending with `(plan only — nothing was executed)`.

```bash
./scripts/local_ci.sh --list
./scripts/local_ci.sh --plan
./scripts/local_ci.sh --plan --job test
```

`--plan` is the fastest way to learn what the gate is *about* to do to your tree, and the cheapest way to confirm that a workflow edit changed the local run at all. Both paths share the same code as the real run, so a step that would be skipped appears as `SKIP` in the plan too.

Sources: [local_ci.sh](scripts/local_ci.sh#L2074-L2094), [local_ci.sh](scripts/local_ci.sh#L1381-L1390), [local_ci.sh](scripts/local_ci.sh#L2044-L2046)

## Running the Gate

| Flag | Effect | Reaches the step's environment? |
|---|---|---|
| *(none)* | Every job, in dependency order, stopping at the first hard failure | — |
| `--job <id>` | One job by id; an unknown id exits 2 and lists the valid ones | — |
| `--event <name>` | Simulate a different trigger (default `pull_request`) | Sets `GITHUB_EVENT_NAME` |
| `--workflow <path>` | Pin the workflow file instead of auto-picking | — |
| `--keep-going` | Do not stop at the first failure; report all of them | — |
| `-v` / `--verbose` | Echo each resolved command before running it | — |
| `--strict` | Count a failure confined to gitignored/untracked paths as a real failure | — |
| `--allow-outside-clone` | Permit a `git clone` that would land on an existing sibling checkout | — |
| `-h` / `--help` | Print the embedded manual | — |

Exit status is the contract: `0` when every executed step passed, `1` otherwise, `2` for a usage or environment error such as a missing `.github/workflows`. The closing summary is a fixed-shape census — *ran, checked/pinned, targets verified, skipped, advisory, local-only, failed* — followed by the failure list, the local-only list, the advisory list, the skip list, and finally the secret accounting.

Sources: [local_ci.sh](scripts/local_ci.sh#L2032-L2066), [local_ci.sh](scripts/local_ci.sh#L57-L57), [local_ci.sh](scripts/local_ci.sh#L2154-L2158), [local_ci.sh](scripts/local_ci.sh#L1666-L1687)

## How Expressions Are Resolved, and What Is Refused

Every `${{ … }}` in a `run:` body, `env:` value, `working-directory`, or `if:` is expanded by a local interpreter with a `github` context synthesised from your actual checkout — `repository` from `origin`, `ref_name` from the current branch, `sha` from `HEAD`, `workspace` from the repo root. `runner.os` is reported as GitHub spells it (`macOS` on darwin, `Linux` elsewhere), so an `if: runner.os == 'macOS'` step behaves the way it would on a hosted macOS runner. Conditions support `success()`, `failure()`, `always()`, `!`, `&&`, `||`, and `==`/`!=`; anything outside that grammar returns "not modelled" and the step is **skipped with the reason printed**.

The refusal list is the honest core of the tool. `secrets.`, `inputs.`, `vars.`, `steps.`, `needs.`, `github.event.`, `github.token`, and `github.actor` have no local referent, so a step needing one is skipped rather than run against a fabricated value. `uses:` actions are never executed; `container:` jobs run on the host toolchain with a note; a non-`bash`/`sh` `shell:` is skipped; and a reusable-workflow job (`jobs.<id>.uses`) is skipped by name.

Sources: [local_ci.sh](scripts/local_ci.sh#L442-L457), [local_ci.sh](scripts/local_ci.sh#L370-L372), [local_ci.sh](scripts/local_ci.sh#L584-L620), [local_ci.sh](scripts/local_ci.sh#L1164-L1176), [local_ci.sh](scripts/local_ci.sh#L1211-L1219)

## Toolchain Steps Become Assertions

`subosito/flutter-action@v2` does not install anything locally; it is matched against a table of thirteen known setup actions and turned into a presence-and-version check on the tool already on your `PATH`. A missing tool is a **failure** ("this step would fail in CI too"); a floating pin such as `stable`, `beta`, `latest` is a **checked** pass; a concrete pin that disagrees with your local version is an **advisory**, because results may differ from CI but the repository is not at fault. `actions/checkout` is emulated, and cache/artifact/coverage actions are noted as no-ops.

The same philosophy governs `sudo apt-get install` steps, which cannot run on macOS: each package is looked up in a small equivalence table and probed locally (`libssl-dev` → `openssl`, `build-essential` → `cc`, and so on). A mapped package that is present is checked; one that is absent is advisory; an **unmapped** package is called out as "not validated here," which is a warning rather than a silent pass. Cargo cross-target steps get the most elaborate treatment — a rustup toolchain carrying *every* target the step names is selected through the rustup proxy, and when none exists the step is skipped with the exact `rustup target add <target>` remedy.

Sources: [local_ci.sh](scripts/local_ci.sh#L974-L992), [local_ci.sh](scripts/local_ci.sh#L1481-L1504), [local_ci.sh](scripts/local_ci.sh#L1527-L1575), [local_ci.sh](scripts/local_ci.sh#L643-L654), [local_ci.sh](scripts/local_ci.sh#L1577-L1605), [local_ci.sh](scripts/local_ci.sh#L1282-L1309)

## Secrets: The One Context You Can Supply for Real

Blanking every secret is honest but useless for a repo whose registry credential is environment-backed: the gate empties the variable, the tool demands it, and the run goes red behind an infrastructure error. So secrets are the single GitHub context an operator can hand over **for real**, by name:

```bash
LOCAL_CI_SECRET_PUB_ZUZU_TOKEN=…  ./scripts/local_ci.sh   # direct value
LOCAL_CI_SECRETS="PUB_ZUZU_TOKEN"  ./scripts/local_ci.sh   # read from ambient env
```

Matching is exact first and case-insensitive second, mirroring GitHub's own behaviour. A name listed in `LOCAL_CI_SECRETS` that the ambient environment cannot back is a **misconfiguration**: it is named at startup and the secret stays blanked, never guessed. Values reach the step's environment and nothing else — the report prints names only, and any value a step happens to print is masked to `***` in both the echoed and the captured output, exactly as GitHub masks it in a run log. The accounting distinguishes *resolved for real* from *blanked*, and a secret whose value is discarded (because a sibling reference in the same `env:` entry stayed unresolvable) is never counted as real.

Sources: [local_ci.sh](scripts/local_ci.sh#L374-L412), [local_ci.sh](scripts/local_ci.sh#L415-L439), [local_ci.sh](scripts/local_ci.sh#L526-L545), [local_ci.sh](scripts/local_ci.sh#L1690-L1714), [local_ci.sh](scripts/local_ci.sh#L1246-L1252)

## Local-Only Failures Versus Real Ones

Your checkout contains things CI's clean checkout does not: gitignored and untracked paths. A whole-tree command such as `dart analyze .` sees them, so a failure can be entirely an artefact of local state. The script computes those prefixes once at startup from `git ls-files --others --ignored --exclude-standard --directory` (filtering out regenerated noise like `build/`, `.dart_tool/`, `node_modules/`), then, on a non-zero exit, asks whether **every** path named by the failure output lives under one of those prefixes. If yes, the step is reported as `LOCAL ONLY` with a `⚠` and does not redden the gate; if the output names nothing, or names any tracked path, it is a real failure. `--strict` collapses the distinction.

Two startup notes make the same honesty visible before anything runs: how many gitignored/untracked paths this checkout carries, and whether the working tree has uncommitted changes — because CI runs the **committed** tree.

| Situation | Verdict | Gate effect |
|---|---|---|
| Step exits 0 | `✓ ran` | — |
| Non-zero, every named path gitignored/untracked | `⚠ LOCAL ONLY` | Green (red with `--strict`) |
| Non-zero, names a tracked path or nothing | `✗ failed` | Exit 1 |
| `continue-on-error: true` (step or job) | `⚠ advisory` | Green, as in CI |
| Needs unavailable GitHub context | `SKIP` | Not counted as failure |

Sources: [local_ci.sh](scripts/local_ci.sh#L1717-L1741), [local_ci.sh](scripts/local_ci.sh#L1755-L1806), [local_ci.sh](scripts/local_ci.sh#L1399-L1410), [local_ci.sh](scripts/local_ci.sh#L2145-L2153)

## Step Ordering, Soft Gates, and the Implicit `success()`

The runner reproduces GitHub's control flow rather than approximating it. Jobs are topologically ordered by `needs`, with a cycle falling back to declaration order. A step with an `if:` that evaluates false is skipped. More subtly, a step **without** an `if:` carries an implicit `if: success()`: once an unsoftened step has failed, the remaining default steps are skipped locally just as CI skips them — and this holds inside a job-level `continue-on-error` job, which softens only the *run* verdict while still failing the *job*. A **step-level** `continue-on-error` failure does not trigger that gating, because CI records that step as a success and runs the later default steps. `fail-fast: false` needs no special handling: the script's analogue is `--keep-going`, since local execution is inherently sequential.

Sources: [local_ci.sh](scripts/local_ci.sh#L1932-L1949), [local_ci.sh](scripts/local_ci.sh#L1185-L1209), [local_ci.sh](scripts/local_ci.sh#L1412-L1437), [test.yml](.github/workflows/test.yml#L18-L22)

## Step 2 in Focus: The Path-Dependency Guard

The first `run:` step is not a test — it is a **pre-flight check** that exists because the fleet's mono-version alignment pass keeps appending sibling overrides like `zuraffa: path: ../../zuraffa` that resolve only on a developer checkout. In CI those paths do not exist, `flutter pub get` dies immediately, and the red base then blocks every later pull request. `check_path_deps.py` scans every `pubspec.yaml` under the root, inspects only `dependencies:`, `dev_dependencies:`, and `dependency_overrides:`, and exits non-zero when a `path:` either escapes the repo **or** points at a target that does not exist — containment and resolvability are treated as separate failures. A `path:` nested under `git:`/`hosted:`/`sdk:` is a sub-path inside that source and is skipped, and `example/`'s `path: ../` correctly resolves back to the root.

```mermaid
flowchart LR
    A["pubspec.yaml files"] --> B{"path: in dep section?"}
    B -->|"no"| C["ignore"]
    B -->|"yes"| D{"under git/hosted/sdk?"}
    D -->|"yes"| C
    D -->|"no"| E["realpath(target)"]
    E --> F{"inside root?"}
    F -->|"no"| G["FAIL: outside the repo"]
    F -->|"yes"| H{"directory exists?"}
    H -->|"no"| I["FAIL: target missing"]
    H -->|"yes"| J["count in-repo"]
```

Because it runs *before* `flutter pub get`, this guard is the one step whose local failure most reliably predicts a CI failure — and its contract is pinned by tests that build throwaway fixture trees and invoke the script exactly as the workflow does. The guard itself is documented in depth in [Path-Dependency Guard and Fleet Mono-Version Alignment](28-path-dependency-guard-and-fleet-mono-version-alignment).

Sources: [check_path_deps.py](scripts/check_path_deps.py#L1-L30), [check_path_deps.py](scripts/check_path_deps.py#L108-L170), [path_dependency_guard_test.dart](test/path_dependency_guard_test.dart#L1-L50), [test.yml](.github/workflows/test.yml#L26-L30)

## Reading the Run: A Worked Shape

A healthy local run on this repo looks like this, abbreviated — note that the macOS combo's publish step disappears because its `if:` is false, and the Linux combo's appears:

```text
local_ci  repo=/Users/arrrrny/Developer/zuraffa_intents
  workflow : .github/workflows/test.yml  (test)
  event    : pull_request (simulated)
  platform : CI runs ubuntu-latest (Linux); this is darwin. Step set identical, platform not.

▶ job test [matrix: os=ubuntu-latest]
▶ [test 1/7] actions/checkout@v4
  – no-op locally (checkout at the workspace root)
▶ [test 2/7] guard against path dependencies outside the repo
  ✓  0.3s path dependencies: 1 in-repo, 0 outside the repo (2 pubspec.yaml scanned)
▶ [test 3/7] subosito/flutter-action@v2
  ✓ flutter 3.x.x (workflow pins: stable)
...
▶ job test [matrix: os=macos-latest]
▶ [test 7/7] publish dry-run (no warnings)
  SKIP if: matrix.os == 'ubuntu-latest' (false)
```

Sources: [local_ci.sh](scripts/local_ci.sh#L2122-L2137), [local_ci.sh](scripts/local_ci.sh#L1085-L1093), [local_ci.sh](scripts/local_ci.sh#L1439-L1441)

## Troubleshooting

| Symptom | Meaning | Action |
|---|---|---|
| `no .github/workflows in this repo` (exit 2) | Run from outside a checkout, or `LOCAL_CI_ROOT` points elsewhere | Run from the repo root, or set `LOCAL_CI_ROOT` |
| `no job 'x' (have: test)` | Wrong job id | Use `--job test`, or drop the flag |
| Step `SKIP`ped for `secrets.*` | No local value supplied | Provide `LOCAL_CI_SECRET_<NAME>` or `LOCAL_CI_SECRETS` |
| `env set empty locally: TOKEN (secrets.X)` | GitHub resolves an undefined secret to `""`; the variable is exported empty, not dropped, so `set -u` steps do not diverge | Supply the secret if the step truly needs it |
| `⚠ local flutter is X, workflow pins Y` | Your SDK differs from CI's pin | Install the pinned version, or accept the advisory |
| `⚠ LOCAL ONLY: every path … under <dir>/` | Failure is confined to gitignored/untracked state | Clean the path, or pass `--strict` to see it as CI would |
| `SKIP would clone over an existing local checkout` | A bootstrapping step targets a sibling checkout you already have | Pass `--allow-outside-clone` only if you accept the side effect |
| Everything `SKIP`s at step 1 | The workflow's first step needs unavailable GitHub context | Read the printed reason; it names the exact expression |
| Local `flutter test` saturates the host | `flutter test` ignores `dart_test.yaml`, so the flag is the only lever — and the workflow's step carries no `--concurrency` flag | Run `flutter test --concurrency=2` locally on a shared host |

Sources: [local_ci.sh](scripts/local_ci.sh#L2074-L2079), [local_ci.sh](scripts/local_ci.sh#L1038-L1039), [local_ci.sh](scripts/local_ci.sh#L1239-L1245), [local_ci.sh](scripts/local_ci.sh#L1841-L1850), [local_ci.sh](scripts/local_ci.sh#L1267-L1274), [AGENTS.md](AGENTS.md#L217-L236), [test.yml](.github/workflows/test.yml#L43-L44)

## Where This Sits in the Quality System

The local gate is the *execution* half of the quality system; it is deliberately narrow. It runs the workflow's steps and reports faithfully, but it is not the mutation-testing standard, not the Dart–native drift guard, and not the publish-readiness checklist — those are separate harnesses with their own pass conditions. What it gives you is a trustworthy answer to "would the hosted gate accept this change?", plus an explicit list of the places where the answer is *unknown* rather than *yes*.

For the evidence chain that produces the specs and tasks this gate ultimately protects, read [Spec-Driven TDD: Specs, Tasks, and the Evidence Chain](26-spec-driven-tdd-specs-tasks-and-the-evidence-chain) and [Mutation Testing and the Zero-Survived Standard](27-mutation-testing-and-the-zero-survived-standard). For the guard that keeps the Dart surface and the native implementations from drifting apart, see [Enforcing Dart–Native Consistency Against Silent Drift](25-enforcing-dart-native-consistency-against-silent-drift). Before you cut a release, pair this page with [Platform Support Matrix and Publish Readiness Checklist](29-platform-support-matrix-and-publish-readiness-checklist), and if you are arriving from the setup path, [Quick Start: Install, Wire, and Handle Your First Share](2-quick-start-install-wire-and-handle-your-first-share) is the shortest route back to running code.