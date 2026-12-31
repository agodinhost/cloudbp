# Creates containerApps. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create containerApps
# Requires the Log Analytics workspace. Run `bash cloudbp.sh create openTelemetry` first.
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-containerApps.sh"

azrCreate_prepare "containerApps"
azrContainerApps_create gACTION_ARGS
log "DONE."
