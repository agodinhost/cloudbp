# Creates otel. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create otel
source "$(dirname "${BASH_SOURCE[0]}")/commons/commons-az-otel.sh"

az_preconditions
az_registry_load_rg

az_registry_not_created "otel.workspace.name" "Log Analytics workspace"

# resource name = gAZ_APP_NAME + resource-type + gAZ_STAGE
AZURE_WORKSPACE="${gAZ_APP_NAME}-log-${gAZ_STAGE}"
AZURE_APPINSIGHTS="${gAZ_APP_NAME}-appi-${gAZ_STAGE}"
log "Log Analytics workspace: ${AZURE_WORKSPACE}"
log "Application Insights: ${AZURE_APPINSIGHTS}"
az_otel_create "${AZURE_WORKSPACE}" "${AZURE_APPINSIGHTS}"

log "DONE."
