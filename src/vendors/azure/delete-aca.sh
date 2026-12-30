# Deletes aca. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete aca
source "$(dirname "${BASH_SOURCE[0]}")/commons/commons-az-aca.sh"

az_preconditions
az_registry_load_rg

AZURE_ACA="$(az_get_registry "aca.environment.name")"
if [[ -z "${AZURE_ACA}" ]]; then
    log "Container Apps Environment NOT FOUND in registry.yaml - NOTHING TO DELETE"
else
    az_aca_delete "${AZURE_ACA}"
fi

log "DONE."
