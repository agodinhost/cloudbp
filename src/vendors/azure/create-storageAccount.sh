# Creates storageAccount. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create storageAccount
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-storageAccount.sh"
azrCreate_prepare "storageAccount"
azrSpecial_namePrepare gACTION_ARGS
azrStorageAccount_create gACTION_ARGS
log "DONE."