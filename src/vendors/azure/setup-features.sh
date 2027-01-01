#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Sets the feature flags in App Configuration for the current vendor and stage.
# Usage: cloudbp.sh setup features
# The stage is the App Configuration label. A stage value overrides the value key.
# Each value is true or false.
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

ENTRIES="$(yaml_stageEntries "${gCONFIG_FILE}" "[\"${VENDOR}\",\"features\"]" "${gCUR_STAGE}")"
SET_COUNT=0
SKIP_COUNT=0

while IFS=$'\t' read -r KEY VALUE DESCRIPTION; do
    [[ -z "${KEY}" ]] && continue
    case "${VALUE,,}" in
        true|false)
            ;;
        "")
            warn "Skipping feature '${KEY}': no value for stage '${gCUR_STAGE}'."
            SKIP_COUNT=$((SKIP_COUNT + 1))
            continue
            ;;
        *)
            warn "Skipping feature '${KEY}': value '${VALUE}' is not true or false."
            SKIP_COUNT=$((SKIP_COUNT + 1))
            continue
            ;;
    esac
    log "Setting feature '${KEY}' = ${VALUE} (label '${gCUR_STAGE}') ..."
    azrAppConfig_setFeatureValue "${APPCONFIG}" "${KEY}" "${VALUE}" "${gCUR_STAGE}" "${DESCRIPTION}"
    SET_COUNT=$((SET_COUNT + 1))
done <<< "${ENTRIES}"

log "DONE. Set: ${SET_COUNT}. Skipped: ${SKIP_COUNT}."
