#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Selects the current stage of the current vendor/provider in registry.yaml.
# Usage: cloudbp.sh select stage <dev|hml|prd>
# ---------------------------------------------------------------------------
source "$(dirname "${BASH_SOURCE[0]}")/../../commons.sh"

STAGE="${1:?Usage: cloudbp.sh select stage <dev|hml|prd>}"
STAGE="${STAGE,,}"

stage_validate "${STAGE}"

VENDOR="$(registry_vendorGet)"
registry_set ".${VENDOR}.stage" "${STAGE}"

log "Vendor / Stage: ${VENDOR} / ${STAGE}."
log "DONE."
