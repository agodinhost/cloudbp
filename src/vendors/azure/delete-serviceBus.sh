# Deletes serviceBus. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete serviceBus
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-serviceBus.sh"

azrDelete_prepare "serviceBus"
azrServiceBus_delete gACTION_ARGS
log "DONE."
