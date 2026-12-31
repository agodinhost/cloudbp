# Creates appConfig. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create appConfig
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-appConfig.sh"

azrCreate_prepare "appConfig"
az_appconfig_purge_and_create actionArgs
log "DONE."
