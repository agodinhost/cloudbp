#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Changes the current vendor/provider in registry.yaml.
# Usage: <vendor:azr|aws|gcc>
# ---------------------------------------------------------------------------
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/commons.sh"

AZR_VENDOR="${1:?Usage: <vendor:azr|aws|gcc>}"
AZR_VENDOR="${AZR_VENDOR,,}"

require_project_file "${gBLUEPRINT_FILE}"
if ! yq -e ".${AZR_VENDOR}" "${gBLUEPRINT_FILE}" >/dev/null 2>&1; then
    error "Vendor '${AZR_VENDOR}' has no configuration in blueprint.yaml"
fi

set_registry '.app.vendor' "${AZR_VENDOR}"

log "Vendor: ${AZR_VENDOR}."
log "DONE."
