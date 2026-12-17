# Chore Assessment: held dependency upgrades after 8.0.0-dev.47

- **Slug**: held-dependency-upgrades
- **Created**: 2026-12-17
- **Source**: https://github.com/arrrrny/zuraffa_intents/issues/39 (host github.com — URL policy: allowlisted)
- **Verdict**: in scope
- **Size**: small

## Report (verbatim or summarized)

Issue #39 lists 20 packages the release survey (`dart pub outdated`, publish task c78b2c06) could not take at 8.0.0-dev.47, each marked `Resolvable` (a constraint edit away) or `Latest-only` (a real migration or a transitive pin). It notes `xml` is intentionally overridden fleet-wide, so its `Latest` entry is policy, not drift.

## Summary

Reconcile the declared dependency constraints with what a fresh resolve actually picks, so the declarations state the versions the package is built and tested against. It is a chore: no user-facing behaviour changes, no new capability.

## Constitution Check

No `.specify/constitution.md` in this repo; the fleet rules in `AGENTS.md` apply. The fleet dependency rule says a held upgrade is either taken by a constraint edit or filed, never silently dropped, and that a committed lockfile (this repo has none — `pubspec.lock` is gitignored by policy) is the pin. The `xml: 7.1.0` override is fleet policy and stays untouched.

## Affected Paths

- `pubspec.yaml:41-50` — the declared `dev_dependencies` constraints.

## Proposed Approach

**Preferred**: a fresh `flutter pub get` in a clean checkout already resolves 16 of the 20 listed packages to their latest version (nothing is committed for those: this library deliberately does not commit `pubspec.lock`). Three are held by upstream pins that this repo cannot move without a `dependency_overrides` entry that would fight the Flutter SDK: `cross_file` (via `share_plus`/`share_plus_platform_interface`), `material_color_utilities` (Flutter SDK), `test_api` (Flutter SDK `flutter_test`). `xml` stays on the fleet override. The remaining actionable holds are direct dev dependencies, so align their floors with what resolves today: `build_runner ^2.17.2`, `coverage ^1.16.2`, and `zuraffa_mutation_gate ^0.12.0` (the last one was published after the survey; it is the only constraint-held upgrade still visible in the tree).

**Paths likely to change**:
- `pubspec.yaml`

**Verification to run**:
- `flutter pub get` (clean resolve)
- `flutter analyze --fatal-infos`
- `flutter test --concurrency=2`
- `dart run api_summary --check --allow-non-public-types`
- `flutter pub publish --dry-run`
- mutation gate diff-scope on the pubspec-only diff (expects no scoped file → skip)

## Risks & Considerations

- All edited constraints are `dev_dependencies`: no consumer of the published package sees them.
- `zuraffa_mutation_gate` 0.12.0 keeps the CLI flags the workflow uses (`--base/--head/--emit-changed-config`, `--scope/--run/--out`); the mutation job is diff-scoped, so a pubspec-only PR sweeps nothing.
- Windows-only CI lanes cannot run on the claiming hosts; nothing in this chore is Windows-specific.

## Open Questions

None.
