# Creates appconfig. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create appconfig
source "$(dirname "${BASH_SOURCE[0]}")/commons/commons-az-appconfig.sh"

az_preconditions
az_registry_load_rg

az_registry_not_created "appconfig.name" "App Configuration"

# resource name = gAZ_APP_NAME + resource-type + gAZ_STAGE
AZURE_APPCONFIG="${gAZ_APP_NAME}-appconfig-${gAZ_STAGE}"
log "App Configuration: ${AZURE_APPCONFIG}"
az_appconfig_purge_and_create "${AZURE_APPCONFIG}"
az_set_registry_once "appconfig.name" "${AZURE_APPCONFIG}"

log "DONE."
