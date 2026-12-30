# Creates storage-account. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create storage-account
source "$(dirname "${BASH_SOURCE[0]}")/commons/commons-az-storage-account.sh"

az_preconditions
az_registry_load_rg

az_registry_not_created "sa.name" "Storage Account"

# resource name = gAZ_APP_NAME + resource-type + gAZ_STAGE
AZURE_TMP="${gAZ_APP_NAME}-${gAZ_STAGE}"
AZURE_SA="$(az_storageaccount_name_generate "${AZURE_TMP}")"
if [[ -z "${AZURE_SA}" ]]; then
    error "Failed to generate a Storage Account NAME from '${AZURE_TMP}'"
fi
log "Storage Account: ${AZURE_SA}"
az_storageaccount_create "${AZURE_SA}"

log "DONE."
