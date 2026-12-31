# Creates serviceBus. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create serviceBus
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-serviceBus.sh"

azrCheck
azrRegistry_rgLoad

azrRegistry_not_created "servicebus.name" "Service Bus"

# resource name = g_APPNAME + resource-type + gCUR_STAGE
AZURE_SBUS="${g_APPNAME}-servicebus-${gCUR_STAGE}"
log "Service Bus: ${AZURE_SBUS}"
azrServiceBus_create "${AZURE_SBUS}"

log 'DONE.'
