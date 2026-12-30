#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Sets the app config values in App Configuration for the current vendor and stage.
# Usage: cloudbp.sh setup config
# The stage is the App Configuration label. A stage value overrides the value key.
# Values like "@resources:<path>" are read from registry.yaml.
# ---------------------------------------------------------------------------
source "$(dirname "${BASH_SOURCE[0]}")/commons/commons-az-appconfig.sh"

az_preconditions
az_registry_load_app

AZR_VENDOR="$(get_vendor)"
AZR_VENDOR="${AZR_VENDOR,,}"
AZR_APPCONFIG="$(az_get_registry 'appconfig.name')"
if [[ -z "${AZR_APPCONFIG}" ]]; then
    AZR_APPCONFIG="${gAZ_APP_NAME}-appconfig-${gAZ_STAGE}"
fi

log "App Configuration: ${AZR_APPCONFIG} (label '${gAZ_STAGE}')."

ENTRIES="$(yaml_stage_entries "${gCONFIG_FILE}" "[\"${AZR_VENDOR}\",\"config\"]" "${gAZ_STAGE}")"
SET_COUNT=0
SKIP_COUNT=0

while IFS=$'\t' read -r KEY VALUE DESCRIPTION; do
    [[ -z "${KEY}" ]] && continue
    VALUE="$(resolve_value_ref "${VALUE}")"
    if [[ -z "${VALUE}" ]]; then
        warn "Skipping config '${KEY}': no value for stage '${gAZ_STAGE}'."
        SKIP_COUNT=$((SKIP_COUNT + 1))
        continue
    fi
    log "Setting config '${KEY}' (label '${gAZ_STAGE}') ..."
    az_appconfig_set_kv "${AZR_APPCONFIG}" "${KEY}" "${VALUE}" "${gAZ_STAGE}" "${DESCRIPTION}"
    SET_COUNT=$((SET_COUNT + 1))
done <<< "${ENTRIES}"

log "DONE. Set: ${SET_COUNT}. Skipped: ${SKIP_COUNT}."
