# Fail fast on errors, unset variables, and pipeline failures.
set -euo pipefail

# Git Bash / MSYS rewrites arguments that look like Unix paths, which corrupts Azure
# resource IDs such as /subscriptions/<id>/resourceGroups/<rg>/... Pass them through verbatim.
export MSYS_NO_PATHCONV=1

# The project YAML files are in the folder where the command runs,
# not in the tool folder.
declare -g gPROJECT_DIR gBLUEPRINT_FILE gREGISTRY_FILE gSECRETS_FILE gPROPS_FILE gFEATS_FILE
gPROJECT_DIR="$(pwd)"
gBLUEPRINT_FILE="${gPROJECT_DIR}/blueprint.yaml"
gREGISTRY_FILE="${gPROJECT_DIR}/registry.yaml"
gSECRETS_FILE="${gPROJECT_DIR}/secrets.yaml"
gPROPS_FILE="${gPROJECT_DIR}/properties.yaml"
gFEATS_FILE="${gPROJECT_DIR}/features.yaml"
# Convert Git Bash paths to Windows paths when necessary.
if command -v cygpath >/dev/null 2>&1; then
    gBLUEPRINT_FILE="$(cygpath -w "${gBLUEPRINT_FILE}")"
    gREGISTRY_FILE="$(cygpath -w "${gREGISTRY_FILE}")"
    gSECRETS_FILE="$(cygpath -w "${gSECRETS_FILE}")"
    gPROPS_FILE="$(cygpath -w "${gPROPS_FILE}")"
    gFEATS_FILE="$(cygpath -w "${gFEATS_FILE}")"
fi

declare -g gAPP_NAME=""
declare -g gCUR_VENDOR=""
declare -g gCUR_STAGE=""
declare -g gAZ_LOCATION=""
declare -g gAZ_TIER=""

# ----------------------------------------------------------------------------------------------------------------------

error() { printf '\n### ERROR - %s!' "${*}" >&2; exit 1; }

warn() { printf '\n==> WARNING - %s' "${*}" >&2; }

log() { printf '\n--> %s' "${*}"; }

# ----------------------------------------------------------------------------------------------------------------------

# Creates the registry file if it does not exist.
registry_create() {
    if [[ ! -f "${gREGISTRY_FILE}" ]]; then
        printf '{}\n' > "${gREGISTRY_FILE}"
    fi
}

# Reads a registry YAML property.
# root path, does not uses the stage context.
registry_get() {
    local path="${1:?Registry path is required}"
    file_mustExists "${gREGISTRY_FILE}"
    yq -r "${path} // \"\"" "${gREGISTRY_FILE}"
}

# Reads a registry required YAML property.
# root path, does not uses the stage context.
registry_req() {
    local path="${1:?Registry path is required}"
    local value
    value="$(registry_get "${path}")"
    if [[ -z "${value}" ]]; then
        error "REQUIRED REGISTRY path is missing: '${path}'"
    fi
    printf '%s\n' "${value}"
}

# Creates or updates a registry YAML string property.
# root path, does not uses the stage context.
registry_set() {
    local path="${1:?Registry path is required}"
    local value="${2:?Registry value is required}"

    file_mustExists "${gREGISTRY_FILE}"
    VALUE="${value}" yq -i \
        "${path} = strenv(VALUE)" \
        "${gREGISTRY_FILE}"
}

# Sets a registry YAML property only when it has no existing value.
# root path, does not uses the stage context.
registry_once() {
    local path="${1:?Registry path is required}"
    local value="${2:?Registry value is required}"
    local current
    current="$(registry_get "${path}")"
    if [[ -n "${current}" ]]; then
        error "REGISTRY path/value already set: '${path}=${current}'"
    fi
    registry_set "${path}" "${value}"
}

# Deletes a registry YAML property.
# root path, does not uses the stage context.
registry_del() {
    local path="${1:?Registry path is required}"
    file_mustExists "${gREGISTRY_FILE}"
    yq -i "del(${path})" "${gREGISTRY_FILE}"
}

# Reads the current vendor/provider from the registry.
# The vendor given to cloudbp.sh takes precedence over the registry value.
registry_vendorGet() {
    local vendor="${gCLOUDBP_VENDOR:-}"
    if [[ -z "${vendor}" ]]; then
        vendor="$(registry_get '.app.vendor')"
        if [[ -z "${vendor}" ]]; then
            error "REQUIRED REGISTRY app.vendor is missing"
        fi
    fi
    printf '%s\n' "${vendor}"
}

# Reads the current stage of the current vendor from the registry. Else 'dev'.
registry_stageGet() {
    local vendor stage
    vendor="$(registry_vendorGet)"
    stage="$(registry_get ".${vendor}.stage")"
    printf '%s\n' "${stage:-dev}"
}

# Reads the current app name, vendor and stage from the registry.
registry_appLoad() {
    gAPP_NAME="$(registry_req '.app.name')"
    gCUR_VENDOR="$(registry_req '.app.vendor')"
    gCUR_STAGE="$(registry_req '.app.stage')"
    log "App.Name    : '${gAPP_NAME}'."
    log "Vendor/Stage: '${gCUR_VENDOR}' / '${gCUR_STAGE}'."

    # later it must be RESOLVED, again, before the resource creation.
    gAZ_LOCATION="$(blueprint_resolve "region")"
    gAZ_TIER="$(blueprint_resolve "tier")"
    log "Region/Tier : '${gAZ_LOCATION}' / (${gAZ_TIER})."
}

# Resolves a value reference to registry.yaml for the current vendor and stage.
# Example: "@resource:cosmosdb.endpoint" reads .<vendor>.<stage>.cosmosdb.endpoint.
# A value without the prefix is returned unchanged.
registry_refResolve() {
    local value="${1?Value is required}"
    local vendor stage path

    if [[ "${value}" != @resource:* ]]; then
        printf '%s\n' "${value}"
        return 0
    fi

    vendor="$(registry_vendorGet)"
    stage="$(registry_stageGet)"
    path="${value#@resource:}"
    registry_get ".${vendor}.${stage}.${path}"
}

# ----------------------------------------------------------------------------------------------------------------------

# Reads a blueprint YAML property.
blueprint_get() {
    local path="${1:?Blueprint path is required}"
    file_mustExists "${gBLUEPRINT_FILE}"
    yq -r "${path} // \"\"" "${gBLUEPRINT_FILE}"
}

blueprint_resourceDeclared() {
    local path="${1:?Blueprint path is required}"
    local resource
    resource="$(blueprint_get "${path}")"
    if [[ -z "${resource}" ]]; then
        error "Resource '${path}' NOT declared into your blueprint file"
    fi
}

# Resolves a blueprint YAML property.
# .<vendor>.<stage>.resource.targetEntry
# .<vendor>.resource.targetEntry
# def
# if no input def then REQUIRED.
#
# TODO: this function must be reviewed
# it should get the first matching path starting from right to left
# from context=resource
blueprint_resolve() {
    local path="${1:?Blueprint path is required}"
    # optional
    local defValue="${2:-}"

    local vendor
    vendor="$(registry_vendorGet)"

    # Use the loaded stage when it exists. Else read it from the registry.
    local CUR_STAGE="${gCUR_STAGE:-}"
    if [[ -z "${CUR_STAGE}" ]]; then
        CUR_STAGE="$(registry_req ".${vendor}.stage")"
    fi

    local value curPath
    curPath=".${vendor}.${CUR_STAGE}.${path}"
    value="$(blueprint_get "${curPath}")"
    if [[ -n "${value}" ]]; then
        printf '%s\n' "${value}"
    else
        curPath=".${vendor}.${path}"
        value="$(blueprint_get "${curPath}")"
        if [[ -n "${value}" ]]; then
            printf '%s\n' "${value}"
        else
            if [[ -n "${defValue}" ]]; then
                printf '%s\n' "${defValue}"
            else
                error "BLUEPRINT path not found AND no DEFAULT value"
            fi
        fi
    fi
}

# Resolves the resource location and tier, must be called before it's the creation.
blueprint_locationAndTierResolve() {
    local resource="${1?Resource is required}"
    gAZ_LOCATION="$(blueprint_resolve "${resource}.region")"
    gAZ_TIER="$(blueprint_resolve "${resource}.tier")"
    log "Region/Tier : '${gAZ_LOCATION}' / (${gAZ_TIER})."
}

# Iterates over blueprint YAML collection entries and invokes a callback.
#
# Parameters:
#   ${1} - YAML property path.
#   ${2} - Callback function name.
#
# The callback receives the entry key and its blueprint YAML path.
blueprint_forEach() {
    local path="${1:?Blueprint path is required}"
    local callback="${2:?Callback function is required}"
    shift 2

    if ! declare -F "${callback}" >/dev/null; then
        error "Callback function not found: ${callback}"
    fi

    file_mustExists "${gBLUEPRINT_FILE}"

    # Read entries preserving blueprint YAML declaration order.
    local entries key item
    entries="$(yq -r \
        "${path} | to_entries | .[].key" \
        "${gBLUEPRINT_FILE}")" || return 1

    while IFS= read -r key; do
        [[ -z "${key}" ]] && continue

        # Read the complete resource configuration.
        item="$(KEY="${key}" yq -o=json -I=0 \
            "${path}[strenv(KEY)]" \
            "${gBLUEPRINT_FILE}")" || return 1

        # Invoke the callback once per resource.
        "${callback}" "${key}" "${item}" "${@}" || return 1

    done <<< "${entries}"
}

# ----------------------------------------------------------------------------------------------------------------------

# Stops when a project YAML file is missing from the current folder.
file_mustExists() {
    local file="${1:?File path is required}"
    if [[ ! -f "${file}" ]]; then
        error "File not found: '${file}'. Run the command from the project folder that has the CloudBP YAML files."
    fi
}

# Stops when the stage is not one of the supported values.
stage_validate() {
    local stage="${1:?Stage is required}"
    case "${stage}" in
        dev|hml|prd)
            ;;
        *)
            error "Invalid Stage: '${stage}'"
            ;;
    esac
}

pattern_resolve() {
    local pattern="${1:?Pattern is required}"
    local variable value placeholder
    while [[ "${pattern}" =~ \$\{([a-zA-Z_][a-zA-Z0-9_]*)\} ]]; do
        placeholder="${BASH_REMATCH[0]}"
        variable="${BASH_REMATCH[1]}"
        if [[ ! -v "${variable}" ]]; then
            error "UNDEFINED Variable '${variable}'"
        fi
        value="${!variable}"
        pattern="${pattern//"${placeholder}"/"${value}"}"
    done
    printf '%s\n' "${pattern}"
}

# ----------------------------------------------------------------------------------------------------------------------

# Prints the leaf entries of a YAML stage block, one "key<TAB>value<TAB>description" per line.
# A stage key overrides the value key. An entry without a value prints an empty value.
# A leaf without a description inherits the description of the nearest parent block.
# Parameters: YAML file, JSON path array (example: '["azure","config"]'), stage.
yaml_stageEntries() {
    local file="${1:?File path is required}"
    local path="${2:?JSON path is required}"
    local stage="${3:?Stage is required}"

    file_mustExists "${file}"
    yq -o=json '.' "${file}" | jq -r --arg s "${stage}" --argjson p "${path}" '
        def isleaf:
            if type == "object" then
                has("value")
                or ((has("description") or has("dev") or has("qa") or has("prd"))
                    and ((keys - ["description", "value", "dev", "qa", "prd"]) | length) == 0)
            else
                false
            end;

        def flat($p; $stage; $d):
            if type == "object" and (isleaf | not) then
                (if has("description") then .description else $d end) as $nd
                | to_entries[]
                | select(.key as $k | ["description", "dev", "qa", "prd"] | index($k) | not)
                | .key as $k
                | .value
                | flat(if $p == "" then $k else "\($p).\($k)" end; $stage; $nd)
            else
                (if type == "object" and has("description") then .description else $d end) as $dd
                | (if type == "object" then
                      (if has($stage) and .[$stage] != null then .[$stage]
                       elif has("value") then .value
                       else null
                       end)
                   else .
                   end) as $v
                | "\($p)\t\(if $v == null then "" else $v end)\t\(if $dd == null then "" else $dd end)"
            end;

        (getpath($p) // {})
        | flat(""; $s; null)
    ' | tr -d '\r'
}

# Creates or updates a property in an .env file.
#
# > update_env \
#    "../templates/app.env" \
#    "AZURE_STORAGE_ACCOUNT" \
#    "${STORAGE_ACCOUNT}"
update_env() {
    local file="${1}"
    local key="${2}"
    local value="${3}"
    local tmp

    tmp=$(mktemp) || return 1
    touch "${file}" || return 1

    awk -v key="${key}" -v value="${value}" '
        BEGIN { found = 0 }
        index($0, key "=") == 1 {
            if (!found) {
                print key "=" value
                found = 1
            }
            next
        }
        { print }
        END {
            if (!found) print key "=" value
        }
    ' "${file}" > "${tmp}" && mv "${tmp}" "${file}"
}

# Creates or updates a JSON property.
#
# > update_json \
# >   "../templates/local.settings.json" \
# >   '["Values","AzureWebJobsStorage"]' \
# >   "${STORAGE_CONNECTION_STRING}"
update_json() {
    local file="${1}"
    local path="${2}"
    local value="${3}"
    local tmp

    tmp=$(mktemp) || return 1

    jq \
        --arg value "${value}" \
        --argjson path "${path}" \
        'setpath($path; $value)' \
        "${file}" > "${tmp}" && mv "${tmp}" "${file}"
}

# EOF