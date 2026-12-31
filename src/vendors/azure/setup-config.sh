#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Sets the app config values in App Configuration for the current vendor and stage.
# Usage: cloudbp.sh setup config
# The stage is the App Configuration label. A stage value overrides the value key.
# Values like "@resources:<path>" are read from registry.yaml.
# ---------------------------------------------------------------------------
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-appConfig.sh"

azrCheck
registry_appLoad

AZURE_VENDOR="$(registry_vendorGet)"
AZURE_VENDOR="${AZURE_VENDOR,,}"
AZURE_APPCONFIG="$(azrRegistry_get 'appConfig.name')"
if [[ -z "${AZURE_APPCONFIG}" ]]; then
    AZURE_APPCONFIG="${g_APPNAME}-appconfig-${gCUR_STAGE}"
fi

log "App Configuration: ${AZURE_APPCONFIG} (label '${gCUR_STAGE}')."

ENTRIES="$(yaml_stage_entries "${gCONFIG_FILE}" "[\"${AZURE_VENDOR}\",\"config\"]" "${gCUR_STAGE}")"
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
    azrAppConfig_set_kv "${AZURE_APPCONFIG}" "${KEY}" "${VALUE}" "${gCUR_STAGE}" "${DESCRIPTION}"
    SET_COUNT=$((SET_COUNT + 1))
done <<< "${ENTRIES}"

log "DONE. Set: ${SET_COUNT}. Skipped: ${SKIP_COUNT}."
