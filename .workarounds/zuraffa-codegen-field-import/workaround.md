# WORKAROUND: pin zuraffa_codegen 8.0.0-dev.71 — dev.72/74 do not build (ambiguous `Field` import)

- Slug: zuraffa-codegen-field-import
- Opened: 2027-01-01
- GitHub issue: https://github.com/arrrrny/zuraffa/issues/2716 (related: #2721, #2719)

## Why (misfire + root cause)

CI jobs `zfa proof check` and `zfa tdd verify --branch` on arrrrny/zuraffa_intents
PR #125 (run 53157117390) fail at the `Install the zfa CLI` step:
`dart pub global activate zuraffa_codegen 8.0.0-dev.52` exits 1 with
`'Field' is imported from both 'package:code_builder/src/specs/field.dart' and
'package:zorphy_annotation/src/query/field.dart'` (34 collisions) in
`lib/src/self_host/testing_factory_*.dart`, so neither job reaches its verify.

Root cause: zuraffa_codegen 8.0.0-dev.52/72/74 `self_host`/builder sources import
`Field` unqualified from both `code_builder` and `zorphy_annotation`, which
collide under zorphy_annotation 3.11.9. dev.70/dev.71 build cleanly (0
collisions) — the 72/74 break is a regression of the dev.70 fix, tracked upstream
in #2716 (fresh reproduction commented there; dev.70/71 activate OK, 72/74 do not).

## What (files/lines/symbols changed)

- `.github/workflows/ci.yml` lines 158 and 187 (the `Install the zfa CLI` step in
  both the `zfa proof check` and `zfa tdd verify --branch` jobs):
  `zuraffa_codegen 8.0.0-dev.52` -> `8.0.0-dev.71`, plus an inline
  `WORKAROUND(zuraffa-codegen-field-import): ...` comment at each site.
- No source/test changes. The repo's tests and the `test (ubuntu-latest)` job are
  unaffected (already green on 8ed1e2a).

## Verification (local, isolated PUB_CACHE — host global zfa untouched)

- `zfa proof check` with dev.71 on the zuraffa_core 8.0.0-dev.75-resolving tree
  -> PASS (0 errors, 0 warnings).
- `zfa tdd verify --branch --base origin/master` with dev.71 -> exit 0
  (PASS_WITH_GAPS: issue-99 commit 9ed0a00 carries test+code in one commit —
  pre-existing, exit 0, not a CI failure, not touched here).

## Proper implementation plan / exit criteria

When zuraffa_codegen publishes a dev whose `self_host`/builder no longer has the
ambiguous `Field` import (fixes #2716) and `dart pub global activate
zuraffa_codegen <that dev>` succeeds with 0 collisions:

1. Bump both ci.yml pins from 8.0.0-dev.71 to that fixed dev.
2. Remove the two inline `WORKAROUND(...)` comments.
3. Delete this `.workarounds/zuraffa-codegen-field-import/` directory.
4. Re-run `zfa proof check` and `zfa tdd verify --branch --base origin/master` green.
