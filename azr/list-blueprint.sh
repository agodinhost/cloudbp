#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Lists the blueprint values for the current vendor and stage.
# Usage: cloudbp.sh list blueprint
# Values from the stage override the vendor defaults.
# ---------------------------------------------------------------------------
source "$(dirname "${BASH_SOURCE[0]}")/../lib/commons.sh"

require_project_file "${gBLUEPRINT_FILE}"

AZR_VENDOR="$(get_vendor)"
AZR_VENDOR="${AZR_VENDOR,,}"
AZR_STAGE="$(get_stage)"
validate_stage "${AZR_STAGE}"

log "Vendor / Stage: ${AZR_VENDOR} / ${AZR_STAGE}."
printf '\n'

yq -o=json '.' "${gBLUEPRINT_FILE}" | jq -r --arg v "${AZR_VENDOR}" --arg s "${AZR_STAGE}" '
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
