# Creates cosmosdb. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh azr create cosmosdb
source "$(dirname "${BASH_SOURCE[0]}")/commons/commons-az-cosmosdb.sh"

az_preconditions
resources_load_rg

az_resource_not_created "cosmosdb.name" "CosmosDB"

# resource name = gAZ_APP_NAME + resource-type + gAZ_STAGE
AZR_COSMOSDB="${gAZ_APP_NAME}-cosmosdb-${gAZ_STAGE}"
log "CosmosDB: ${AZR_COSMOSDB}"
az_cosmosdb_create "${AZR_COSMOSDB}"

log 'DONE.'
