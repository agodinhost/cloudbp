# Deletes containerApps. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete containerApps
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-containerApps.sh"

azrDelete_prepare "containerApps"
azrContainerApps_delete gACTION_ARGS
log "DONE."
