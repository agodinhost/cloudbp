#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Sets the Key Vault secrets for the current vendor and stage.
# Usage: cloudbp.sh setup vault
# A stage value overrides the value key. Secret names use '-' instead of '_'.
# ---------------------------------------------------------------------------
source "$(dirname "${BASH_SOURCE[0]}")/commons/commons-az-keyvault.sh"

az_preconditions
az_registry_load_app

AZURE_VENDOR="$(get_vendor)"
AZURE_VENDOR="${AZURE_VENDOR,,}"
AZURE_KV="$(az_get_registry 'keyvault.name')"
if [[ -z "${AZURE_KV}" ]]; then
    AZURE_KV="${gAZ_APP_NAME}-keyvault-${gAZ_STAGE}"
fi

log "Key Vault: ${AZURE_KV}."

ENTRIES="$(yaml_stage_entries "${gVAULT_FILE}" "[\"${AZURE_VENDOR}\",\"vault\"]" "${gAZ_STAGE}")"
SET_COUNT=0
SKIP_COUNT=0

while IFS=$'\t' read -r KEY VALUE _; do
    [[ -z "${KEY}" ]] && continue
    VALUE="$(resolve_value_ref "${VALUE}")"
    if [[ -z "${VALUE}" ]]; then
        warn "Skipping vault key '${KEY}': no value for stage '${gAZ_STAGE}'."
        SKIP_COUNT=$((SKIP_COUNT + 1))
        continue
    fi
    SECRET_NAME="${KEY//_/-}"
    if [[ "${SECRET_NAME}" != "${KEY}" ]]; then
        log "Setting secret '${KEY}' as '${SECRET_NAME}' ..."
    else
        log "Setting secret '${KEY}' ..."
    fi
    az_keyvault_secret_set "${AZURE_KV}" "${SECRET_NAME}" "${VALUE}"
    SET_COUNT=$((SET_COUNT + 1))
done <<< "${ENTRIES}"

log "DONE. Set: ${SET_COUNT}. Skipped: ${SKIP_COUNT}."
