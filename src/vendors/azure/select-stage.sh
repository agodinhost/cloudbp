#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Selects the current stage of the current vendor/provider in registry.yaml.
# Usage: cloudbp.sh select stage <dev|hml|prd>
# ---------------------------------------------------------------------------
source "$(dirname "${BASH_SOURCE[0]}")/../../commons.sh"

AZURE_STAGE="${1:?Usage: cloudbp.sh select stage <dev|hml|prd>}"
AZURE_STAGE="${AZURE_STAGE,,}"

validate_stage "${AZURE_STAGE}"

AZURE_VENDOR="$(get_vendor)"
set_registry ".${AZURE_VENDOR}.stage" "${AZURE_STAGE}"

log "Vendor / Stage: ${AZURE_VENDOR} / ${AZURE_STAGE}."
log "DONE."
