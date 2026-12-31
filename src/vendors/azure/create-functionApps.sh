# Creates functionApps. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create functionApps
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-functionApps.sh"

azrCheck
azrRegistry_rgLoad

azrRegistry_not_created "function.name" "Function App"

# resource name = gAZ_APP_NAME + resource-type + gAZ_STAGE
AZURE_FUNCTION="${gAZ_APP_NAME}-function-${gAZ_STAGE}"
log "Function App: ${AZURE_FUNCTION}"
azrFunctionApps_create "${AZURE_FUNCTION}"

log "DONE."
