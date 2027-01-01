#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Sets the app config values in App Configuration for the current vendor and stage.
# Usage: cloudbp.sh setup config
# The stage is the App Configuration label. A stage value overrides the value key.
# Values like "@resources:<path>" are read from registry.yaml.
# ---------------------------------------------------------------------------
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-appConfig.sh"

azr_check
registry_appLoad

VENDOR="$(registry_vendorGet)"
VENDOR="${VENDOR,,}"
APPCONFIG="$(azrRegistry_get "$(azrSchema_get 'registryKeys.appConfigName')")"
if [[ -z "${APPCONFIG}" ]]; then
    APPCONFIG="${gAPP_NAME}-$(azrSchema_get 'appConfig.shortName')-${gCUR_STAGE}"
fi

log "App Configuration: ${APPCONFIG} (label '${gCUR_STAGE}')."

ENTRIES="$(yaml_stageEntries "${gCONFIG_FILE}" "[\"${VENDOR}\",\"config\"]" "${gCUR_STAGE}")"
SET_COUNT=0
SKIP_COUNT=0

while IFS=$'\t' read -r KEY VALUE DESCRIPTION; do
    [[ -z "${KEY}" ]] && continue
    VALUE="$(registry_refResolve "${VALUE}")"
    if [[ -z "${VALUE}" ]]; then
        warn "Skipping config '${KEY}': no value for stage '${gCUR_STAGE}'."
        SKIP_COUNT=$((SKIP_COUNT + 1))
        continue
    fi
    log "Setting config '${KEY}' (label '${gCUR_STAGE}') ..."
    azrAppConfig_setKeyValue "${APPCONFIG}" "${KEY}" "${VALUE}" "${gCUR_STAGE}" "${DESCRIPTION}"
    SET_COUNT=$((SET_COUNT + 1))
done <<< "${ENTRIES}"

log "DONE. Set: ${SET_COUNT}. Skipped: ${SKIP_COUNT}."
