This page documents a single pre-flight check and the fleet policy that makes it necessary. The **path-dependency guard** (`scripts/check_path_deps.py`) is a small read-only scanner that runs as the second step of CI, *before* `flutter pub get`, and fails the build when any `pubspec.yaml` in the repo declares a `path:` dependency that resolves outside the repository or at a target that does not exist. The **fleet mono-version alignment** is the automated pass (`update_fleet.sh` in `arrrrny/zuraffa`) that keeps every package in the Zuraffa family on one version number — and that periodically re-appends exactly the kind of sibling `path:` override the guard exists to reject. Read together they form a closed loop: an external automation writes developer-checkout-only paths into the tree, and a repo-local guard names the offender in the change that introduces it rather than in every change after it.

Sources: [check_path_deps.py](scripts/check_path_deps.py#L1-L30), [PUBLISH.md](PUBLISH.md#L6-L6)

## The Failure Class This Guard Names

The mono-version alignment pass appends a sibling path override to the root and/or example pubspec so that a developer with the whole fleet checked out side by side resolves against the local working copies: `dependency_overrides: zuraffa: path: ../../zuraffa`. That path exists only on a developer checkout. In CI it does not exist, and `flutter pub get` — the first substantive step of `.github/workflows/test.yml` — dies before a single test runs. Because a red base blocks everything downstream, one alignment commit reddened every subsequent pull request in the repository; the guard's own docstring enumerates the casualties as #15, #16, #17, #25, #26 and #27. The framing that matters architecturally is that this is **not a test failure and not a code defect** — it is a *tree-shape* defect, and the correct place to catch a tree-shape defect is a check that inspects the tree before the tool that chokes on it runs.

Sources: [check_path_deps.py](scripts/check_path_deps.py#L7-L26), [test.yml](.github/workflows/test.yml#L26-L30)

The repository's history shows the two halves of the repair landing in sequence, and the shape of those commits explains why the guard is a script plus a test rather than a lint rule.

| Commit | Half of the fix | Mechanism |
|---|---|---|
| `f131ec7` | Stop the *other* base-CI red | Dropped the `!example/pubspec.lock` negation so `flutter pub get` can no longer dirty the tree and fail the publish dry-run (exit 65) |
| `83eaf42` (#28) | Add the guard | `scripts/check_path_deps.py` + workflow step + `test/path_dependency_guard_test.dart` |
| `d0ed9e3` (#29 review) | Harden the guard | Added the *missing-target* class, the `git:`/`hosted:`/`sdk:` sub-path skip, and the flow-style `path:` form |
| `a4a9b74`, `d736380` | The generator | `chore(fleet): mono-version alignment to 7.6.1` — the pass the guard defends against |

Sources: [check_path_deps.py](scripts/check_path_deps.py#L1-L30), [.gitignore](.gitignore#L5-L7), [CHANGELOG.md](CHANGELOG.md#L1-L3)

## Position in the Gate

The workflow is a two-OS matrix (`ubuntu-latest`, `macos-latest`, `fail-fast: false`) whose step order is load-bearing: the guard is step 2, `flutter pub get` is step 4, and everything that can produce a *signal* about the code — `flutter analyze --fatal-infos`, `flutter test`, `flutter pub publish --dry-run` — comes after. Placing the guard before dependency resolution means its failure is unambiguous: nothing else has run yet, so a red guard step can only mean the tree carries an unresolvable path.

```mermaid
flowchart TD
    A["push / pull_request"] --> B["checkout@v4"]
    B --> C["python3 scripts/check_path_deps.py"]
    C -->|"exit 1"| X["✗ base red — named in THIS change"]
    C -->|"exit 2"| X
    C -->|"exit 0"| D["flutter-action@v2 (stable, cached)"]
    D --> E["flutter pub get"]
    E --> F["flutter analyze --fatal-infos"]
    F --> G["flutter test"]
    G --> H["pub publish --dry-run (ubuntu only)"]
```

The same ordering is what makes local reproduction cheap: `scripts/local_ci.sh` does not duplicate the workflow, it parses `.github/workflows/*` at run time and executes the steps in order, so the guard runs locally as the very same step 2 with the very same arguments. That local-execution fidelity — and the honest list of what local parity cannot reproduce — is the subject of [Local Verification and CI Parity with scripts/local_ci.sh](9-local-verification-and-ci-parity-with-scripts-local_ci-sh).

Sources: [test.yml](.github/workflows/test.yml#L16-L48), [local_ci.sh](scripts/local_ci.sh#L1-L12), [README.md](README.md#L181-L192)

## Anatomy of the Scan

The scanner is a deliberately small, dependency-free Python 3 program: `os`, `re`, `sys`, nothing else. It is **not a YAML parser** — it is an indentation-aware line reader tuned to the subset of `pubspec.yaml` that can express a dependency, which keeps it runnable in CI on both runner images without a package install. Three functions carry the whole design: `pubspecs(root)` walks the tree and yields every `pubspec.yaml` while pruning cache and build directories; `dep_entries(path)` yields `(lineno, dep_name, value, kind)` for each `path:` it finds inside a dependency section; `main(argv)` resolves each value and classifies it.

```mermaid
flowchart LR
    A["pubspecs(root)<br/>os.walk, SKIP_DIRS pruned"] --> B["dep_entries(pubspec)"]
    B --> C{"top-level key in<br/>DEP_SECTIONS?"}
    C -->|"no"| D["section = None → skip lines"]
    C -->|"yes"| E{"indent ≤ 2?"}
    E -->|"yes"| F["new dependency entry<br/>reset kind, try FLOW_PATH"]
    E -->|"no"| G{"indent == child_indent?"}
    G -->|"yes"| H["kind = git/hosted/sdk<br/>or None"]
    G -->|"no"| I["deeper line:<br/>kind unchanged"]
    F --> J{"PATH_LINE matches?"}
    H --> J
    I --> J
    J -->|"yes"| K["yield (lineno, dep, value, kind)"]
    J -->|"no"| D
    K --> L["main: realpath(join(base, value))"]
    L --> M{"kind is not None?"}
    M -->|"yes"| N["skip — sub-path of git/hosted/sdk"]
    M -->|"no"| O{"inside root?"}
    O -->|"no"| P["offenders"]
    O -->|"yes"| Q{"isdir?"}
    Q -->|"no"| R["missing"]
    Q -->|"yes"| S["inside += 1"]
```

The four module-level regexes are the entire grammar, and each one owns exactly one lexical concern.

| Regex | Matches | Role in the design |
|---|---|---|
| `TOP_KEY` | `^([^\s#][^:]*):` | A column-0 key; decides whether the current section is a dependency section or `None` |
| `ENTRY` | `^(\s*)([\w-]+):[ \t]*(.*)$` | A dependency entry or a child key; its indent is what distinguishes the two |
| `PATH_LINE` | `^\s+path:[ \t]*(\S.*?)[ \t]*$` | The block form of a filesystem `path:` value |
| `FLOW_PATH` | `^\s*[\w-]+:[ \t]*\{[^}]*\bpath:[ \t]*([^,}}\s]+)` | The flow form, `pkg: {path: ../x}`, on a single line |

Indentation is the state machine. A line at indent ≤ 2 inside a dependency section opens a new dependency and resets `kind` to `None`; the first deeper indent seen becomes `child_indent`, and only lines at exactly that indent are allowed to set `kind` — to `git`, `hosted` or `sdk` when the key is one of `GIT_LIKE_KEYS`, and to `None` otherwise. Anything deeper is a grandchild and inherits the enclosing `kind` unchanged, which is precisely the rule that makes a git dependency's `path:` a sub-path inside the cloned repository rather than a filesystem path on this machine.

Sources: [check_path_deps.py](scripts/check_path_deps.py#L31-L42), [check_path_deps.py](scripts/check_path_deps.py#L45-L50), [check_path_deps.py](scripts/check_path_deps.py#L53-L105)

## Two Failure Classes, One Exit Code

The distinction that gives the guard its strength is that **containment is not resolvability**. `os.path.realpath` happily resolves a path that does not exist, so a purely lexical "is it inside the root?" test would wave through `example/` + `path: ../zuraffa` — a path that stays inside the repository and still kills `flutter pub get` on the next line. The review round on #29 added the second class for exactly this reason, and both classes exit `1` with the same remediation advice.

| Class | Definition | Detection | Message anchor |
|---|---|---|---|
| **Offender** | `realpath(target)` is neither the root nor under `root + os.sep` | Containment test fails | `resolves to <target>, outside <root>` |
| **Missing** | Target is contained but `os.path.isdir(target)` is false | Resolvability test fails | `points at <target>, which does not exist` |

Exit codes are part of the contract, not an implementation detail, because the workflow and the test suite both branch on them: `0` means every path dependency stays inside and resolvable, `1` means at least one of the two classes fired, and `2` is a usage error — the argument is not a directory, or the walk found no `pubspec.yaml` at all. The success line is a census rather than a bare "OK": `path dependencies: <n> in-repo, 0 outside the repo (<m> pubspec.yaml scanned)`, which is what the tests assert against and what a healthy local run prints.

Sources: [check_path_deps.py](scripts/check_path_deps.py#L108-L143), [check_path_deps.py](scripts/check_path_deps.py#L145-L170)

## What the Guard Refuses to Judge

A guard that over-reaches becomes noise, and noise gets disabled. Three categories are therefore out of scope by construction, and each one is pinned by a test rather than left to a comment.

| Ignored | Why it is safe to ignore | Pinned by |
|---|---|---|
| A `path:` outside the three dependency sections (e.g. under `flutter: config:`) | Only `dependencies:`, `dev_dependencies:` and `dependency_overrides:` reach pub's resolver | `ignores a path: key that is not a dependency` |
| A `path:` nested under `git:`, `hosted:` or `sdk:` | It is a sub-path inside that source, resolved against the cloned package or the SDK — never against the local filesystem, so it must not fail *or* inflate the in-repo count | `ignores a path: nested under a git: dependency` |
| Directories named `.dart_tool`, `.git`, `build`, `node_modules` | Generated or vendored trees that can carry throwaway pubspecs | `pubspecs()` pruning via `SKIP_DIRS` |

The scan surface is also narrower than "the whole repo": only `pubspec.yaml` files are read. The iOS/macOS Swift Package manifests (`ios/zuraffa_intents/Package.swift`, `macos/zuraffa_intents/Package.swift`) and the CocoaPods podspecs are native dependency declarations and are simply not in this guard's vocabulary — their existence is checked elsewhere, by the Dart-side consistency suite described in [Enforcing Dart–Native Consistency Against Silent Drift](25-enforcing-dart-native-consistency-against-silent-drift). On the current tree the walk finds exactly two pubspecs, the root and `example/`, and exactly one path dependency: `example/`'s `zuraffa_intents: path: ../`, which resolves back to the root and is the sanctioned way for an example to depend on its parent.

Sources: [check_path_deps.py](scripts/check_path_deps.py#L35-L50), [check_path_deps.py](scripts/check_path_deps.py#L124-L138), [example/pubspec.yaml](example/pubspec.yaml#L9-L15), [test/path_dependency_guard_test.dart](test/path_dependency_guard_test.dart#L52-L67)

## The Contract Is Pinned by Fixture Trees

The guard's behaviour is verified the same way the workflow invokes it: a Dart test builds a throwaway directory tree, writes minimal pubspecs into it, and runs `python3 scripts/check_path_deps.py <temp-root>` as a subprocess with the two streams merged. Because the fixture root is a real temporary directory, the containment arithmetic is exercised for real rather than mocked, and `addTearDown` removes the tree so no fixture can leak into a later run.

```mermaid
flowchart LR
    A["test case"] --> B["_pubspec(name, extra)"]
    B --> C["_fixture(map)<br/>systemTemp.createTemp"]
    C --> D["addTearDown: delete tree"]
    C --> E["_run(root)"]
    E --> F["Process.run('python3',<br/>[check_path_deps.py, root])"]
    F --> G["exitCode + stdout+stderr"]
    G --> H["expect on code AND message text"]
```

| Test | Fixture shape | What it pins |
|---|---|---|
| `accepts a repo whose path dependencies stay inside` | root pubspec + `example/` with `path: ../` | Exit 0 and the `1 in-repo, 0 outside` census |
| `fails loudly for a path dependency that escapes the repo` | `example/` with `path: ../../zuraffa` | Non-zero exit, and the report names both `example/pubspec.yaml` and `zuraffa` |
| `ignores a path: key that is not a dependency` | `flutter: config: path: ../outside-the-repo` | Section scoping — a non-dependency `path:` is invisible |
| `fails for a dependency_overrides path that escapes the repo` | `dependency_overrides:` with `path: ../../zuraffa` | The exact section `update_fleet.sh` appends to is guarded |
| `fails for an in-repo target that does not exist` | `example/` with `path: ../zuraffa`, target absent | Containment ≠ resolvability; message says `does not exist` |
| `ignores a path: nested under a git: dependency` | git dependency whose block carries `path: ../../sibling-dir` | Sub-path semantics; no failure, no inflated count |

Assertions are made on the *message text* as well as the exit code, which is what turns the guard's prose into an API: the remediation sentence is part of the contract, so a future refactor cannot silently degrade the diagnostic into an anonymous non-zero exit.

Sources: [path_dependency_guard_test.dart](test/path_dependency_guard_test.dart#L1-L11), [path_dependency_guard_test.dart](test/path_dependency_guard_test.dart#L137-L170)

## Mono-Version Alignment: The Generator

The fleet policy is one line in `PUBLISH.md` and it is absolute: **every package in the Zuraffa fleet shares one version number**, the whole fleet is bumped with `../zuraffa/scripts/update_fleet.sh <version>`, and any version update must refresh this repository's README install guide to the same release in the same change. The alignment is a text-level pass over a fixed set of surfaces, which is visible directly in the diff of the 7.6.1 alignment commit: the `version:` line in both pubspecs, the `zuraffa:` constraint in the root `dependencies:`, and a trailing blank line appended after the `dependency_overrides:` block.

| Surface | File | Guard relevance |
|---|---|---|
| `version: 7.6.1` | `pubspec.yaml`, `example/pubspec.yaml` | None — no `path:` involved |
| `zuraffa: ^7.6.1` (hosted constraint) | `pubspec.yaml` `dependencies:` | None — hosted, not a filesystem path |
| `dependency_overrides: xml: 7.1.0` | both pubspecs | None — a version pin, deliberately fleet-wide so graphs still pulling the abandoned `minio` (xml 6.x) resolve |
| *Sibling override appended by the pass* | root and/or `example/pubspec.yaml` | **This is the offender class** — `path:` outside the repo, or inside but nonexistent |
| Install-guide version, CHANGELOG head | `README.md`, `CHANGELOG.md` | None — documentation, enforced (partly) by tests |

Two properties of the generator explain the guard's existence better than any single incident. First, the pass is **append-shaped**: it adds a block rather than editing one, so re-running it is not idempotent in the textual sense — the 7.6.1 re-run (`d736380`) changed nothing but a trailing newline in each pubspec. Second, the override it appends is *correct for the author and fatal for CI*, which means no amount of local testing can surface it: the developer's `flutter pub get` succeeds precisely because the sibling checkout exists. The guard is the only instrument in the pipeline that can see the difference between those two worlds.

Sources: [PUBLISH.md](PUBLISH.md#L6-L6), [pubspec.yaml](pubspec.yaml#L31-L53), [example/pubspec.yaml](example/pubspec.yaml#L25-L28), [CHANGELOG.md](CHANGELOG.md#L1-L7)

## Which Invariants Are Enforced, and Which Are Only Written Down

The mono-version policy has three observable invariants in this repository, and they are not equally protected. The version-to-CHANGELOG link is machine-checked: behavior U37 reads `version:` out of `pubspec.yaml` and asserts that `CHANGELOG.md` contains a matching `## <version>` head entry, alongside an existence check for both podspecs and both `Package.swift` files. The path-shape invariant is machine-checked by the guard. The README install-guide invariant is **policy only** — no test reads `README.md`'s install snippet — and the current tree shows the resulting drift: `pubspec.yaml` declares `7.6.1` while the README's getting-started block still pins `^7.3.8`.

| Invariant | Declared in | Enforced by | Current state |
|---|---|---|---|
| No `path:` dependency escapes or dangles | `check_path_deps.py` docstring | Guard step + 6 fixture tests | Consistent — 1 in-repo path (`example/` → root) |
| `CHANGELOG.md` head matches `pubspec.yaml` version | Fleet release habit | Test U37 | Consistent at `7.6.1` |
| README install guide matches the release version | `PUBLISH.md` mono-version policy | Nothing automated | **Drifted** — README `^7.3.8` vs pubspec `7.6.1` |

This asymmetry is the natural next target for the same technique: the guard demonstrates that a *tree-shape* invariant can be asserted cheaply, in-process, with a fixture and an exit code, and the README version pin is the same class of invariant expressed in prose instead of code.

Sources: [PUBLISH.md](PUBLISH.md#L6-L6), [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L704-L723), [pubspec.yaml](pubspec.yaml#L4-L4), [README.md](README.md#L42-L47)

## Operating the Guard

Run it directly from the repository root; the argument is optional and defaults to the parent of `scripts/`, which is the root in a normal checkout. Pass a different root to scan a tree elsewhere — that is exactly what the test harness does with its temporary fixtures.

```bash
python3 scripts/check_path_deps.py            # scan this repo
python3 scripts/check_path_deps.py /tmp/tree  # scan another root
./scripts/local_ci.sh --job test              # run it as CI step 2, in order
```

A healthy invocation prints one census line and exits `0`: `path dependencies: 1 in-repo, 0 outside the repo (2 pubspec.yaml scanned)`. Because the script only reads files and prints to stdout/stderr, it is safe to run at any time and has no side effects on the tree.

| Symptom | Meaning | Action |
|---|---|---|
| `FAIL — path dependencies pointing outside the repo` + `resolves to … outside …` | A sibling override was appended (typically `zuraffa: path: ../zuraffa`) | Drop the override, or point it at a path inside this repository |
| `FAIL — path dependencies whose target does not exist` | The path is contained but the directory is absent | Same remediation — create the in-repo target or drop the override |
| `path dependency guard: <dir> is not a directory` (exit 2) | Wrong argument, or run from outside a checkout without one | Run from the repo root, or pass the correct root |
| `path dependency guard: no pubspec.yaml under <root>` (exit 2) | The walk found nothing — usually a root that is not a package | Point the guard at the package root |
| `python3: command not found` | The host lacks Python 3 | Install Python 3; the guard is stdlib-only, no packages needed |
| Guard red locally but CI was green | Your checkout has an uncommitted alignment edit | Commit or revert — CI checks the committed tree |

Sources: [check_path_deps.py](scripts/check_path_deps.py#L4-L6), [check_path_deps.py](scripts/check_path_deps.py#L108-L114), [check_path_deps.py](scripts/check_path_deps.py#L140-L166)

## Where This Sits in the Quality System

The guard is the **pre-flight** layer of the quality system, and its scope is intentionally one claim: the dependency graph is resolvable from a clean checkout. It says nothing about behavior, nothing about mutation strength, and nothing about publish hygiene — those are separate harnesses that only get to run *because* this one passed. The TDD evidence chain that produces the specs and tasks the whole gate protects is documented in [Spec-Driven TDD: Specs, Tasks, and the Evidence Chain](26-spec-driven-tdd-specs-tasks-and-the-evidence-chain); the zero-survived mutation standard in [Mutation Testing and the Zero-Survived Standard](27-mutation-testing-and-the-zero-survived-standard); the release-facing checklist, which is where the mono-version policy and the README install guide ultimately land, in [Platform Support Matrix and Publish Readiness Checklist](29-platform-support-matrix-and-publish-readiness-checklist).

If you arrived here from the local-verification page, the natural next read is [Local Verification and CI Parity with scripts/local_ci.sh](9-local-verification-and-ci-parity-with-scripts-local_ci-sh), which shows the guard executing as step 2 of a locally replayed workflow. If you arrived from the architecture pages, the guard is a useful reminder that not every architectural seam is in Dart: this one is a Python script, a YAML-shaped text scan, and an exit code.