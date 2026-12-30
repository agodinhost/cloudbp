# Deletes otel. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete otel
source "$(dirname "${BASH_SOURCE[0]}")/commons/commons-az-otel.sh"

az_preconditions
az_registry_load_rg

AZURE_WORKSPACE="$(az_get_registry "otel.workspace.name")"
AZURE_APPINSIGHTS="$(az_get_registry "otel.appInsights.name")"
if [[ -z "${AZURE_WORKSPACE}" || -z "${AZURE_APPINSIGHTS}" ]]; then
    log "Log Analytics workspace or Application Insights NOT FOUND in registry.yaml - NOTHING TO DELETE"
else
    az_otel_delete "${AZURE_WORKSPACE}" "${AZURE_APPINSIGHTS}"
fi

log "DONE."
