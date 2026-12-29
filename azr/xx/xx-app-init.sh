#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Initializes the app and the provider values in registry.yaml.
# Usage: <provider> <app-name> [stage:dev|hml|prd] [region:brazilsouth] [tier:Free]
# ---------------------------------------------------------------------------
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/commons.sh"

#TODO: parameters from command line OR blueprint.yaml
AZR_APPNAME="${1:?Usage: <provider> <app-name> [stage:dev|hml|prd] [region:brazilsouth] [tier:Free]}"
AZR_VENDOR="${2:-${AZR_VENDOR:-azr}}"
AZR_STAGE="${3:-${AZR_STAGE:-dev}}"
AZR_REGION="${4:-${AZR_REGION:-brazilsouth}}"
AZR_TIER="${5:-${AZR_TIER:-Free}}"
AZR_VENDOR="${AZR_VENDOR,,}"

[[ -z "${AZR_STAGE}" ]] && AZR_STAGE=dev
validate_stage "${AZR_STAGE}"

set_registry_once '.app.name' "${AZR_APPNAME}"
set_registry_once '.app.vendor' "${AZR_VENDOR}"
set_registry_once ".${AZR_VENDOR}.stage" "${AZR_STAGE}"
set_registry_once ".${AZR_VENDOR}.${AZR_STAGE}.region" "${AZR_REGION}"
set_registry_once ".${AZR_VENDOR}.${AZR_STAGE}.tier" "${AZR_TIER}"

log "AppName / Region: ${AZR_APPNAME} / ${AZR_REGION}."
log "Provider / Stage: ${AZR_VENDOR} / ${AZR_STAGE} (${AZR_TIER})."
log "DONE."
