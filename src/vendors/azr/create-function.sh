# Creates function. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create function
source "$(dirname "${BASH_SOURCE[0]}")/commons/commons-az-function.sh"

az_preconditions
az_registry_load_rg

az_registry_not_created "function.name" "Function App"

# resource name = gAZ_APP_NAME + resource-type + gAZ_STAGE
AZR_FUNCTION="${gAZ_APP_NAME}-function-${gAZ_STAGE}"
log "Function App: ${AZR_FUNCTION}"
az_function_create "${AZR_FUNCTION}"

log "DONE."
