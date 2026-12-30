# Creates resource-group. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create resource-group
source "$(dirname "${BASH_SOURCE[0]}")/commons/commons-az-resource-group.sh"

az_preconditions
az_registry_load_app

az_registry_not_created "rg.name" "Resource Group"

# resource name = gAZ_APP_NAME + resource-type + gAZ_STAGE
AZURE_RG="${gAZ_APP_NAME}-rg-${gAZ_STAGE}"
log "Resource Group: ${AZURE_RG}"
az_resourcegroup_create "${AZURE_RG}"
az_set_registry_once "rg.name" "${AZURE_RG}"

log "DONE."
