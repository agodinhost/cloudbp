# Deletes resourceGroup. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete resourceGroup
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-resourceGroup.sh"

azrCheck
registry_appLoad

AZURE_RG="$(azrRegistry_get "resourceGroup.name")"
if [[ -z "${AZURE_RG}" ]]; then
    log "Resource Group NOT FOUND in registry.yaml - NOTHING TO DELETE"
else
    azrResourceGroup_delete "${AZURE_RG}"
fi

log "DONE."
