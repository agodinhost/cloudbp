#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Lists the vault keys for the current vendor.
# Usage: cloudbp.sh list vault
# Prints the key names only. The values stay in vault.yaml.
# ---------------------------------------------------------------------------
source "$(dirname "${BASH_SOURCE[0]}")/../../commons.sh"

fileMustExists "${gVAULT_FILE}"

AZURE_VENDOR="$(registry_vendorGet)"
AZURE_VENDOR="${AZURE_VENDOR,,}"

log "Vendor: ${AZURE_VENDOR}."
printf '\n'

if ! yq -e ".[\"${AZURE_VENDOR}\"].vault | tag == \"!!map\"" \
    "${gVAULT_FILE}" >/dev/null 2>&1; then
    error "No vault keys found for vendor '${AZURE_VENDOR}'"
fi

VENDOR="${AZURE_VENDOR}" yq -r '
    .[strenv(VENDOR)].vault
    | to_entries[]
    | "vault.\(.key)"
' "${gVAULT_FILE}"
