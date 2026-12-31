# Creates cosmosdb. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create cosmosdb
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-cosmosdb.sh"

azrCheck
azrRegistry_rgLoad

azrRegistry_not_created "cosmosdb.name" "CosmosDB"

# resource name = gAZ_APP_NAME + resource-type + gAZ_STAGE
AZURE_COSMOSDB="${gAZ_APP_NAME}-cosmosdb-${gAZ_STAGE}"
log "CosmosDB: ${AZURE_COSMOSDB}"
azrCosmosdb_create "${AZURE_COSMOSDB}"

log 'DONE.'
