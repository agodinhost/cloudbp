# Deletes openTelemetry. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete openTelemetry
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-openTelemetry.sh"

azrDelete_prepare "openTelemetry"
azrOpenTelemetry_delete actionArgs
log "DONE."
