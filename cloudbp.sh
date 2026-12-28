#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# cloudbp: runs one create or delete action for one cloud provider.
#
# > cloudbp.sh <vendor> <create|delete> <resource>
# > cloudbp.sh azr create aca
# > cloudbp.sh azr delete otel
#
# Run it from the project folder. The YAML files (CloudBP.yaml,
# CloudBP-Resources.yaml, CloudBP-Vault.yaml, CloudBP-config.yaml)
# are read from the current folder, not from this tool folder.
#
# A vendor is a folder with this shape:
#   <vendor>/<action>-<resource>.sh   one action file per resource
#   <vendor>/commons/                 shared provider functions
#
# To add a vendor: create the folder, then add its name to gCLOUDBP_VENDORS.
#
# Prerequisites: the provider CLI and an authenticated session.
# For azr: Azure CLI (https://aka.ms/azure-cli) and `az login`.
# ---------------------------------------------------------------------------

gCLOUDBP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
gCLOUDBP_VENDORS="azr"

usage() {
    local vendor resources file name

    printf 'Usage: %s <vendor> <create|delete> <resource>\n' "$(basename "${0}")" >&2
    printf 'Vendors: %s\n' "${gCLOUDBP_VENDORS}" >&2
    for vendor in ${gCLOUDBP_VENDORS}; do
        resources=""
        for file in "${gCLOUDBP_DIR}/${vendor}"/create-*.sh; do
            [[ -f "${file}" ]] || continue
            name="$(basename "${file}" .sh)"
            resources+="${name#create-} "
        done
        resources="${resources% }"
        printf '  %s resources: %s\n' "${vendor}" "${resources}" >&2
    done
}

gCLOUDBP_VENDOR="${1:-}"
gCLOUDBP_ACTION="${2:-}"
gCLOUDBP_RESOURCE="${3:-}"
gCLOUDBP_VENDOR="${gCLOUDBP_VENDOR,,}"
gCLOUDBP_ACTION="${gCLOUDBP_ACTION,,}"
gCLOUDBP_RESOURCE="${gCLOUDBP_RESOURCE,,}"

if [[ -z "${gCLOUDBP_VENDOR}" || -z "${gCLOUDBP_ACTION}" || -z "${gCLOUDBP_RESOURCE}" ]]; then
    usage
    exit 1
fi

case " ${gCLOUDBP_VENDORS} " in
    *" ${gCLOUDBP_VENDOR} "*)
        ;;
    *)
        printf "ERROR: unknown vendor '%s'.\n" "${gCLOUDBP_VENDOR}" >&2
        usage
        exit 1
        ;;
esac

case "${gCLOUDBP_ACTION}" in
    create|delete)
        ;;
    *)
        printf "ERROR: unknown action '%s'. Use 'create' or 'delete'.\n" "${gCLOUDBP_ACTION}" >&2
        usage
        exit 1
        ;;
esac

gCLOUDBP_FILE="${gCLOUDBP_DIR}/${gCLOUDBP_VENDOR}/${gCLOUDBP_ACTION}-${gCLOUDBP_RESOURCE}.sh"

if [[ ! -f "${gCLOUDBP_FILE}" ]]; then
    printf "ERROR: vendor '%s' has no '%s' action for resource '%s'.\n" \
        "${gCLOUDBP_VENDOR}" "${gCLOUDBP_ACTION}" "${gCLOUDBP_RESOURCE}" >&2
    usage
    exit 1
fi

# The YAML files are in the folder where the command runs.
for gCLOUDBP_YAML in CloudBP.yaml CloudBP-Resources.yaml; do
    if [[ ! -f "${PWD}/${gCLOUDBP_YAML}" ]]; then
        printf "ERROR: '%s' not found in the current folder: %s\n" \
            "${gCLOUDBP_YAML}" "${PWD}" >&2
        printf 'Run this command from the project folder that has the CloudBP YAML files.\n' >&2
        exit 1
    fi
done

# The action file sources its own commons file and runs the action.
# shellcheck disable=SC1090
source "${gCLOUDBP_FILE}"
