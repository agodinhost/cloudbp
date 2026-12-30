# Deletes cosmosdb. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete cosmosdb
source "$(dirname "${BASH_SOURCE[0]}")/commons/commons-az-cosmosdb.sh"

az_preconditions
az_registry_load_rg

AZR_COSMOSDB="$(az_get_registry "cosmosdb.name")"
if [[ -z "${AZR_COSMOSDB}" ]]; then
    log "CosmosDB NOT FOUND in registry.yaml - NOTHING TO DELETE"
else
    az_cosmosdb_delete "${AZR_COSMOSDB}"
fi

log "DONE."
