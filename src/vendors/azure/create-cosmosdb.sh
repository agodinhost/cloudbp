# Creates cosmosdb. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create cosmosdb
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-cosmosdb.sh"

azrCreate_prepare "cosmosdb"
azrCosmosdb_create gACTION_ARGS
log 'DONE.'
