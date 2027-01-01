# WORKAROUND: zfa gates blocked by zuraffa_codegen dev-build duplicate `Field` import

- **Why:** the CI `zfa proof check` and `zfa tdd verify --branch` jobs activate a
  pinned `zuraffa_codegen`; that dev build does not compile, so both gates fail
  before running any check. `zuraffa_codegen` 8.0.0-dev.52 (the pin this repo
  used), and also dev.53/65/72/74, fail with:

      Error: 'Field' is imported from both
      'package:code_builder/src/specs/field.dart' and
      'package:zorphy_annotation/src/query/field.dart'.

  The self-host emission sources import both `code_builder` and
  `zorphy_annotation`'s `Field`, which collide in those builds.
  8.0.0-dev.70 compiles and both zfa gates pass.

- **What:** `.github/workflows/ci.yml` pins `zuraffa_codegen 8.0.0-dev.70`
  instead of the broken dev.52 in both the `zfa proof check` and
  `zfa tdd verify --branch` jobs, with inline `WORKAROUND(...)` comments at
  both pin sites. No repo source behavior is changed.

- **Upstream tracking:** arrrrny/zuraffa#2718 (dev.52 broken) and
  arrrrny/zuraffa#2719 (zfa build fails). zuraffa_codegen lives at
  github.com/arrrrny/zuraffa_codegen.

- **Proper implementation plan:** once zuraffa_codegen fixes the duplicate
  `Field` import (or ships one coherent version on the current train), repin
  the workflow to that version and delete this workaround.

- **Exit criteria:** upstream ships a compiling zuraffa_codegen and the zfa
  gates pass on it; then remove the `WORKAROUND(...)` comments and this
  `.workarounds/` entry and repin to the fixed version, re-running
  `zfa proof check` and `zfa tdd verify --branch` green.