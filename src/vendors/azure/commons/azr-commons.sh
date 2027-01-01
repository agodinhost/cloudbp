# shellcheck source=src/commons.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../../commons.sh"

# Shared Azure functions. Per-resource files import this file.
# commons.sh already sets the shell options and MSYS_NO_PATHCONV.

# The project YAML files are in the folder where the command runs,
# not in the tool folder.
declare -g gAZR_SCHEMA_FILE="${gCLOUDBP_HOME}/src/vendors/azure/commons/azr-schema.yaml"
# Convert Git Bash paths to Windows paths when necessary.
if command -v cygpath >/dev/null 2>&1; then
    gAZR_SCHEMA_FILE="$(cygpath -w "${gAZR_SCHEMA_FILE}")"
fi

declare -g gAZ_RG=""
declare -ga gACTION_ARGS=()

# ----------------------------------------------------------------------------------------------------------------------

azrRegistry_rgLoad() {
    registry_appLoad
    gAZ_RG="$(azrRegistry_req "resourceGroup.name")"
    log "Resource Group: '${gAZ_RG}'."
}

azr_check() {
    log 'Azure CLI installed?'
    if ! command -v az >/dev/null 2>&1; then
        printf ' NOPE!'
        error "The Azure CLI is not installed OR not on PATH"
    fi
    printf ' YES.'
    log 'Azure CLI logged in?'
    if ! az account show >/dev/null 2>&1; then
        printf ' NOPE!'
        error "The Azure CLI is not logged in. Run 'az login' first"
    fi
    printf ' YES.'
    log 'The yaml parser, yq, is installed?'
    if ! yq --version >/dev/null 2>&1; then
        printf ' NOPE!'
        error "yq is not installed OR not on PATH"
    fi
    printf ' YES.'
    log 'The json parser, jq, is installed?'
    if ! jq --version >/dev/null 2>&1; then
        printf ' NOPE!'
        error "jq is not installed OR not on PATH"
    fi
    printf ' YES.'
}

# ----------------------------------------------------------------------------------------------------------------------

# Reads a YAML property using the current stage context.
azrRegistry_get() {
    local path="${1:?Property path is required}"
    registry_get ".azure.${gCUR_STAGE}.${path#.}"
}

# Reads a required YAML property using the current stage context.
azrRegistry_req() {
    local path="${1:?Property path is required}"
    registry_req ".azure.${gCUR_STAGE}.${path#.}"
}

# Creates or updates a YAML string property.
# Uses the current stage as path context.
azrRegistry_set() {
    local path="${1:?Property path is required}"
    local value="${2?Property value is required}"
    registry_set ".azure.${gCUR_STAGE}.${path#.}" "${value}"
}

# Sets a YAML property only when it has no existing value.
# Uses the current stage as path context.
azrRegistry_once() {
    local path="${1:?Property path is required}"
    local value="${2?Property value is required}"
    registry_once ".azure.${gCUR_STAGE}.${path#.}" "${value}"
}

# Deletes a YAML property.
# Uses the current stage as path context.
azrRegistry_del() {
    local path="${1:?Property path is required}"
    registry_del ".azure.${gCUR_STAGE}.${path#.}"
}

# Checks whether an Azure CLI read command finds the resource.
# Prints the standard state line and returns 0 when the resource exists.
# > if azrResource_exists az group show --name "${RG_NAME}"; then
azrResource_exists() {
    if "$@" >/dev/null 2>&1; then
        printf ' ALREADY EXISTS.'
        return 0
    fi
    printf ' DOES NOT EXISTS!'
    return 1
}

# Stops when the resource is already recorded for the current stage.
azrRegistry_notCreated() {
    local path="${1:?Property path is required}"
    local label="${2:?Resource label is required}"
    local name

    name="$(azrRegistry_get "${path}")"
    if [[ -n "${name}" ]]; then
        error "${label} '${name}' ALREADY CREATED"
    fi
}

# Resolves a parameter path. A stage value overrides the app default.
# MOVE: should be in commons.sh
azrBlueprint_path() {
    local SHORT_PATH="${1}"
    local STAGE_PATH=".azure.${gCUR_STAGE}.${SHORT_PATH}"
    if yq -e "${STAGE_PATH}" "${gBLUEPRINT_FILE}" >/dev/null 2>&1; then
        printf '%s\n' "${STAGE_PATH}"
        return 0
    fi
    printf '.azure.%s\n' "${SHORT_PATH}"
}

# ---------------------------------------------------------------------------
# Converts a JSON object into az CLI arguments.
# Each key becomes --kebab-case with its value.
# A list of objects becomes repeated --flag key=value groups.
# Another object becomes a JSON string. "tags" becomes key=value pairs.
# KEYS_TO_SKIP is a comma-separated list of keys to ignore.
azrJson_toArgs() {
    local JSON="${1}"
    local KEYS_TO_SKIP="${2:-}"

    jq -r --arg skipKeys "${KEYS_TO_SKIP}" '
        def kebab:
            gsub("(?<a>[a-z0-9])(?<b>[A-Z])"; "\(.a)-\(.b)") | ascii_downcase;

        def make_args($key; $value):
            ("--" + ($key | kebab)) as $flag
            | ($value | type) as $type
            | if $type == "boolean" or $type == "number" or $type == "string" then
                  [$flag, ($value | tostring)]
              elif $type == "array" then
                  if ($value | length) == 0 then []
                  elif ($value[0] | type) == "object" then
                      $value
                      | map([$flag] + [to_entries[] | "\(.key)=\(.value)"])
                      | add
                  else
                      [$flag] + ($value | map(tostring))
                  end
              elif $type == "object" then
                  if $key == "tags" then
                      [$flag] + ($value | to_entries | map("\(.key)=\(.value)"))
                  else
                      [$flag, ($value | tojson)]
                  end
              else [] end;

        ($skipKeys | split(",") | map(select(length > 0))) as $skip
        | to_entries
        | map(select(.key as $key | ($skip | index($key)) == null))
        | map(select(.value != null and .value != ""))
        | map(make_args(.key; .value))
        | add // []
        | .[]
    ' <<< "${JSON}" | tr -d '\r'
}

# ---------------------------------------------------------------------------
# Ensures that an Azure Resource Provider is registered.
# Registers the provider only when necessary.
#
# > RESOURCE_PROVIDERS=(
# >   "Microsoft.Storage"
# >   "Microsoft.DocumentDB"
# >   "Microsoft.ServiceBus"
# >   "Microsoft.App"
# >   "Microsoft.DBforPostgreSQL"
# > )
# > for provider in "${RESOURCE_PROVIDERS[@]}"; do
# >   azrResourceProvider_register "${provider}" || exit 1
# > done
azrResourceProvider_register() {
    local NAMESPACE="${1}"
    local state

    log "Checking Azure Resource Provider: '${NAMESPACE}' ..."
    state=$(az provider show \
        --namespace "${NAMESPACE}" \
        --query "registrationState" \
        --output tsv) || return 1
    if [[ "${state}" == "Registered" ]]; then
        printf ' ALREADY REGISTERED.'
        return 0
    else
        printf ' NOT REGISTERED!'
    fi

    log "Registering Resource Provider: '${NAMESPACE}' ..."
    az provider register \
        --namespace "${NAMESPACE}" \
        --wait \
        --output none || return 1
    printf ' REGISTERED.'
}

# ----------------------------------------------------------------------------------------------------------------------

# Validates the Azure Special Name (name for Storage Account)
azrSpecial_nameValidate() {
    local SA_NAME="${1}"
    if [[ ! "${SA_NAME}" =~ ^[a-z0-9]{3,24}$ ]]; then
        error "Invalid Storage Account name: ${SA_NAME} - Use 3-24 lowercase letters or numbers only"
    fi
}

# Generates a valid Azure Special Name (name for Storage Account).
# Format: <sanitized-app-name><random-suffix>
# Maximum length: 24 characters.
azrSpecial_nameGenerate() {
    local APPNAME="${1}"
    # Generate an 4-character random suffix.
    local suffix
    suffix=""
    if command -v uuidgen >/dev/null 2>&1; then
        suffix="$(uuidgen | tr -d '-' | tr '[:upper:]' '[:lower:]' | cut -c1-4)"
    elif command -v openssl >/dev/null 2>&1; then
        suffix="$(openssl rand -hex 8 | cut -c1-4)"
    else
        suffix="$(date +%s%N | sha256sum | cut -c1-4)"
    fi
    # Convert to lowercase and remove invalid characters.
    local prefix
    prefix="$(printf '%s' "${APPNAME}" |
        tr '[:upper:]' '[:lower:]' |
        tr -cd 'a-z0-9')"
    # Reserve 4 characters for the suffix.
    prefix="${prefix:0:20}"
    # Ensure the prefix is not empty.
    if [[ -z "${prefix}" ]]; then
        prefix="sa"
    fi
    printf '%s%s\n' "${prefix}" "${suffix}"
}

azrSpecial_namePrepare() {
    local -n resObj="${1:?resObj is required}"
    local name="${resObj[3]}"
    local specialName
    specialName="$(azrSpecial_nameGenerate "${name}")"
    azrSpecial_nameValidate "${specialName}"
    resObj[3]="${specialName}"
}

# ----------------------------------------------------------------------------------------------------------------------

# Reads a YAML property.
azrSchema_get() {
    local path="${1:?Path is required}"
    file_mustExists "${gAZR_SCHEMA_FILE}"
    yq -r ".schema.azure.${path} // \"\"" "${gAZR_SCHEMA_FILE}"
}

# Reads a required YAML property.
# resObj[0] = resource
# resObj[1] = displayName
# resObj[2] = shortName
# resObj[3] = resourceName
azrSchema_getResource() {
    local -n resObj="${1:?resObj is required}"
    local resource value lowerResource
    # resObj[0] = resource
    resource="${resObj[0]}"
    value="$(azrSchema_get "${resource}")"
    if [[ -z "${value}" ]]; then
        error "Resource NOT FOUND: '${resource}'"
    fi
    lowerResource="${resource,,}"
    # resObj[1] = displayName, defaults to the lowercase resource name
    value="$(azrSchema_get "${resource}.displayName")"
    resObj+=("${value:-$lowerResource}")
    # resObj[2] = shortName, defaults to the lowercase resource name
    value="$(azrSchema_get "${resource}.shortName")"
    resObj+=("${value:-$lowerResource}")
}

# Stops when the resource is already recorded for the current stage.
azrResource_notCreatedYet() {
    local -n resObj="${1:?resObj is required}"
    local resource display name
    resource="${resObj[0]}"
    display="${resObj[1]}"
    name="$(azrRegistry_get "${resource}.name")"
    if [[ -n "${name}" ]]; then
        error "${display} '${name}' ALREADY CREATED"
    fi
}

azrResource_alreadyCreated() {
    local -n resObj="${1:?resObj is required}"
    local resource display name
    resource="${resObj[0]}"
    display="${resObj[1]}"
    name="$(azrRegistry_get "${resource}.name")"
    if [[ -z "${name}" ]]; then
        error "${display} NOT FOUND in registry.yaml - NOTHING TO DELETE"
    fi
    # resObj[3] = name
    resObj+=("${name}")
}

azrResource_prepareName() {
    local -n resObj="${1:?resObj is required}"
    local resource display short
    resource="${resObj[0]}"
    display="${resObj[1]}"
    short="${resObj[2]}"

    local userName name namingPattern
    userName="$(blueprint_get ".azure.${resource}.name")"
    if [[ -z "${userName}" ]]; then
        namingPattern="$(blueprint_get ".app.namingPattern")"
        if [[ -z "${namingPattern}" ]]; then
            name="${gAPP_NAME}-${short}-${gCUR_STAGE}"
        else
            name="$(pattern_resolve "$namingPattern")"
            if [[ -z "${name}" ]]; then
                warn "Could not resolve the namingPattern '${namingPattern}'"
            fi
        fi
    else
        name="${userName}"
    fi

    # resObj[3] = name
    resObj+=("${name:-$resource}")
}

azrCreate_prepare() {
    local resource="${1:?resource is required}"
    gACTION_ARGS=("${resource}")

    azr_check
    if [[ "${resource}" == "resourceGroup" ]]; then
        registry_appLoad
    else
        azrRegistry_rgLoad
    fi

    azrSchema_getResource gACTION_ARGS
    blueprint_resourceDeclared ".azure.${gACTION_ARGS[0]}"
    azrResource_notCreatedYet gACTION_ARGS
    azrResource_prepareName gACTION_ARGS
}

azrDelete_prepare() {
    local resource="${1:?resource is required}"
    gACTION_ARGS=("${resource}")

    azr_check
    if [[ "${resource}" == "resourceGroup" ]]; then
        registry_appLoad
    else
        azrRegistry_rgLoad
    fi

    azrSchema_getResource gACTION_ARGS
    blueprint_resourceDeclared ".azure.${gACTION_ARGS[0]}"
    azrResource_alreadyCreated gACTION_ARGS
}

# EOF
