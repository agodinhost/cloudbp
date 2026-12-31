# Creates keyVault. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create keyVault
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-keyVault.sh"

azrCreate_prepare "keyVault"
azrKeyVault_create gACTION_ARGS
log "DONE."
