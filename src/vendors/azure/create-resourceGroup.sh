# Creates resourceGroup. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create resourceGroup
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-resourceGroup.sh"

azrCheck
registry_appLoad

azrRegistry_not_created "rg.name" "Resource Group"

# resource name = g_APPNAME + resource-type + gCUR_STAGE
AZURE_RG="${g_APPNAME}-rg-${gCUR_STAGE}"
log "Resource Group: ${AZURE_RG}"
azrResourceGroup_create "${AZURE_RG}"
azrRegistry_once "rg.name" "${AZURE_RG}"

log "DONE."
