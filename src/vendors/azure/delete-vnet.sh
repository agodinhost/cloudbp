# Deletes vnet. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete vnet
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-vnet.sh"

azrDelete_prepare "vnet"
azrVnet_delete gACTION_ARGS
log "DONE."
