#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Initializes the app and the provider values in registry.yaml.
# Usage: <provider> <app-name> [stage:dev|hml|prd] [region:brazilsouth] [tier:Free]
# ---------------------------------------------------------------------------
source "$(dirname "${BASH_SOURCE[0]}")/../../../commons.sh"

#TODO: parameters from command line OR blueprint.yaml
AZURE_APPNAME="${1:?Usage: <provider> <app-name> [stage:dev|hml|prd] [region:brazilsouth] [tier:Free]}"
AZURE_VENDOR="${2:-${AZURE_VENDOR:-azure}}"
AZURE_STAGE="${3:-${AZURE_STAGE:-dev}}"
AZURE_REGION="${4:-${AZURE_REGION:-brazilsouth}}"
AZURE_TIER="${5:-${AZURE_TIER:-Free}}"
AZURE_VENDOR="${AZURE_VENDOR,,}"

[[ -z "${AZURE_STAGE}" ]] && AZURE_STAGE=dev
validate_stage "${AZURE_STAGE}"

set_registry_once '.app.name' "${AZURE_APPNAME}"
set_registry_once '.app.vendor' "${AZURE_VENDOR}"
set_registry_once ".${AZURE_VENDOR}.stage" "${AZURE_STAGE}"
set_registry_once ".${AZURE_VENDOR}.${AZURE_STAGE}.region" "${AZURE_REGION}"
set_registry_once ".${AZURE_VENDOR}.${AZURE_STAGE}.tier" "${AZURE_TIER}"

log "AppName / Region: ${AZURE_APPNAME} / ${AZURE_REGION}."
log "Provider / Stage: ${AZURE_VENDOR} / ${AZURE_STAGE} (${AZURE_TIER})."
log "DONE."
