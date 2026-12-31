#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Lists the blueprint values for the current vendor and stage.
# Usage: cloudbp.sh list blueprint
# Values from the stage override the vendor defaults.
# ---------------------------------------------------------------------------
source "$(dirname "${BASH_SOURCE[0]}")/../../commons.sh"

file_mustExists "${gBLUEPRINT_FILE}"

VENDOR="$(registry_vendorGet)"
VENDOR="${VENDOR,,}"
STAGE="$(registry_stageGet)"
stage_validate "${STAGE}"

log "Vendor / Stage: ${VENDOR} / ${STAGE}."
printf '\n'

yq -o=json '.' "${gBLUEPRINT_FILE}" | jq -r --arg v "${VENDOR}" --arg s "${STAGE}" '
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
