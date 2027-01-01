# Azure App Configuration functions.
# shellcheck source=src/vendors/azure/commons/azr-commons.sh
source "$(dirname "${BASH_SOURCE[0]}")/azr-commons.sh"
# ---------------------------------------------------------------------------

azrAppConfig_purge() {
    local APPCONFIG_NAME="${1}"
    log "Checking App Configuration STORE soft delete '${APPCONFIG_NAME}' ..."
    local deleted_location
    deleted_location="$(az appconfig list-deleted \
        --query "[?name=='${APPCONFIG_NAME}'].location | [0]" \
        -o tsv)"
    if [[ -n "${deleted_location}" ]]; then
        log "Purging App Configuration STORE '${APPCONFIG_NAME}' (${deleted_location}) ..."
        printf "\n"
        az appconfig purge \
            --name "${APPCONFIG_NAME}" \
            --location "${deleted_location}" \
            --yes
        printf ' PURGED.'
        return 0
    fi
    return 1
}

# sku = free, standard OR premium.
# --sku free: the cheapest tier, a throwaway store.
# --sku standard: enables labels with more than a handful of keys and is the
# cheapest tier that fits normal use. Switch to 'free' for a throwaway store.
# The standard tier is billed roughly per day. Two weeks of use cost about R$ 100.00.
azrAppConfig_create() {
    local APPCONFIG_NAME="${1}"
    local max_retries=15
    local retry_delay=90
    for ((i=1; i<=max_retries; i++)); do
        log "Creating the App Configuration STORE '${APPCONFIG_NAME}' in '${gAZ_LOCATION}' (attempt ${i}/${max_retries}) ..."
        printf "\n"
        if az appconfig create \
            --name "${APPCONFIG_NAME}" \
            --resource-group "${gAZ_RG}" \
            --location "${gAZ_LOCATION}" \
			      --sku "${gAZ_TIER}" \
            --output none; then
            printf ' CREATED.'
            return 0
        fi
        if [[ ${i} -lt ${max_retries} ]]; then
            echo " STORE not available yet, waiting ${retry_delay}s ..."
            sleep "${retry_delay}"
        fi
    done
    error "Failed to create App Configuration STORE '${APPCONFIG_NAME}' in '${gAZ_LOCATION}'" >&2
}

# Data-plane access for the current user (passwordless authentication)
azrAppConfig_grantAccess() {
    local APPCONFIG_NAME="${1}"
    local APPCONFIG_ROLE="${2}"

    local APPCONFIG_ID
    APPCONFIG_ID=$(az appconfig show \
        --name "${APPCONFIG_NAME}" \
        --resource-group "${gAZ_RG}" \
        --query id -o tsv)
    log "App Configuration ID: '${APPCONFIG_ID}'."

    local USER_ID
    USER_ID=$(az ad signed-in-user show --query id -o tsv 2>/dev/null || true)
    log "Signed-in user ID: '${USER_ID:-(not resolved)}'."

    if [[ -n "${USER_ID}" ]]; then
        log "Granting '${APPCONFIG_ROLE}' to the signed-in user ..."
        printf "\n"
        az role assignment create \
            --assignee "${USER_ID}" \
            --role "${APPCONFIG_ROLE}" \
            --scope "${APPCONFIG_ID}" \
            --output none 2>/dev/null || echo "  (role assignment already exists or could not be created)"
        printf ' GRANTED.'
    else
        warn "Skipping role assignment, could not resolve the signed-in user (service principal or managed identity login). Grant read access manually if needed."
    fi
}

azrAppConfig_purgeAndCreate() {
    local -n resObj="${1:?resObj is required}"
    local resource="${resObj[0]}"
    local display="${resObj[1]}"
    local resourceName="${resObj[3]}"
    log "Checking the ${display}: '${resourceName}' ..."
    if ! azrResource_exists az appconfig show --name "${resourceName}" --resource-group "${gAZ_RG}"; then
        azrResourceProvider_register "Microsoft.AppConfiguration"
        if azrAppConfig_purge "${resourceName}"; then
            echo "Waiting for STORE to become available..."
        fi
        azrAppConfig_create "${resourceName}"

        azrRegistry_set "${resource}.name" "${resourceName}"

        azrAppConfig_grantAccess "${resourceName}" "App Configuration Data Reader"

        local APPCONFIG_ENDPOINT
        APPCONFIG_ENDPOINT=$(az appconfig show \
            --name "${resourceName}" \
            --resource-group "${gAZ_RG}" \
            --query endpoint -o tsv)
        log "App Configuration ENDPOINT: '${APPCONFIG_ENDPOINT}'."
        azrRegistry_set "${resource}.endpoint" "${APPCONFIG_ENDPOINT}"
    fi
}

# Sets one key and value in App Configuration for a stage label.
# DESCRIPTION is optional. The description is set only when it is not empty.
azrAppConfig_setKeyValue() {
    local APPCONFIG_NAME="${1:?App Configuration name is required}"
    local KEY="${2:?Key is required}"
    local VALUE="${3?Value is required}"
    local LABEL="${4:?Label is required}"
    local DESCRIPTION="${5:-}"
    local args=(--name "${APPCONFIG_NAME}" --key "${KEY}" --value "${VALUE}" --label "${LABEL}")
    if [[ -n "${DESCRIPTION}" ]]; then
        args+=(--description "${DESCRIPTION}")
    fi

    if ! az appconfig kv set "${args[@]}" \
        --yes \
        --output none; then
        error "Failed to set App Configuration key '${KEY}' (label '${LABEL}') in '${APPCONFIG_NAME}'"
    fi
    printf ' SET.'
}

# Sets one feature flag in App Configuration for a stage label.
# VALUE is true or false. DESCRIPTION is optional.
azrAppConfig_setFeatureValue() {
    local APPCONFIG_NAME="${1:?App Configuration name is required}"
    local FEATURE="${2:?Feature name is required}"
    local VALUE="${3:?Feature value is required}"
    local LABEL="${4:?Label is required}"
    local DESCRIPTION="${5:-}"
    local args=(--name "${APPCONFIG_NAME}" --feature "${FEATURE}" --label "${LABEL}")
    if [[ -n "${DESCRIPTION}" ]]; then
        args+=(--description "${DESCRIPTION}")
    fi

    if ! az appconfig feature set "${args[@]}" \
        --yes \
        --output none; then
        error "Failed to set feature '${FEATURE}' (label '${LABEL}') in '${APPCONFIG_NAME}'"
    fi
    if [[ "${VALUE,,}" == "false" ]]; then
        if ! az appconfig feature disable \
            --name "${APPCONFIG_NAME}" \
            --feature "${FEATURE}" \
            --label "${LABEL}" \
            --yes \
            --output none; then
            error "Failed to disable feature '${FEATURE}' (label '${LABEL}') in '${APPCONFIG_NAME}'"
        fi
        printf ' DISABLED.'
    else
        printf ' ENABLED.'
    fi
}

azrAppConfig_delete() {
    local -n resObj="${1:?resObj is required}"
    local resource="${resObj[0]}"
    local display="${resObj[1]}"
    local resourceName="${resObj[3]}"
    log "Checking ${display}: '${resourceName}' ..."
    if azrResource_exists az appconfig show \
        --name "${resourceName}" \
        --resource-group "${gAZ_RG}"; then
        log "Deleting ${display}: '${resourceName}' ..."
        printf "\n"
        az appconfig delete \
            --name "${resourceName}" \
            --resource-group "${gAZ_RG}" \
            --output none \
            --yes
        printf " DELETED."

        azrRegistry_del "${resource}"

        if azrAppConfig_purge "${resourceName}"; then
            echo "Waiting for STORE to become available ..."
        fi
    fi
}

# EOF
