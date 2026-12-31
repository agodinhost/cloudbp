# Deletes aca. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete aca
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-aca.sh"

azrCheck
azrRegistry_rgLoad

AZURE_ACA="$(azrRegistry_get "aca.environment.name")"
if [[ -z "${AZURE_ACA}" ]]; then
    log "Container Apps Environment NOT FOUND in registry.yaml - NOTHING TO DELETE"
else
    az_aca_delete "${AZURE_ACA}"
fi

log "DONE."
