# Deletes keyvault. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete keyvault
source "$(dirname "${BASH_SOURCE[0]}")/commons/commons-az-keyvault.sh"

az_preconditions
az_registry_load_rg

AZURE_KEYVAULT="$(az_get_registry "keyvault.name")"
if [[ -z "${AZURE_KEYVAULT}" ]]; then
    log "Key Vault NOT FOUND in registry.yaml - NOTHING TO DELETE"
else
    az_keyvault_delete "${AZURE_KEYVAULT}"
fi

log "DONE."
