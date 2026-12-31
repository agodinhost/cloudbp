# Deletes functionApps. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete functionApps
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-functionApps.sh"

azrCheck
azrRegistry_rgLoad

AZURE_FUNCTION="$(azrRegistry_get "functionApps.name")"
if [[ -z "${AZURE_FUNCTION}" ]]; then
    log "Function App NOT FOUND in registry.yaml - NOTHING TO DELETE"
else
    azrFunctionApps_delete "${AZURE_FUNCTION}"
fi

log "DONE."
