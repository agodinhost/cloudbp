# Creates storageAccount. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create storageAccount
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-storageAccount.sh"

azrCheck
azrRegistry_rgLoad

azrRegistry_not_created "sa.name" "Storage Account"

# resource name = gAZ_APP_NAME + resource-type + gAZ_STAGE
AZURE_TMP="${gAZ_APP_NAME}-${gAZ_STAGE}"
AZURE_SA="$(azrStorageAccount_name_generate "${AZURE_TMP}")"
if [[ -z "${AZURE_SA}" ]]; then
    error "Failed to generate a Storage Account NAME from '${AZURE_TMP}'"
fi
log "Storage Account: ${AZURE_SA}"
azrStorageAccount_create "${AZURE_SA}"

log "DONE."
