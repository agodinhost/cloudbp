# Creates cosmosdb. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create cosmosdb
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-cosmosdb.sh"

azrCheck
azrRegistry_rgLoad

azrRegistry_not_created "cosmosdb.name" "CosmosDB"

# resource name = g_APPNAME + resource-type + gCUR_STAGE
AZURE_COSMOSDB="${g_APPNAME}-cosmosdb-${gCUR_STAGE}"
log "CosmosDB: ${AZURE_COSMOSDB}"
azrCosmosdb_create "${AZURE_COSMOSDB}"

log 'DONE.'
