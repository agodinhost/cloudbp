# Deletes functionApps. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete functionApps
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-functionApps.sh"

azrDelete_prepare "functionApps"
azrFunctionApps_delete gACTION_ARGS
log "DONE."
