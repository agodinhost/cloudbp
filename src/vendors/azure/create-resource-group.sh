# Creates resource-group. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create resource-group
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-resource-group.sh"

azrCheck
azrRegistry_appLoad

azrRegistry_not_created "rg.name" "Resource Group"

# resource name = gAZ_APP_NAME + resource-type + gAZ_STAGE
AZURE_RG="${gAZ_APP_NAME}-rg-${gAZ_STAGE}"
log "Resource Group: ${AZURE_RG}"
az_resourcegroup_create "${AZURE_RG}"
azrRegistry_once "rg.name" "${AZURE_RG}"

log "DONE."
