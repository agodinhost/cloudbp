# Creates functionApps. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create functionApps
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-functionApps.sh"

azrCheck
azrRegistry_rgLoad

azrRegistry_not_created "function.name" "Function App"

# resource name = g_APPNAME + resource-type + gCUR_STAGE
AZURE_FUNCTION="${g_APPNAME}-function-${gCUR_STAGE}"
log "Function App: ${AZURE_FUNCTION}"
azrFunctionApps_create "${AZURE_FUNCTION}"

log "DONE."
