# Creates serviceBus. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create serviceBus
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-serviceBus.sh"

azrCreate_prepare "serviceBus"
azrServiceBus_create gACTION_ARGS
log 'DONE.'
