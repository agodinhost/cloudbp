# Deletes appConfig. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete appConfig
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-appConfig.sh"

azrCheck
azrRegistry_rgLoad

AZURE_APPCONFIG="$(azrRegistry_get "appconfig.name")"
if [[ -z "${AZURE_APPCONFIG}" ]]; then
    log "App Configuration NOT FOUND in registry.yaml - NOTHING TO DELETE"
else
    az_appconfig_delete "${AZURE_APPCONFIG}"
fi

log "DONE."
