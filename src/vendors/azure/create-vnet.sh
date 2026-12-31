# Creates vnet. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create vnet
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-vnet.sh"

azrCheck
azrRegistry_rgLoad

azrRegistry_not_created "vnet.name" "Virtual Network"

# resource name = g_APPNAME + resource-type + gCUR_STAGE
AZURE_VNET="${g_APPNAME}-vnet-${gCUR_STAGE}"
log "Virtual Network: ${AZURE_VNET}"
azrVnet_create "${AZURE_VNET}"

log "DONE."
