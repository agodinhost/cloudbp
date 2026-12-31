# Creates resourceGroup. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create resourceGroup
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-resourceGroup.sh"

azrCreate_prepare "resourceGroup"
azrResourceGroup_create gACTION_ARGS
log "DONE."
