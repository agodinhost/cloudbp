# Creates functionApps. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create functionApps
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-functionApps.sh"

azrCreate_prepare "functionApps"
azrFunctionApps_create gACTION_ARGS
log "DONE."
