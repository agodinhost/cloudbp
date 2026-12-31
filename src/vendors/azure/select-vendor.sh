#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Selects the current vendor/provider in registry.yaml.
# Usage: cloudbp.sh select vendor <vendor>
# ---------------------------------------------------------------------------
source "$(dirname "${BASH_SOURCE[0]}")/../../commons.sh"

VENDOR="${1:?Usage: cloudbp.sh select vendor <vendor>}"
VENDOR="${VENDOR,,}"

file_mustExists "${gBLUEPRINT_FILE}"
if ! yq -e ".${VENDOR}" "${gBLUEPRINT_FILE}" >/dev/null 2>&1; then
    error "Vendor '${VENDOR}' has no configuration in blueprint.yaml"
fi

registry_set '.app.vendor' "${VENDOR}"

log "Vendor: ${VENDOR}."
log "DONE."
