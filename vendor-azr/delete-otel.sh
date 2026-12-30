# Deletes otel. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh delete otel
source "$(dirname "${BASH_SOURCE[0]}")/commons/commons-az-otel.sh"

az_preconditions
az_registry_load_rg

AZR_WORKSPACE="$(az_get_registry "otel.workspace.name")"
AZR_APPINSIGHTS="$(az_get_registry "otel.appInsights.name")"
if [[ -z "${AZR_WORKSPACE}" || -z "${AZR_APPINSIGHTS}" ]]; then
    log "Log Analytics workspace or Application Insights NOT FOUND in registry.yaml - NOTHING TO DELETE"
else
    az_otel_delete "${AZR_WORKSPACE}" "${AZR_APPINSIGHTS}"
fi

log "DONE."
