# Creates containerApps. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create containerApps
# Requires the Log Analytics workspace. Run `bash cloudbp.sh create openTelemetry` first.
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-containerApps.sh"

azrCheck
azrRegistry_rgLoad

azrRegistry_not_created "aca.environment.name" "Container Apps Environment"

# resource name = g_APPNAME + resource-type + gCUR_STAGE
AZURE_ACA="${g_APPNAME}-aca-${gCUR_STAGE}"
log "Container Apps Environment: ${AZURE_ACA}"
azrContainerApps_create "${AZURE_ACA}"

log "DONE."
