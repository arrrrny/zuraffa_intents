# Chore Assessment: standardize zuraffa_ci CI on the ^1.5.7 contract

- **Slug**: standardize-zuraffa-ci
- **Created**: 2026-12-26T05:10:00Z
- **Source**: GitHub issue arrrrny/zuraffa_intents#48 (pasted via the forklift work-order brief)
- **Verdict**: in scope
- **Size**: small

## Report (verbatim or summarized)

Issue #48 asks to bring `zuraffa_intents` onto the standardized `zuraffa_ci`
(`^1.5.7`) local + hosted CI contract in one PR. Audited state (2026-12-25):
`zuraffa_ci` in pubspec.yaml `^1.5.7` (the repo now pins `^1.5.8`, which
satisfies `^1.5.7`), `scripts/local_ci.sh` present, `scripts/zci_engine.sh`
missing, and no call to `arrrrny/zuraffa_ci/.github/workflows/reusable-*.yml`
(target: `reusable-federated-plugin.yml`); the only existing workflow is
`.github/workflows/test.yml`. The issue's Rigid Implementation Plan has four
steps: (1) add the canonical `scripts/zci_engine.sh` (mode +x) with
`ZURAFFA_CI_VERSION` defaulting to `^1.5.7`; (2) rewrite `scripts/local_ci.sh`
to source `zci_engine.sh`, call `zci_engine_guard || exit 2`, then invoke
`zuraffa_ci:local_ci`, bumping any stale version default to `^1.5.7`; (3) wire
`.github/workflows/ci.yml` to call `reusable-federated-plugin.yml` pinned to a
full commit SHA of zuraffa_ci v1.5.7 (or current master), preserving repo-specific
jobs (mutation shards, proof chains, native/binary builds); (4) verify with
`bash scripts/local_ci.sh --dry-run` (exit 0, prints the standardized job plan)
and `dart run zuraffa_ci:zci version --satisfies "^1.5.7"` exiting 0.

## Summary

Bring the repo's CI onto the fleet-standard `zuraffa_ci` engine contract: vendor
the canonical `zci_engine.sh` guard, make `local_ci.sh` a thin wrapper that pins
and guards `ZURAFFA_CI_VERSION=^1.5.7` before delegating to `zuraffa_ci:local_ci`,
and point the GitHub Actions gate at the reusable federated-plugin workflow pinned
to the v1.5.7 commit while keeping every repo-specific job. This is a chore
(tooling/CI standardization), not a bug or a feature: it changes no Dart source,
no public API, and no runtime dependency.

## Constitution Check

No `.specify/constitution.md` exists in this repo, so no repo constitution
principles bind the change. No fleet principle is violated: the change adds no
runtime dependency (`zuraffa_ci` is already a `dev_dependency` at `^1.5.8`, which
satisfies the `^1.5.7` contract), touches no generated files, and changes no
public API. The canonical `zci_engine.sh` is copied byte-for-byte from upstream
rather than edited, preserving code-generation/genuine-source integrity.

## Affected Paths

- `scripts/zci_engine.sh` (new, mode +x) — canonical engine resolver copied from
  `arrrrny/zuraffa_ci/scripts/zci_engine.sh`; its `ZURAFFA_CI_VERSION` default
  stays upstream `^1.0.0` to remain byte-identical, and the repo's `^1.5.7` pin
  is set by the adapter (`scripts/local_ci.sh`), matching how `arrrrny/zuraffa_core`
  does it.
- `scripts/local_ci.sh` (rewrite) — thin wrapper: `ZURAFFA_CI_VERSION` default
  `^1.5.7`, source `zci_engine.sh`, `zci_engine_guard || exit 2`, then
  `exec dart pub global run zuraffa_ci:local_ci --repo "$ROOT_DIR" "$@"`.
- `.github/workflows/ci.yml` (new) — the standardized gate: a job calling
  `arrrrny/zuraffa_ci/.github/workflows/reusable-federated-plugin.yml@b104cb46db9ba942a1c5b1728276f7532f0b2d0f # v1.5.7`
  with `test-concurrency: 2`, PLUS every existing repo-specific job (test/api/native/mutation/proof/tdd/coverage).
- `.github/workflows/test.yml` (removed) — replaced by `ci.yml`; all of its jobs
  are preserved in `ci.yml`, so no gate is dropped.

## Proposed Approach

**Preferred**: follow the issue's rigid plan and the fleet's canonical consumer
pattern (`arrrrny/zuraffa_core` is already standardized this way):
1. Copy `arrrrny/zuraffa_ci/scripts/zci_engine.sh` to `scripts/zci_engine.sh`, `chmod +x`.
2. Replace `scripts/local_ci.sh` with the guarded thin wrapper (pin `^1.5.7`,
   source + guard + delegate to `zuraffa_ci:local_ci`).
3. Create `.github/workflows/ci.yml` = current `test.yml` jobs + one job calling
   `reusable-federated-plugin.yml` at the v1.5.7 SHA; remove `test.yml`.
4. Verify: `bash scripts/local_ci.sh --dry-run` exits 0 and prints the plan;
   `dart run zuraffa_ci:zci version --satisfies "^1.5.7"` exits 0; plus a real
   single-job slice through the new wrapper to prove the delegated pipeline runs.

**Alternatives**:
- (a) Keep `test.yml` and add `ci.yml` alongside — rejected: two gate files with
  overlapping jobs is non-standard (`zuraffa_core` uses a single `ci.yaml`) and
  duplicates runs.
- (b) Edit `zci_engine.sh`'s default to `^1.5.7` — rejected: breaks
  byte-identity with the canonical upstream copy; the pin belongs in the adapter,
  as `zuraffa_core` does.

**Paths likely to change**: `scripts/zci_engine.sh` (new),
`scripts/local_ci.sh` (rewrite), `.github/workflows/ci.yml` (new),
`.github/workflows/test.yml` (removed).

**Verification to run**:
- `bash scripts/local_ci.sh --dry-run` exits 0 and prints the standardized job plan.
- `dart run zuraffa_ci:zci version --satisfies "^1.5.7"` exits 0.
- `bash -n scripts/local_ci.sh scripts/zci_engine.sh` (syntax) and a YAML parse of
  `ci.yml` (validity), plus one real single-job slice via the new wrapper.

## Risks & Considerations

- Replacing the embedded-Python `local_ci.sh` with the `zuraffa_ci` thin wrapper
  changes local execution to the canonical engine; mitigated by `--dry-run` plus
  a real job slice before shipping.
- The federated `workspace` job may overlap the existing `test` job; kept
  defensively (redundancy is not dropping a gate, and the acceptance forbids drops).
- Hosted CI green is confirmed by the pool's merge gate (`statusCheckRollup` on
  this public repo); locally verified via `--dry-run` and slices.

## Open Questions

- [NEEDS CLARIFICATION: none blocking] The issue's audited note said
  `zuraffa_ci ^1.5.7`, but the repo pins `^1.5.8`; `^1.5.8` satisfies `^1.5.7`,
  so no `pubspec.yaml` change is required — recorded as an assumption, not a blocker.
