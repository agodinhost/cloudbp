#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# cloudbp: runs one action for the current cloud provider.
#
# > cloudbp.sh <create|delete> <resource>
# > cloudbp.sh list <registry|blueprint|properties|features|secrets>
# > cloudbp.sh select <stage|vendor>
# > cloudbp.sh create <resource> <value>
# > cloudbp.sh delete <resource> <value>
# > cloudbp.sh update <properties|features|secrets>
#
# > cloudbp.sh list registry
# > cloudbp.sh select stage dev
# > cloudbp.sh create containerApps
# > cloudbp.sh delete openTelemetry
# > cloudbp.sh update properties
#
# The current provider comes from app.vendor in registry.yaml.
# Run it from the project folder. The YAML files (blueprint.yaml,
# registry.yaml, secrets.yaml, properties.yaml, features.yaml)
# are read from the current folder, not from this tool folder.
#
# The action file lives in the provider folder:
#   src/vendors/<vendor>/<action>-<resource>.sh   one action file per resource
#   src/vendors/<vendor>/commons/                 shared provider functions
#
# To add a vendor: create the folder src/vendors/<name>, then add <name> to gCLOUDBP_VENDORS.
#
# Prerequisites: the provider CLI and an authenticated session.
# For azure: Azure CLI (https://aka.ms/azure-cli) and `az login`.
# ---------------------------------------------------------------------------
set -euo pipefail
declare -g gCLOUDBP_HOME="${CLOUDBP_HOME:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)}"
declare -g gPROJECT_HOME="${PROJECT_HOME:-$PWD}"
# Convert Git Bash paths to Windows paths when necessary.
if command -v cygpath >/dev/null 2>&1; then
    gCLOUDBP_HOME="$(cygpath -w "${gCLOUDBP_HOME}")"
    gPROJECT_HOME="$(cygpath -w "${gPROJECT_HOME}")"
fi
declare -g gCLOUDBP_VENDORS="azure"
declare -g gCLOUDBP_ACTION=""
declare -g gCLOUDBP_RESOURCE=""
declare -g gCLOUDBP_VENDOR=""
declare -g gCLOUDBP_FILE=""
declare -g gCLOUDBP_VALUE=""
declare -g gCLOUDBP_YAML=""
declare -g gCLOUDBP_SCHEMA_FILE=""
declare -g gCLOUDBP_SCHEMA_CANDIDATE=""
declare -g gCLOUDBP_SCHEMA_KEY=""

usage() {
    local vendor resources lists file name

    printf 'Usage: %s <create|delete> <resource>\n' "$(basename "${0}")" >&2
    printf '       %s list <target>\n' "$(basename "${0}")" >&2
    printf '       %s update <resource>\n' "$(basename "${0}")" >&2
    printf '       %s select <stage|vendor> <value>\n' "$(basename "${0}")" >&2
    printf 'Vendors: %s\n' "${gCLOUDBP_VENDORS}" >&2
    for vendor in ${gCLOUDBP_VENDORS}; do
        resources=""
        for file in "${gCLOUDBP_HOME}/src/vendors/${vendor}"/create-*.sh; do
            [[ -f "${file}" ]] || continue
            name="$(basename "${file}" .sh)"
            resources+="${name#create-} "
        done
        resources="${resources% }"
        printf '%s resources: %s\n' "${vendor}" "${resources}" >&2
        lists=""
        for file in "${gCLOUDBP_HOME}/src/vendors/${vendor}"/list-*.sh; do
            [[ -f "${file}" ]] || continue
            name="$(basename "${file}" .sh)"
            lists+="${name#list-} "
        done
        lists="${lists% }"
        printf '%s list targets: %s\n' "${vendor}" "${lists}" >&2
        lists=""
        for file in "${gCLOUDBP_HOME}/src/vendors/${vendor}"/update-*.sh; do
            [[ -f "${file}" ]] || continue
            name="$(basename "${file}" .sh)"
            lists+="${name#update-} "
        done
        lists="${lists% }"
        printf '%s update resources: %s\n' "${vendor}" "${lists}" >&2
        lists=""
        for file in "${gCLOUDBP_HOME}/src/vendors/${vendor}"/select-*.sh; do
            [[ -f "${file}" ]] || continue
            name="$(basename "${file}" .sh)"
            lists+="${name#select-} "
        done
        lists="${lists% }"
        printf '%s select targets: %s\n' "${vendor}" "${lists}" >&2
    done
}

gCLOUDBP_ACTION="${1:-}"
gCLOUDBP_RESOURCE="${2:-}"
gCLOUDBP_ACTION="${gCLOUDBP_ACTION,,}"
gCLOUDBP_RESOURCE="${gCLOUDBP_RESOURCE,,}"

case "${gCLOUDBP_ACTION}" in
    --version)
        echo "CloudBP 0.1.0"
        exit 0
        ;;
    doctor)
        echo "Project: ${gPROJECT_HOME}"
        echo "CloudBP: ${gCLOUDBP_HOME}"
        echo "Bash: ${BASH_VERSION}"

        if [[ -f "${gPROJECT_HOME}/blueprint.yaml" ]]; then
            echo "Parameters: FOUND"
        else
            echo "Parameters: NOT FOUND"
        fi
        exit 0
        ;;
esac

if [[ -z "${gCLOUDBP_ACTION}" ]]; then
    usage
    exit 1
fi

case "${gCLOUDBP_ACTION}" in
    create|delete|list|update|select)
        ;;
    *)
        printf "ERROR: unknown action '%s'. Use 'create', 'delete', 'list', 'update' or 'select'.\n" "${gCLOUDBP_ACTION}" >&2
        usage
        exit 1
        ;;
esac

if [[ -z "${gCLOUDBP_RESOURCE}" ]]; then
    usage
    exit 1
fi

# The YAML files are in the folder where the command runs.
for gCLOUDBP_YAML in blueprint.yaml registry.yaml; do
    if [[ ! -f "${PWD}/${gCLOUDBP_YAML}" ]]; then
        printf "ERROR: '%s' not found in the current folder: %s\n" \
            "${gCLOUDBP_YAML}" "${PWD}" >&2
        printf 'Run this command from the project folder that has the CloudBP YAML files.\n' >&2
        exit 1
    fi
done

# The current vendor/provider comes from the registry.
# shellcheck source=src/commons.sh
source "${gCLOUDBP_HOME}/src/commons.sh"
gCLOUDBP_VENDOR="$(registry_get '.app.vendor')"
gCLOUDBP_VENDOR="${gCLOUDBP_VENDOR,,}"
if [[ -z "${gCLOUDBP_VENDOR}" ]]; then
    printf "ERROR: registry.yaml has no app.vendor (current vendor).\n" >&2
    exit 1
fi
export gCLOUDBP_VENDOR

case " ${gCLOUDBP_VENDORS} " in
    *" ${gCLOUDBP_VENDOR} "*)
        ;;
    *)
        printf "ERROR: unknown vendor '%s' in registry.yaml (app.vendor).\n" "${gCLOUDBP_VENDOR}" >&2
        usage
        exit 1
        ;;
esac

# Resolve create/delete resource names to the schema key casing (camelCase).
if [[ "${gCLOUDBP_ACTION}" == "create" || "${gCLOUDBP_ACTION}" == "delete" ]]; then
    gCLOUDBP_SCHEMA_FILE=""
    for gCLOUDBP_SCHEMA_CANDIDATE in \
        "${gCLOUDBP_HOME}/src/vendors/${gCLOUDBP_VENDOR}/commons/"*-schema.yaml; do
        if [[ -f "${gCLOUDBP_SCHEMA_CANDIDATE}" ]]; then
            gCLOUDBP_SCHEMA_FILE="${gCLOUDBP_SCHEMA_CANDIDATE}"
            break
        fi
    done
    if [[ -n "${gCLOUDBP_SCHEMA_FILE}" ]]; then
        while IFS= read -r gCLOUDBP_SCHEMA_KEY; do
            [[ -z "${gCLOUDBP_SCHEMA_KEY}" ]] && continue
            if [[ "${gCLOUDBP_SCHEMA_KEY,,}" == "${gCLOUDBP_RESOURCE}" ]]; then
                gCLOUDBP_RESOURCE="${gCLOUDBP_SCHEMA_KEY}"
                break
            fi
        done < <(yq -r ".schema.${gCLOUDBP_VENDOR} | keys | .[]" "${gCLOUDBP_SCHEMA_FILE}")
    fi
fi

gCLOUDBP_FILE="${gCLOUDBP_HOME}/src/vendors/${gCLOUDBP_VENDOR}/${gCLOUDBP_ACTION}-${gCLOUDBP_RESOURCE}.sh"

if [[ ! -f "${gCLOUDBP_FILE}" ]]; then
    printf "ERROR: vendor '%s' has no '%s' action for resource '%s'.\n" \
        "${gCLOUDBP_VENDOR}" "${gCLOUDBP_ACTION}" "${gCLOUDBP_RESOURCE}" >&2
    usage
    exit 1
fi

# The select action takes the new value as the third argument:
# cloudbp.sh select stage dev. The action file reads it as $1.
if [[ "${gCLOUDBP_ACTION}" == "select" ]]; then
    gCLOUDBP_VALUE="${3:-}"
    if [[ -z "${gCLOUDBP_VALUE}" ]]; then
        usage
        exit 1
    fi
    set -- "${gCLOUDBP_VALUE}"
fi

# The action file sources its own commons file and runs the action.
# shellcheck disable=SC1090
source "${gCLOUDBP_FILE}"
