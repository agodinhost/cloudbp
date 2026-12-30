# Creates storage-account. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create storage-account
source "$(dirname "${BASH_SOURCE[0]}")/commons/commons-az-storage-account.sh"

az_preconditions
az_registry_load_rg

az_registry_not_created "sa.name" "Storage Account"

# resource name = gAZ_APP_NAME + resource-type + gAZ_STAGE
AZR_TMP="${gAZ_APP_NAME}-${gAZ_STAGE}"
AZR_SA="$(az_storageaccount_name_generate "${AZR_TMP}")"
if [[ -z "${AZR_SA}" ]]; then
    error "Failed to generate a Storage Account NAME from '${AZR_TMP}'"
fi
log "Storage Account: ${AZR_SA}"
az_storageaccount_create "${AZR_SA}"

log "DONE."
