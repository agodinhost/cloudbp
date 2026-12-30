# Creates cosmosdb. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create cosmosdb
source "$(dirname "${BASH_SOURCE[0]}")/commons/commons-az-cosmosdb.sh"

az_preconditions
az_registry_load_rg

az_registry_not_created "cosmosdb.name" "CosmosDB"

# resource name = gAZ_APP_NAME + resource-type + gAZ_STAGE
AZURE_COSMOSDB="${gAZ_APP_NAME}-cosmosdb-${gAZ_STAGE}"
log "CosmosDB: ${AZURE_COSMOSDB}"
az_cosmosdb_create "${AZURE_COSMOSDB}"

log 'DONE.'
