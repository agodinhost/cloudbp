# Deletes function. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete function
source "$(dirname "${BASH_SOURCE[0]}")/commons/commons-az-function.sh"

az_preconditions
az_registry_load_rg

AZR_FUNCTION="$(az_get_registry "function.name")"
if [[ -z "${AZR_FUNCTION}" ]]; then
    log "Function App NOT FOUND in registry.yaml - NOTHING TO DELETE"
else
    az_function_delete "${AZR_FUNCTION}"
fi

log "DONE."
