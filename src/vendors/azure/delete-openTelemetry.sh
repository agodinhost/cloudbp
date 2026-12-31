# Deletes openTelemetry. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete openTelemetry
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-openTelemetry.sh"

azrCheck
azrRegistry_rgLoad

AZURE_WORKSPACE="$(azrRegistry_get "otel.workspace.name")"
AZURE_APPINSIGHTS="$(azrRegistry_get "otel.appInsights.name")"
if [[ -z "${AZURE_WORKSPACE}" || -z "${AZURE_APPINSIGHTS}" ]]; then
    log "Log Analytics workspace or Application Insights NOT FOUND in registry.yaml - NOTHING TO DELETE"
else
    azrOpenTelemetry_delete "${AZURE_WORKSPACE}" "${AZURE_APPINSIGHTS}"
fi

log "DONE."
