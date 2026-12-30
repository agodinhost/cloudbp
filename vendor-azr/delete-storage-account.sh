# Deletes storage-account. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete storage-account
source "$(dirname "${BASH_SOURCE[0]}")/commons/commons-az-storage-account.sh"

az_preconditions
az_registry_load_rg

AZR_SA="$(az_get_registry "sa.name")"
if [[ -z "${AZR_SA}" ]]; then
    log "Storage Account NOT FOUND in registry.yaml - NOTHING TO DELETE"
else
    az_storageaccount_delete "${AZR_SA}"
fi

log "DONE."
