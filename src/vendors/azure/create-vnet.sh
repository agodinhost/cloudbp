# Creates vnet. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create vnet
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-vnet.sh"

azrCreate_prepare "vnet"
azrVnet_create actionArgs
log "DONE."
