# Deletes cosmosdb. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete cosmosdb
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-cosmosdb.sh"

azrDelete_prepare "cosmosdb"
azrCosmosdb_delete gACTION_ARGS
log "DONE."
