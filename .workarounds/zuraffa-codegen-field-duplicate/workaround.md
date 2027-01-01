# Workaround: zuraffa_codegen dev release with duplicate `Field` import blocks `zfa`

- Issue: arrrrny/zuraffa#2718
- Found: 2027-01-01, PR FIX task for arrrrny/zuraffa_intents#123 (CI run
  53096523632, jobs `zfa proof check` and `zfa tdd verify --branch`).

## Why

`zfa proof check` / `zfa tdd verify --branch` fail with ~34-40 identical analyzer
errors:

  'Field' is imported from both
  'package:code_builder/src/specs/field.dart' and
  'package:zorphy_annotation/src/query/field.dart'.

in the activated `zuraffa_codegen` package's own `lib/src/...` files. Reproduced
with the exact CI command (`dart pub global activate zuraffa_codegen <v>` then
`zfa proof check`) on 8.0.0-dev.52 (the workflow pin), 8.0.0-dev.72,
8.0.0-dev.73 and 8.0.0-dev.74. dev.52 also fails on a fresh CI runner (run
53096523632). A clean-cache dev.72 re-test (`dart pub cache repair` + repo
rebuild + fresh activate) still fails with 40 errors — the defect is not cache
pollution; it is in the published zuraffa_codegen source, and no dev version
tested fixes it.

## What (workaround)

None available in-repo: no zuraffa_codegen dev version passes the zfa checks, so
the workflow pin is left unchanged pending an upstream fix. The ubuntu publish
dry-run failure (separate root cause: `.specify/feature.json` checked-in-but-
gitignored) was fixed separately in 518f066 (untracked the file;
`flutter pub publish --dry-run` exits 0 with 0 warnings).

## Proper implementation

zuraffa_codegen fixes the duplicate `Field` import (issue #2718) and ships a clean
dev release; zuraffa_intents then pins that clean version matching the repo train
(8.0.0-dev.72) for both zfa jobs and removes this record.

## Exit criteria

`zfa proof check` and `zfa tdd verify --branch` pass against zuraffa_intents on
the 8.0.0-dev.72 train with a clean zuraffa_codegen build, and the blocker note in
ci.yml plus this doc are removed (or the pin updated to the clean version).
