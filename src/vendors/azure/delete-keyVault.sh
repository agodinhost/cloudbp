# Deletes keyVault. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete keyVault
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-keyVault.sh"

azrDelete_prepare "keyVault"
azrKeyVault_delete actionArgs
log "DONE."
