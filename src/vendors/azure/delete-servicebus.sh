# Deletes servicebus. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete servicebus
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-servicebus.sh"

azrCheck
azrRegistry_rgLoad

AZURE_SBUS="$(azrRegistry_get "servicebus.name")"
if [[ -z "${AZURE_SBUS}" ]]; then
    log "Service Bus NOT FOUND in registry.yaml - NOTHING TO DELETE"
else
    az_servicebus_delete "${AZURE_SBUS}"
fi

log "DONE."
