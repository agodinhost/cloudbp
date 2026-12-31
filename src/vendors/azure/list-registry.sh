#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Lists the resources provisioned in registry.yaml.
# Usage: cloudbp.sh list registry
# Reads the current vendor and its current stage from registry.yaml.
# ---------------------------------------------------------------------------
source "$(dirname "${BASH_SOURCE[0]}")/../../commons.sh"

fileMustExists "${gREGISTRY_FILE}"

AZURE_VENDOR="$(registry_vendorGet)"
AZURE_VENDOR="${AZURE_VENDOR,,}"
AZURE_STAGE="$(registry_stageGet)"
stageValidate "${AZURE_STAGE}"

if ! yq -e ".[\"${AZURE_VENDOR}\"][\"${AZURE_STAGE}\"] | tag == \"!!map\"" \
    "${gREGISTRY_FILE}" >/dev/null 2>&1; then
    error "No resources found for vendor '${AZURE_VENDOR}' and stage '${AZURE_STAGE}'"
fi

log "Vendor / Stage: ${AZURE_VENDOR} / ${AZURE_STAGE}."
printf '\n'

# Print one resource per line. Empty resource blocks are not provisioned.
VENDOR="${AZURE_VENDOR}" STAGE="${AZURE_STAGE}" yq -r '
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
