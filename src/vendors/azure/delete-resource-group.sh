# Deletes resource-group. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete resource-group
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-resource-group.sh"

azrCheck
azrRegistry_appLoad

AZURE_RG="$(azrRegistry_get "rg.name")"
if [[ -z "${AZURE_RG}" ]]; then
    log "Resource Group NOT FOUND in registry.yaml - NOTHING TO DELETE"
else
    az_resourcegroup_delete "${AZURE_RG}"
fi

log "DONE."
