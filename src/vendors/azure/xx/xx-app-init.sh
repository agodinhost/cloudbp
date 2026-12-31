#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Initializes the app and the provider values in registry.yaml.
# Usage: <provider> <app-name> [stage:dev|hml|prd] [region:brazilsouth] [tier:Free]
# ---------------------------------------------------------------------------
source "$(dirname "${BASH_SOURCE[0]}")/../../../commons.sh"

#TODO: parameters from command line OR blueprint.yaml
APPNAME="${1:?Usage: <provider> <app-name> [stage:dev|hml|prd] [region:brazilsouth] [tier:Free]}"
VENDOR="${2:-${VENDOR:-azure}}"
STAGE="${3:-${STAGE:-dev}}"
REGION="${4:-${REGION:-brazilsouth}}"
TIER="${5:-${TIER:-Free}}"
VENDOR="${VENDOR,,}"

[[ -z "${STAGE}" ]] && STAGE=dev
stage_validate "${STAGE}"

registry_once '.app.name' "${APPNAME}"
registry_once '.app.vendor' "${VENDOR}"
registry_once ".${VENDOR}.stage" "${STAGE}"
registry_once ".${VENDOR}.${STAGE}.region" "${REGION}"
registry_once ".${VENDOR}.${STAGE}.tier" "${TIER}"

log "AppName / Region: ${APPNAME} / ${REGION}."
log "Provider / Stage: ${VENDOR} / ${STAGE} (${TIER})."
log "DONE."
