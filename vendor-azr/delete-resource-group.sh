# Deletes resource-group. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete resource-group
source "$(dirname "${BASH_SOURCE[0]}")/commons/commons-az-resource-group.sh"

az_preconditions
az_registry_load_app

AZR_RG="$(az_get_registry "rg.name")"
if [[ -z "${AZR_RG}" ]]; then
    log "Resource Group NOT FOUND in registry.yaml - NOTHING TO DELETE"
else
    az_resourcegroup_delete "${AZR_RG}"
fi

log "DONE."
