# Creates storageAccount. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create storageAccount
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-storageAccount.sh"

azrCreate_prepare "storageAccount"

# Storage Account names allow only lowercase letters and numbers.
AZURE_TMP="${g_APPNAME}-${actionArgs[2]}-${gCUR_STAGE}"
AZURE_SA="$(azrStorageAccount_name_generate "${AZURE_TMP}")"
if [[ -z "${AZURE_SA}" ]]; then
    error "Failed to generate a Storage Account NAME from '${AZURE_TMP}'"
fi
actionArgs[3]="${AZURE_SA}"

azrStorageAccount_create actionArgs
log "DONE."
