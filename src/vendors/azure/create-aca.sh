# Creates aca. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create aca
# Requires the Log Analytics workspace. Run `bash cloudbp.sh create otel` first.
source "$(dirname "${BASH_SOURCE[0]}")/commons/commons-az-aca.sh"

az_preconditions
az_registry_load_rg

az_registry_not_created "aca.environment.name" "Container Apps Environment"

# resource name = gAZ_APP_NAME + resource-type + gAZ_STAGE
AZURE_ACA="${gAZ_APP_NAME}-aca-${gAZ_STAGE}"
log "Container Apps Environment: ${AZURE_ACA}"
az_aca_create "${AZURE_ACA}"

log "DONE."
