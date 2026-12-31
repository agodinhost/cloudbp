# Deletes storageAccount. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete storageAccount
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-storageAccount.sh"

azrCheck
azrRegistry_rgLoad

AZURE_SA="$(azrRegistry_get "storageAccount.name")"
if [[ -z "${AZURE_SA}" ]]; then
    log "Storage Account NOT FOUND in registry.yaml - NOTHING TO DELETE"
else
    azrStorageAccount_delete "${AZURE_SA}"
fi

log "DONE."
