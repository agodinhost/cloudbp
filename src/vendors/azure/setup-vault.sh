#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Sets the Key Vault secrets for the current vendor and stage.
# Usage: cloudbp.sh setup vault
# A stage value overrides the value key. Secret names use '-' instead of '_'.
# ---------------------------------------------------------------------------
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-keyVault.sh"

azrCheck
registry_appLoad

AZURE_VENDOR="$(registry_vendorGet)"
AZURE_VENDOR="${AZURE_VENDOR,,}"
AZURE_KV="$(azrRegistry_get 'keyvault.name')"
if [[ -z "${AZURE_KV}" ]]; then
    AZURE_KV="${g_APPNAME}-keyvault-${gCUR_STAGE}"
fi

log "Key Vault: ${AZURE_KV}."

ENTRIES="$(yaml_stage_entries "${gVAULT_FILE}" "[\"${AZURE_VENDOR}\",\"vault\"]" "${gCUR_STAGE}")"
SET_COUNT=0
SKIP_COUNT=0

while IFS=$'\t' read -r KEY VALUE _; do
    [[ -z "${KEY}" ]] && continue
    VALUE="$(registry_refResolve "${VALUE}")"
    if [[ -z "${VALUE}" ]]; then
        warn "Skipping vault key '${KEY}': no value for stage '${gCUR_STAGE}'."
        SKIP_COUNT=$((SKIP_COUNT + 1))
        continue
    fi
    SECRET_NAME="${KEY//_/-}"
    if [[ "${SECRET_NAME}" != "${KEY}" ]]; then
        log "Setting secret '${KEY}' as '${SECRET_NAME}' ..."
    else
        log "Setting secret '${KEY}' ..."
    fi
    azrKeyVault_secret_set "${AZURE_KV}" "${SECRET_NAME}" "${VALUE}"
    SET_COUNT=$((SET_COUNT + 1))
done <<< "${ENTRIES}"

log "DONE. Set: ${SET_COUNT}. Skipped: ${SKIP_COUNT}."
