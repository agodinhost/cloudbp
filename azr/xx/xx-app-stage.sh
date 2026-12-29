#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Changes the current stage of the current vendor/provider in registry.yaml.
# Usage: <stage:dev|hml|prd>
# ---------------------------------------------------------------------------
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/commons.sh"

AZR_STAGE="${1:?Usage: <stage:dev|hml|prd>}"

[[ -z "${AZR_STAGE}" ]] && AZR_STAGE=dev
validate_stage "${AZR_STAGE}"

AZR_VENDOR="$(get_vendor)"
set_registry ".${AZR_VENDOR}.stage" "${AZR_STAGE}"

log "Vendor / Stage: ${AZR_VENDOR} / ${AZR_STAGE}."
log "DONE."
