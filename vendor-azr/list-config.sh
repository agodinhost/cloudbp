#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Lists the app config values and feature flags for the current vendor and stage.
# Usage: cloudbp.sh list config
# A stage value overrides the value key. Empty values show as empty.
# ---------------------------------------------------------------------------
source "$(dirname "${BASH_SOURCE[0]}")/../lib/commons.sh"

require_project_file "${gCONFIG_FILE}"

AZR_VENDOR="$(get_vendor)"
AZR_VENDOR="${AZR_VENDOR,,}"
AZR_STAGE="$(get_stage)"
validate_stage "${AZR_STAGE}"

log "Vendor / Stage: ${AZR_VENDOR} / ${AZR_STAGE}."
printf '\n'

yq -o=json '.' "${gCONFIG_FILE}" | jq -r --arg v "${AZR_VENDOR}" --arg s "${AZR_STAGE}" '
    def isleaf:
        if type == "object" then
            has("value")
            or ((has("description") or has("dev") or has("hml") or has("prd"))
                and ((keys - ["description", "value", "dev", "hml", "prd"]) | length) == 0)
        else
            false
        end;

    def resolve($stage):
        if type != "object" then .
        elif isleaf then
            if has($stage) and .[$stage] != null then .[$stage]
            elif has("value") then .value
            else null
            end
        else
            with_entries(
                select(.key as $k | ["description", "dev", "hml", "prd"] | index($k) | not)
                | .value |= resolve($stage)
            )
        end;

    def flat($p):
        if type == "object" then
            to_entries[]
            | .key as $k
            | .value
            | flat(if $p == "" then $k else "\($p).\($k)" end)
        else
            "\($p) = \(if . == null then "" else . end)"
        end;

    .[$v] as $c
    | ((($c // {}).config // {}) | resolve($s) | flat("config")),
      ((($c // {}).features // {}) | resolve($s) | flat("features"))
'
