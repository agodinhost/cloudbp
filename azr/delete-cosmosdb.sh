# Deletes cosmosdb. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh azr delete cosmosdb
source "$(dirname "${BASH_SOURCE[0]}")/commons/commons-az-cosmosdb.sh"

az_preconditions
resources_load_rg

AZR_COSMOSDB="$(az_get_resource "cosmosdb.name")"
if [[ -z "${AZR_COSMOSDB}" ]]; then
    log "CosmosDB NOT FOUND in CloudBP-Resources.yaml - NOTHING TO DELETE"
else
    az_cosmosdb_delete "${AZR_COSMOSDB}"
fi

log "DONE."
