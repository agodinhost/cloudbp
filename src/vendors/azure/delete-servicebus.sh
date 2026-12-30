# Deletes servicebus. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete servicebus
source "$(dirname "${BASH_SOURCE[0]}")/commons/commons-az-servicebus.sh"

az_preconditions
az_registry_load_rg

AZURE_SBUS="$(az_get_registry "servicebus.name")"
if [[ -z "${AZURE_SBUS}" ]]; then
    log "Service Bus NOT FOUND in registry.yaml - NOTHING TO DELETE"
else
    az_servicebus_delete "${AZURE_SBUS}"
fi

log "DONE."
