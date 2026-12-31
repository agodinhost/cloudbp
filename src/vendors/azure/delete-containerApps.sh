# Deletes containerApps. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete containerApps
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-containerApps.sh"

azrCheck
azrRegistry_rgLoad

AZURE_ACA="$(azrRegistry_get "aca.environment.name")"
if [[ -z "${AZURE_ACA}" ]]; then
    log "Container Apps Environment NOT FOUND in registry.yaml - NOTHING TO DELETE"
else
    azrContainerApps_delete "${AZURE_ACA}"
fi

log "DONE."
