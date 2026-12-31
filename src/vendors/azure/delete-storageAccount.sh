# Deletes storageAccount. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete storageAccount
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-storageAccount.sh"

azrDelete_prepare "storageAccount"
azrStorageAccount_delete gACTION_ARGS
log "DONE."
