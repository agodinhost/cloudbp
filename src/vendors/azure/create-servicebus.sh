# Creates servicebus. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create servicebus
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-servicebus.sh"

azrCheck
azrRegistry_rgLoad

azrRegistry_not_created "servicebus.name" "Service Bus"

# resource name = gAZ_APP_NAME + resource-type + gAZ_STAGE
AZURE_SBUS="${gAZ_APP_NAME}-servicebus-${gAZ_STAGE}"
log "Service Bus: ${AZURE_SBUS}"
az_servicebus_create "${AZURE_SBUS}"

log 'DONE.'
