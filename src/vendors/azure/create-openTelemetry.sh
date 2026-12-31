# Creates openTelemetry. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create openTelemetry
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-openTelemetry.sh"

azrCheck
azrRegistry_rgLoad

azrRegistry_not_created "otel.workspace.name" "Log Analytics workspace"

# resource name = gAZ_APP_NAME + resource-type + gAZ_STAGE
AZURE_WORKSPACE="${gAZ_APP_NAME}-log-${gAZ_STAGE}"
AZURE_APPINSIGHTS="${gAZ_APP_NAME}-appi-${gAZ_STAGE}"
log "Log Analytics workspace: ${AZURE_WORKSPACE}"
log "Application Insights: ${AZURE_APPINSIGHTS}"
azrOpenTelemetry_create "${AZURE_WORKSPACE}" "${AZURE_APPINSIGHTS}"

log "DONE."
