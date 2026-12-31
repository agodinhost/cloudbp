# Deletes vnet. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete vnet
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-vnet.sh"

azrCheck
azrRegistry_rgLoad

AZURE_VNET="$(azrRegistry_get "vnet.name")"
if [[ -z "${AZURE_VNET}" ]]; then
    log "Virtual Network NOT FOUND in registry.yaml - NOTHING TO DELETE"
else
    azrVnet_delete "${AZURE_VNET}"
fi

log "DONE."
