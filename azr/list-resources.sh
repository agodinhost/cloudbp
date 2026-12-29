#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Lists the resources provisioned in registry.yaml.
# Usage: list-resources.sh
# Reads the current vendor and its current stage from registry.yaml.
# ---------------------------------------------------------------------------
source "$(dirname "${BASH_SOURCE[0]}")/../lib/commons.sh"

require_project_file "${gREGISTRY_FILE}"

# Current vendor from registry.yaml.
AZR_VENDOR="$(get_vendor)"
AZR_VENDOR="${AZR_VENDOR,,}"

# Current stage of the vendor from registry.yaml. Else 'dev'.
AZR_STAGE="$(get_registry ".${AZR_VENDOR}.stage")"
AZR_STAGE="${AZR_STAGE:-dev}"
validate_stage "${AZR_STAGE}"

if ! yq -e ".[\"${AZR_VENDOR}\"][\"${AZR_STAGE}\"] | tag == \"!!map\"" \
    "${gREGISTRY_FILE}" >/dev/null 2>&1; then
    error "No resources found for vendor '${AZR_VENDOR}' and stage '${AZR_STAGE}'"
fi

log "Vendor / Stage: ${AZR_VENDOR} / ${AZR_STAGE}."
printf '\n'

# Print one resource per line. Empty resource blocks are not provisioned.
VENDOR="${AZR_VENDOR}" STAGE="${AZR_STAGE}" yq -r '
    .[strenv(VENDOR)][strenv(STAGE)]
    | to_entries
    | .[]
    | select(.key != "stage" and .key != "region" and .key != "tier")
    | select((.value | tag) != "!!map" or (.value | length) > 0)
    | if (.value | tag) == "!!map" then
        .key as $resource
        | .value
        | to_entries[]
        | "\($resource).\(.key) = \(.value)"
      else
        "\(.key) = \(.value)"
      end
' "${gREGISTRY_FILE}"
