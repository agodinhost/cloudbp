# Creates containerApps. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create containerApps
# Requires the Log Analytics workspace. Run `bash cloudbp.sh create openTelemetry` first.
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-containerApps.sh"

azrCheck
azrRegistry_rgLoad

azrRegistry_not_created "aca.environment.name" "Container Apps Environment"

# resource name = gAZ_APP_NAME + resource-type + gAZ_STAGE
AZURE_ACA="${gAZ_APP_NAME}-aca-${gAZ_STAGE}"
log "Container Apps Environment: ${AZURE_ACA}"
azrContainerApps_create "${AZURE_ACA}"

log "DONE."
