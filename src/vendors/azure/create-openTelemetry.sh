# Creates openTelemetry. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create openTelemetry
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-openTelemetry.sh"

azrCheck
azrRegistry_rgLoad

azrRegistry_not_created "otel.workspace.name" "Log Analytics workspace"

# resource name = g_APPNAME + resource-type + gCUR_STAGE
AZURE_WORKSPACE="${g_APPNAME}-log-${gCUR_STAGE}"
AZURE_APPINSIGHTS="${g_APPNAME}-appi-${gCUR_STAGE}"
log "Log Analytics workspace: ${AZURE_WORKSPACE}"
log "Application Insights: ${AZURE_APPINSIGHTS}"
azrOpenTelemetry_create "${AZURE_WORKSPACE}" "${AZURE_APPINSIGHTS}"

log "DONE."
