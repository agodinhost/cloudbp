# Creates storageAccount. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create storageAccount
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-storageAccount.sh"

azrCreate_prepare "storageAccount"

# Storage Account names allow only lowercase letters and numbers.
TMP="${gAPP_NAME}-${gACTION_ARGS[2]}-${gCUR_STAGE}"
SA="$(azrStorageAccount_nameGenerate "${TMP}")"
if [[ -z "${SA}" ]]; then
    error "Failed to generate a Storage Account NAME from '${TMP}'"
fi
gACTION_ARGS[3]="${SA}"

azrStorageAccount_create gACTION_ARGS
log "DONE."
