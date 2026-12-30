#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Sets the feature flags in App Configuration for the current vendor and stage.
# Usage: cloudbp.sh setup features
# The stage is the App Configuration label. A stage value overrides the value key.
# Each value is true or false.
# ---------------------------------------------------------------------------
source "$(dirname "${BASH_SOURCE[0]}")/commons/commons-az-appconfig.sh"

az_preconditions
az_registry_load_app

AZURE_VENDOR="$(get_vendor)"
AZURE_VENDOR="${AZURE_VENDOR,,}"
AZURE_APPCONFIG="$(az_get_registry 'appconfig.name')"
if [[ -z "${AZURE_APPCONFIG}" ]]; then
    AZURE_APPCONFIG="${gAZ_APP_NAME}-appconfig-${gAZ_STAGE}"
fi

log "App Configuration: ${AZURE_APPCONFIG} (label '${gAZ_STAGE}')."

ENTRIES="$(yaml_stage_entries "${gCONFIG_FILE}" "[\"${AZURE_VENDOR}\",\"features\"]" "${gAZ_STAGE}")"
SET_COUNT=0
SKIP_COUNT=0

while IFS=$'\t' read -r KEY VALUE DESCRIPTION; do
    [[ -z "${KEY}" ]] && continue
    case "${VALUE,,}" in
        true|false)
            ;;
        "")
            warn "Skipping feature '${KEY}': no value for stage '${gAZ_STAGE}'."
            SKIP_COUNT=$((SKIP_COUNT + 1))
            continue
            ;;
        *)
            warn "Skipping feature '${KEY}': value '${VALUE}' is not true or false."
            SKIP_COUNT=$((SKIP_COUNT + 1))
            continue
            ;;
    esac
    log "Setting feature '${KEY}' = ${VALUE} (label '${gAZ_STAGE}') ..."
    az_appconfig_set_feature "${AZURE_APPCONFIG}" "${KEY}" "${VALUE}" "${gAZ_STAGE}" "${DESCRIPTION}"
    SET_COUNT=$((SET_COUNT + 1))
done <<< "${ENTRIES}"

log "DONE. Set: ${SET_COUNT}. Skipped: ${SKIP_COUNT}."
