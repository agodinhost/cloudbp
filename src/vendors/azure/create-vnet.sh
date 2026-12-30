# Creates vnet. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create vnet
source "$(dirname "${BASH_SOURCE[0]}")/commons/commons-az-vnet.sh"

az_preconditions
az_registry_load_rg

az_registry_not_created "vnet.name" "Virtual Network"

# resource name = gAZ_APP_NAME + resource-type + gAZ_STAGE
AZURE_VNET="${gAZ_APP_NAME}-vnet-${gAZ_STAGE}"
log "Virtual Network: ${AZURE_VNET}"
az_vnet_create "${AZURE_VNET}"

log "DONE."
