# Deletes appConfig. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete appConfig
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-appConfig.sh"

azrDelete_prepare "appConfig"
azrAppConfig_delete gACTION_ARGS
log "DONE."
