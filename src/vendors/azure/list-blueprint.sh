#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Lists the blueprint values for the current vendor and stage.
# Usage: cloudbp.sh list blueprint
# Values from the stage override the vendor defaults.
# ---------------------------------------------------------------------------
source "$(dirname "${BASH_SOURCE[0]}")/../../commons.sh"

require_project_file "${gBLUEPRINT_FILE}"

AZURE_VENDOR="$(get_vendor)"
AZURE_VENDOR="${AZURE_VENDOR,,}"
AZURE_STAGE="$(get_stage)"
validate_stage "${AZURE_STAGE}"

log "Vendor / Stage: ${AZURE_VENDOR} / ${AZURE_STAGE}."
printf '\n'

yq -o=json '.' "${gBLUEPRINT_FILE}" | jq -r --arg v "${AZURE_VENDOR}" --arg s "${AZURE_STAGE}" '
    def flat($p):
        if type == "object" then
            if length == 0 then empty
            else
                to_entries[]
                | .key as $k
                | .value
                | flat(if $p == "" then $k else "\($p).\($k)" end)
            end
        elif . == null then
            empty
        else
            "\($p) = \(.)"
        end;

    .[$v] as $b
    | (($b // {}) * (($b // {})[$s] // {}))
    | with_entries(select(.key as $k | ["dev", "hml", "prd"] | index($k) | not))
    | flat("")
'
