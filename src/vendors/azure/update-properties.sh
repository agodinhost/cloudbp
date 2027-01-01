#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Sets the app config values in App Configuration for the current vendor and stage.
# Usage: cloudbp.sh update properties
# The stage is the App Configuration label. A stage value overrides the value key.
# Values like "@resources:<path>" are read from registry.yaml.
# ---------------------------------------------------------------------------
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-appConfig.sh"

azr_check
registry_appLoad
APPCONFIG="$(azrRegistry_req "appConfig.name")"
log "App Configuration: ${APPCONFIG} (label '${gCUR_STAGE}')."

ENTRIES="$(yaml_stageEntries "${gPROPS_FILE}" "[\"${gCUR_VENDOR}\",\"properties\"]" "${gCUR_STAGE}")"
SET_COUNT=0
SKIP_COUNT=0

while IFS=$'\t' read -r KEY VALUE DESCRIPTION; do
    [[ -z "${KEY}" ]] && continue
    VALUE="$(registry_refResolve "${VALUE}")"
    if [[ -z "${VALUE}" ]]; then
        warn "Skipping property '${KEY}': no value for stage '${gCUR_STAGE}'."
        SKIP_COUNT=$((SKIP_COUNT + 1))
        continue
    fi
    log "Setting property '${KEY}' (label '${gCUR_STAGE}') ..."
    azrAppConfig_setKeyValue "${APPCONFIG}" "${KEY}" "${VALUE}" "${gCUR_STAGE}" "${DESCRIPTION}"
    SET_COUNT=$((SET_COUNT + 1))
done <<< "${ENTRIES}"

log "DONE. Set: ${SET_COUNT}. Skipped: ${SKIP_COUNT}."
