#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Lists the vault keys for the current vendor.
# Usage: cloudbp.sh list vault
# Prints the key names only. The values stay in vault.yaml.
# ---------------------------------------------------------------------------
source "$(dirname "${BASH_SOURCE[0]}")/../lib/commons.sh"

require_project_file "${gVAULT_FILE}"

AZR_VENDOR="$(get_vendor)"
AZR_VENDOR="${AZR_VENDOR,,}"

log "Vendor: ${AZR_VENDOR}."
printf '\n'

if ! yq -e ".[\"${AZR_VENDOR}\"].vault | tag == \"!!map\"" \
    "${gVAULT_FILE}" >/dev/null 2>&1; then
    error "No vault keys found for vendor '${AZR_VENDOR}'"
fi

VENDOR="${AZR_VENDOR}" yq -r '
    .[strenv(VENDOR)].vault
    | to_entries[]
    | "vault.\(.key)"
' "${gVAULT_FILE}"
