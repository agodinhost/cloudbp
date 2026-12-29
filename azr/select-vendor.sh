#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Selects the current vendor/provider in registry.yaml.
# Usage: cloudbp.sh select vendor <vendor>
# ---------------------------------------------------------------------------
source "$(dirname "${BASH_SOURCE[0]}")/../lib/commons.sh"

AZR_VENDOR="${1:?Usage: cloudbp.sh select vendor <vendor>}"
AZR_VENDOR="${AZR_VENDOR,,}"

require_project_file "${gBLUEPRINT_FILE}"
if ! yq -e ".${AZR_VENDOR}" "${gBLUEPRINT_FILE}" >/dev/null 2>&1; then
    error "Vendor '${AZR_VENDOR}' has no configuration in blueprint.yaml"
fi

set_registry '.app.vendor' "${AZR_VENDOR}"

log "Vendor: ${AZR_VENDOR}."
log "DONE."
