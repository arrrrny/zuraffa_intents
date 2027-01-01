# WORKAROUND: pin zfa CLI zuraffa_codegen to 8.0.0-dev.70 (dev.52/72/74 don't compile)

- Status: active — pinned in .github/workflows/ci.yml (proof + tdd jobs)
- Opened: 2027-01-01, while fixing pool task ff240788 (PR fix/issue-63, arrrrny/zuraffa_intents#109);
  also recorded on master by pool task deebd534 (PR fix/issue-94, arrrrny/zuraffa_intents#127).

## Why (misfire + root cause)
`dart pub global activate zuraffa_codegen 8.0.0-dev.52` fails to compile:
Error: 'Field' is imported from both 'package:code_builder/src/specs/field.dart' and
'package:zorphy_annotation/src/query/field.dart' (e.g. lib/src/self_host/testing_factory_refresh_cycle.dart:470).
So every zfa command aborts before running, and the CI jobs `zfa proof check` and
`zfa tdd verify --branch` go red without auditing anything. dev.72/73/74 carry the same
ambiguous-import defect (zuraffa#2717). dev.70 activates clean and passes proof/tdd locally.
Tracked upstream: arrrrny/zuraffa#2718 (open, dev.52), arrrrny/zuraffa#2717 (closed, dev.72/74).

## What changed
- .github/workflows/ci.yml: both `proof` and `tdd` jobs activate zuraffa_codegen 8.0.0-dev.70 instead of
  8.0.0-dev.52, with a WORKAROUND(zfa-cli-dev52) comment pointing here.
- .workarounds/zfa-cli-dev52/workaround.md (this file).

## Proper implementation plan
When upstream publishes a zuraffa_codegen that compiles cleanly (non-dev or a fixed dev),
re-point both ci.yml pins to it, re-run `zfa proof check` + `zfa tdd verify --branch` to
confirm, and remove this workaround and the WORKAROUND markers.

## Issue
https://github.com/arrrrny/zuraffa/issues/2718

## Exit criteria
- A zuraffa_codegen release that is not a broken dev build is available (or #2718/#2717 close
  with a recommended good version) -> re-pin ci.yml to it and remove this workaround + markers.
- Re-verify proof/tdd with the new pin before removing the markers.
