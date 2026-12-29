# Deletes vnet. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete vnet
source "$(dirname "${BASH_SOURCE[0]}")/commons/commons-az-vnet.sh"

az_preconditions
az_registry_load_rg

AZR_VNET="$(az_get_registry "vnet.name")"
if [[ -z "${AZR_VNET}" ]]; then
    log "Virtual Network NOT FOUND in registry.yaml - NOTHING TO DELETE"
else
    az_vnet_delete "${AZR_VNET}"
fi

log "DONE."
