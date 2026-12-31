# Deletes cosmosdb. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete cosmosdb
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-cosmosdb.sh"

azrCheck
azrRegistry_rgLoad

AZURE_COSMOSDB="$(azrRegistry_get "cosmosdb.name")"
if [[ -z "${AZURE_COSMOSDB}" ]]; then
    log "CosmosDB NOT FOUND in registry.yaml - NOTHING TO DELETE"
else
    az_cosmosdb_delete "${AZURE_COSMOSDB}"
fi

log "DONE."
