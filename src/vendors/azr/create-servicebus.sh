# Creates servicebus. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create servicebus
source "$(dirname "${BASH_SOURCE[0]}")/commons/commons-az-servicebus.sh"

az_preconditions
az_registry_load_rg

az_registry_not_created "servicebus.name" "Service Bus"

# resource name = gAZ_APP_NAME + resource-type + gAZ_STAGE
AZR_SBUS="${gAZ_APP_NAME}-servicebus-${gAZ_STAGE}"
log "Service Bus: ${AZR_SBUS}"
az_servicebus_create "${AZR_SBUS}"

log 'DONE.'
