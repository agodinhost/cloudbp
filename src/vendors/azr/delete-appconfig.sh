# Deletes appconfig. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete appconfig
source "$(dirname "${BASH_SOURCE[0]}")/commons/commons-az-appconfig.sh"

az_preconditions
az_registry_load_rg

AZR_APPCONFIG="$(az_get_registry "appconfig.name")"
if [[ -z "${AZR_APPCONFIG}" ]]; then
    log "App Configuration NOT FOUND in registry.yaml - NOTHING TO DELETE"
else
    az_appconfig_delete "${AZR_APPCONFIG}"
fi

log "DONE."
