# Deletes storage-account. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete storage-account
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-storage-account.sh"

azrCheck
azrRegistry_rgLoad

AZURE_SA="$(azrRegistry_get "sa.name")"
if [[ -z "${AZURE_SA}" ]]; then
    log "Storage Account NOT FOUND in registry.yaml - NOTHING TO DELETE"
else
    az_storageaccount_delete "${AZURE_SA}"
fi

log "DONE."
