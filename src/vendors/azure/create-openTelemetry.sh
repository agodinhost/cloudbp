# Creates openTelemetry. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create openTelemetry
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-openTelemetry.sh"

azrCreate_prepare "openTelemetry"
azrOpenTelemetry_create gACTION_ARGS
log "DONE."
