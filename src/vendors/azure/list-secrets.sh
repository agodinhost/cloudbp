#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Lists the secret keys for the current vendor.
# Usage: cloudbp.sh list secrets
# Prints the key names only. The values stay in secrets.yaml.
# ---------------------------------------------------------------------------
source "$(dirname "${BASH_SOURCE[0]}")/../../commons.sh"

file_mustExists "${gSECRETS_FILE}"

VENDOR="$(registry_vendorGet)"
VENDOR="${VENDOR,,}"

log "Vendor: ${VENDOR}."
printf '\n'

if ! yq -e ".[\"${VENDOR}\"].vault | tag == \"!!map\"" \
    "${gSECRETS_FILE}" >/dev/null 2>&1; then
    error "No vault keys found for vendor '${VENDOR}'"
fi

VENDOR="${VENDOR}" yq -r '
    .[strenv(VENDOR)].vault
    | to_entries[]
    | "vault.\(.key)"
' "${gSECRETS_FILE}"
