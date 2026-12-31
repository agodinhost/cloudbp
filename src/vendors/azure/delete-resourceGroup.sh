# Deletes resourceGroup. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete resourceGroup
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-resourceGroup.sh"

azrDelete_prepare "resourceGroup"
azrResourceGroup_delete gACTION_ARGS
log "DONE."
