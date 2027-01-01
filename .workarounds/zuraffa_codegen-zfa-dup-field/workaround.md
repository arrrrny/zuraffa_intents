# Workaround: pin zfa CLI zuuraffa_codegen to 8.0.0-dev.71 (dup-Field build break in 8.0.0-dev.52/72/73/74)

- **Slug**: `zuraffa_codegen-zfa-dup-field`
- **Opened**: 2027-01-01
- **Opened by**: forklift pool lane (task c9f8915a-ce39-45b0-a83e-0719c6ec00d8, PR FIX 115)

## Why (misfire + root cause)

CI jobs `zfa proof check` and `zfa tdd verify --branch` on
arrrrny/zuraffa_intents#115 (branch `fix/issue-91`, run 53093854957) fail because the
workflow activates `zuraffa_codegen 8.0.0-dev.52`, whose self-host build fails to
compile with a duplicate `Field` import:

```
Error: 'Field' is imported from both 'package:code_builder/src/specs/field.dart'
  and 'package:zorphy_annotation/src/query/field.dart'.
```

Root cause: the `self_host` / `di_bootstrap` factories import both
`code_builder`'s `Field` and `zorphy_annotation`'s `Field` unqualified into one
library scope. Present in zuuraffa_codegen **8.0.0-dev.52, 8.0.0-dev.72, .73, .74**;
absent in **8.0.0-dev.70/.71** and fixed in **master** (unpublished).

This is an upstream zuraffa_codegen defect, not a zuuraffa_intents source bug.

## What (files/symbols changed)

- `.github/workflows/ci.yml` — both "Install the zfa CLI" steps:
  `zuraffa_codegen 8.0.0-dev.52` → `8.0.0-dev.71`, with inline
  `WORKAROUND(zuraffa_codegen-zfa-dup-field): ...` comment.
  (No zuuraffa_intents source change; the package does not depend on
  zuuraffa_codegen — the zfa CLI is a CI-activated tool.)

## Opened GitHub issue

https://github.com/arrrrny/zuraffa_codegen/issues/2669
(dup `Field` import blocks the zuuraffa_codegen self-host / zfa build in
8.0.0-dev.52/72/73/74; fixed in master, awaiting republish.)

## Proper implementation plan

1. arrrrny/zuraffa_codegen fixes the duplicate `Field` import (master already
   clean) and publishes a fixed dev version (≥ 8.0.0-dev.75).
2. Update `.github/workflows/ci.yml` to pin the zfa CLI to that fixed version
   (ideally the dev.72+ train the repo aligns to).
3. Delete this `.workarounds/<slug>/` directory and the inline
   `WORKAROUND(...)` comment from ci.yml.

## Exit criteria

- A zuuraffa_codegen release ≥ 8.0.0-dev.75 (or the dev.72 train once fixed)
  activates and builds cleanly (`zfa proof check` + `zfa tdd verify` green),
  and ci.yml pins to it; the WORKAROUND marker and this record are removed.

## Verification while pinned to 8.0.0-dev.71

- `zfa proof check` → PASS (receipts clean, 0 errors/warnings).
- `zfa tdd verify --branch --base origin/master` → PASS (1/1 test-first).
- `dart run api_summary --check --allow-non-public-types` → exit 0.
- `flutter pub publish --dry-run` → exit 0, 0 warnings (after untracking
  machine-local `.specify/feature.json`).