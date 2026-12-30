#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Selects the current vendor/provider in registry.yaml.
# Usage: cloudbp.sh select vendor <vendor>
# ---------------------------------------------------------------------------
source "$(dirname "${BASH_SOURCE[0]}")/../../commons.sh"

AZURE_VENDOR="${1:?Usage: cloudbp.sh select vendor <vendor>}"
AZURE_VENDOR="${AZURE_VENDOR,,}"

require_project_file "${gBLUEPRINT_FILE}"
if ! yq -e ".${AZURE_VENDOR}" "${gBLUEPRINT_FILE}" >/dev/null 2>&1; then
    error "Vendor '${AZURE_VENDOR}' has no configuration in blueprint.yaml"
fi

set_registry '.app.vendor' "${AZURE_VENDOR}"

log "Vendor: ${AZURE_VENDOR}."
log "DONE."
