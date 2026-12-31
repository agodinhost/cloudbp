#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Lists the resources provisioned in registry.yaml.
# Usage: cloudbp.sh list registry
# Reads the current vendor and its current stage from registry.yaml.
# ---------------------------------------------------------------------------
source "$(dirname "${BASH_SOURCE[0]}")/../../commons.sh"

file_mustExists "${gREGISTRY_FILE}"

VENDOR="$(registry_vendorGet)"
VENDOR="${VENDOR,,}"
STAGE="$(registry_stageGet)"
stage_validate "${STAGE}"

if ! yq -e ".[\"${VENDOR}\"][\"${STAGE}\"] | tag == \"!!map\"" \
    "${gREGISTRY_FILE}" >/dev/null 2>&1; then
    error "No resources found for vendor '${VENDOR}' and stage '${STAGE}'"
fi

log "Vendor / Stage: ${VENDOR} / ${STAGE}."
printf '\n'

# Print one resource per line. Empty resource blocks are not provisioned.
VENDOR="${VENDOR}" STAGE="${STAGE}" yq -r '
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
