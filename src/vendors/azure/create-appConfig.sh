# Creates appConfig. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create appConfig
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-appConfig.sh"

declare -a actionArgs=("appConfig")
azrCreate_prepare actionArgs
az_appconfig_purge_and_create actionArgs
log "DONE."

#azrCheck
#azrRegistry_rgLoad
#
#azrRegistry_not_created "appconfig.name" "App Configuration"
#
## resource name = gAZ_APP_NAME + resource-type + gAZ_STAGE
#AZURE_APPCONFIG="${gAZ_APP_NAME}-appconfig-${gAZ_STAGE}"
#log "App Configuration: ${AZURE_APPCONFIG}"
#az_appconfig_purge_and_create "${AZURE_APPCONFIG}"
#azrRegistry_once "appconfig.name" "${AZURE_APPCONFIG}"
#
#log "DONE."
