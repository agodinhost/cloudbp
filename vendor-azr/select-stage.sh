#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Selects the current stage of the current vendor/provider in registry.yaml.
# Usage: cloudbp.sh select stage <dev|hml|prd>
# ---------------------------------------------------------------------------
source "$(dirname "${BASH_SOURCE[0]}")/../lib/commons.sh"

AZR_STAGE="${1:?Usage: cloudbp.sh select stage <dev|hml|prd>}"
AZR_STAGE="${AZR_STAGE,,}"

validate_stage "${AZR_STAGE}"

AZR_VENDOR="$(get_vendor)"
set_registry ".${AZR_VENDOR}.stage" "${AZR_STAGE}"

log "Vendor / Stage: ${AZR_VENDOR} / ${AZR_STAGE}."
log "DONE."
