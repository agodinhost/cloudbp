# Deletes serviceBus. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete serviceBus
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-serviceBus.sh"

azrCheck
azrRegistry_rgLoad

AZURE_SBUS="$(azrRegistry_get "serviceBus.name")"
if [[ -z "${AZURE_SBUS}" ]]; then
    log "Service Bus NOT FOUND in registry.yaml - NOTHING TO DELETE"
else
    azrServiceBus_delete "${AZURE_SBUS}"
fi

log "DONE."
