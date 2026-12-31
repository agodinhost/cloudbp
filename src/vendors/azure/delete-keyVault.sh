# Deletes keyVault. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete keyVault
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-keyVault.sh"

azrCheck
azrRegistry_rgLoad

AZURE_KEYVAULT="$(azrRegistry_get "keyVault.name")"
if [[ -z "${AZURE_KEYVAULT}" ]]; then
    log "Key Vault NOT FOUND in registry.yaml - NOTHING TO DELETE"
else
    azrKeyVault_delete "${AZURE_KEYVAULT}"
fi

log "DONE."
