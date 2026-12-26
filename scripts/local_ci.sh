#!/usr/bin/env bash
# local_ci.sh — run THIS repo's GitHub Actions workflows through zuraffa_ci.
#
# Standardized (issue #48): the gate is the shared zuraffa_ci engine. This
# wrapper pins the engine, guards it with the canonical scripts/zci_engine.sh,
# and delegates to `zuraffa_ci:local_ci` — the same engine CI uses via the
# reusable federated-plugin workflow — so the local gate cannot drift from the
# hosted one. Exit 2 when no satisfying engine can be activated (the guard's
# remedy is printed); otherwise the engine runs the workflow's jobs.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PATH="${PUB_CACHE:-$HOME/.pub-cache}/bin:$PATH"
export PATH
: "${ZURAFFA_CI_VERSION:=^1.5.7}"
export ZURAFFA_CI_VERSION

# Canonical guard: activates/verifies a zuraffa_ci engine satisfying the pin.
. "$ROOT_DIR/scripts/zci_engine.sh"
zci_engine_guard || exit 2
cd "$ROOT_DIR"
exec dart pub global run zuraffa_ci:local_ci --repo "$ROOT_DIR" "$@"
