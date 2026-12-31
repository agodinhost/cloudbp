# Azure Container Apps functions.
# shellcheck source=src/vendors/azure/commons/azr-commons.sh
source "$(dirname "${BASH_SOURCE[0]}")/azr-commons.sh"

# Installs the containerapp CLI extension if it is not present.
azrContainerApps_extensionEnsure() {
    log "Checking the 'containerapp' CLI extension ..."
    if ! azrResource_exists az extension show --name containerapp; then
        log "Installing the 'containerapp' CLI extension ..."
        if ! az extension add --name containerapp --yes --output none; then
            error "Failed to install the 'containerapp' CLI extension."
        fi
        printf ' INSTALLED.'
    fi
}

# Generates the default Container Registry name.
# ACR names allow only lowercase letters and numbers.
azrContainerApps_registryDefaultName() {
    local PREFIX ACR_SHORT
    PREFIX="$(printf '%s' "${gAPP_NAME}" | tr '[:upper:]' '[:lower:]' | tr -cd 'a-z0-9')"
    PREFIX="${PREFIX:0:40}"
    ACR_SHORT="$(azrSchema_get "containerRegistry.shortName")"
    printf '%s%s%s\n' "${PREFIX}" "${ACR_SHORT}" "${gCUR_STAGE}"
}

azrContainerApps_registryEnsure() {
    local ACR_NAME="${1}"

    if [[ ! "${ACR_NAME}" =~ ^[a-z0-9]{5,50}$ ]]; then
        error "Invalid Container Registry name: ${ACR_NAME} - Use 5-50 lowercase letters or numbers only"
    fi

    log "Checking the Container Registry '${ACR_NAME}' ..."
    if ! azrResource_exists az acr show \
        --name "${ACR_NAME}" \
        --resource-group "${gAZ_RG}"; then
        azrResourceProvider_register "Microsoft.ContainerRegistry"
        log "Creating the Container Registry '${ACR_NAME}' in '${gAZ_LOCATION}' ..."
        if ! az acr create \
            --name "${ACR_NAME}" \
            --resource-group "${gAZ_RG}" \
            --location "${gAZ_LOCATION}" \
            --sku Basic \
            --admin-enabled true \
            --output none; then
            error "Failed to create the Container Registry '${ACR_NAME}' in '${gAZ_LOCATION}'."
        fi
        printf ' CREATED.'
    fi
    azrRegistry_set "$(azrSchema_get "registryKeys.acrName")" "${ACR_NAME}"
}

azrContainerApps_environmentEnsure() {
    local ENV_NAME="${1}"

    local WORKSPACE_NAME
    WORKSPACE_NAME="$(azrRegistry_get "$(azrSchema_get "registryKeys.openTelemetryName")")"
    if [[ -z "${WORKSPACE_NAME}" ]]; then
        error "Log Analytics workspace is missing in registry.yaml. Run 'bash cloudbp.sh create openTelemetry' first."
    fi

    log "Checking the Container Apps Environment '${ENV_NAME}' ..."
    if ! azrResource_exists az containerapp env show \
        --name "${ENV_NAME}" \
        --resource-group "${gAZ_RG}"; then
        azrResourceProvider_register "Microsoft.App"

        local WORKSPACE_ID WORKSPACE_KEY
        log "Reading the Log Analytics workspace '${WORKSPACE_NAME}' ..."
        WORKSPACE_ID="$(az monitor log-analytics workspace show \
            --resource-group "${gAZ_RG}" \
            --workspace-name "${WORKSPACE_NAME}" \
            --query customerId \
            --output tsv)"
        if [[ -z "${WORKSPACE_ID}" ]]; then
            error "Could not read the Log Analytics workspace ID of '${WORKSPACE_NAME}'."
        fi
        printf ' OK.'

        log "Reading the Log Analytics workspace KEY ..."
        WORKSPACE_KEY="$(az monitor log-analytics workspace get-shared-keys \
            --resource-group "${gAZ_RG}" \
            --workspace-name "${WORKSPACE_NAME}" \
            --query primarySharedKey \
            --output tsv)"
        if [[ -z "${WORKSPACE_KEY}" ]]; then
            error "Could not read the Log Analytics workspace KEY of '${WORKSPACE_NAME}'."
        fi
        printf ' OK.'

        local ENV_PATH ENV_JSON
        ENV_PATH="$(azrBlueprint_path "aca.environment")"
        ENV_JSON="$(yq -o=json -I=0 "${ENV_PATH} // {}" "${gBLUEPRINT_FILE}")"

        local args=()
        local arg
        while IFS= read -r arg; do
            args+=("${arg}")
        done < <(azrJson_toArgs "${ENV_JSON}" "name")

        log "Creating the Container Apps Environment '${ENV_NAME}' in '${gAZ_LOCATION}' ..."
        printf '\n'
        if ! az containerapp env create \
            --name "${ENV_NAME}" \
            --resource-group "${gAZ_RG}" \
            --location "${gAZ_LOCATION}" \
            --logs-workspace-id "${WORKSPACE_ID}" \
            --logs-workspace-key "${WORKSPACE_KEY}" \
            "${args[@]}" \
            --output none; then
            error "Failed to create the Container Apps Environment '${ENV_NAME}' in '${gAZ_LOCATION}'."
        fi
        printf ' CREATED.'
    fi
    azrRegistry_set "$(azrSchema_get "registryKeys.containerAppsName")" "${ENV_NAME}"
}

# Creates one Container App when it does not exist.
# > azrContainerApps_containerEnsure KEY JSON ENV_NAME ACR_LOGIN_SERVER
azrContainerApps_containerEnsure() {
    local key="${1}"
    local json="${2}"
    local ENV_NAME="${3}"
    local ACR_LOGIN_SERVER="${4}"

    local APP_NAME
    APP_NAME="$(jq -j -r '.name // empty' <<< "${json}")"
    if [[ -z "${APP_NAME}" ]]; then
        APP_NAME="${gAPP_NAME}-${key}-${gCUR_STAGE}"
    fi

    local IMAGE
    IMAGE="$(jq -j -r '.image // empty' <<< "${json}")"
    if [[ -z "${IMAGE}" ]]; then
        IMAGE="mcr.microsoft.com/k8se/quickstart:latest"
    fi

    local args=()
    local arg
    while IFS= read -r arg; do
        args+=("${arg}")
    done < <(azrJson_toArgs "${json}" "name,image")

    log "Checking the Container App '${APP_NAME}' ..."
    if ! azrResource_exists az containerapp show \
        --name "${APP_NAME}" \
        --resource-group "${gAZ_RG}"; then
        log "Creating the Container App '${APP_NAME}' ..."
        printf '\n'
        if ! az containerapp create \
            --name "${APP_NAME}" \
            --resource-group "${gAZ_RG}" \
            --environment "${ENV_NAME}" \
            --image "${IMAGE}" \
            "${args[@]}" \
            --output none; then
            error "Failed to create the Container App '${APP_NAME}'."
        fi
        printf ' CREATED.'
    fi

    # Ensure the System-Assigned Managed Identity is assigned.
    local IDENTITY
    IDENTITY="$(az containerapp show \
        --name "${APP_NAME}" \
        --resource-group "${gAZ_RG}" \
        --query identity.principalId \
        --output tsv 2>/dev/null || true)"
    if [[ -n "${IDENTITY}" && "${IDENTITY}" != "null" ]]; then
        printf ' IDENTITY EXISTS.'
    else
        log "Assigning the System-Assigned Managed Identity to '${APP_NAME}' ..."
        if ! az containerapp identity assign \
            --name "${APP_NAME}" \
            --resource-group "${gAZ_RG}" \
            --system-assigned \
            --output none; then
            error "Failed to assign the System-Assigned Managed Identity to '${APP_NAME}'."
        fi
        printf ' IDENTITY ASSIGNED.'
    fi

    # Link the Container Registry with the managed identity.
    log "Configuring the Container Registry access for '${APP_NAME}' ..."
    if az containerapp registry set \
        --name "${APP_NAME}" \
        --resource-group "${gAZ_RG}" \
        --server "${ACR_LOGIN_SERVER}" \
        --identity system \
        --output none 2>/dev/null; then
        printf ' REGISTRY SET.'
    else
        warn "Could not set the Container Registry access for '${APP_NAME}'. Set it manually if needed."
    fi

    azrRegistry_set "$(azrSchema_get "registryKeys.containerAppsContainers").${key}" "${APP_NAME}"
}

azrContainerApps_containersEnsure() {
    local ENV_NAME="${1}"
    local ACR_LOGIN_SERVER="${2}"

    local CONTAINERS_PATH
    CONTAINERS_PATH="$(azrBlueprint_path "aca.containers")"

    blueprint_forEach \
        "${CONTAINERS_PATH}" \
        azrContainerApps_containerEnsure \
        "${ENV_NAME}" \
        "${ACR_LOGIN_SERVER}"
}

azrContainerApps_create() {
    local -n resObj="${1:?resObj is required}"
    local resource="${resObj[0]}"
    local display="${resObj[1]}"
    local ENV_NAME="${resObj[3]}"

    log "${display}: ${ENV_NAME}"
    azrContainerApps_extensionEnsure

    local ACR_NAME
    ACR_NAME="$(azrRegistry_get "$(azrSchema_get "registryKeys.acrName")")"
    if [[ -z "${ACR_NAME}" ]]; then
        ACR_NAME="$(blueprint_resolve "aca.registryName" "$(azrContainerApps_registryDefaultName)")"
    fi
    azrContainerApps_registryEnsure "${ACR_NAME}"

    local ACR_LOGIN_SERVER
    log "Reading the Container Registry LOGIN SERVER of '${ACR_NAME}' ..."
    ACR_LOGIN_SERVER="$(az acr show \
        --name "${ACR_NAME}" \
        --resource-group "${gAZ_RG}" \
        --query loginServer \
        --output tsv)"
    if [[ -z "${ACR_LOGIN_SERVER}" ]]; then
        error "Could not read the Container Registry LOGIN SERVER of '${ACR_NAME}'."
    fi
    printf ' OK.'
    log "Container Registry LOGIN SERVER: ${ACR_LOGIN_SERVER}"

    azrContainerApps_environmentEnsure "${ENV_NAME}"
    azrContainerApps_containersEnsure "${ENV_NAME}" "${ACR_LOGIN_SERVER}"
    azrRegistry_set "${resource}.name" "${ENV_NAME}"
}

azrContainerApps_delete() {
    local -n resObj="${1:?resObj is required}"
    local resource="${resObj[0]}"
    local display="${resObj[1]}"
    local ENV_NAME="${resObj[3]}"

    local CONTAINERS KEY APP_NAME CONTAINERS_PATH
    CONTAINERS_PATH="$(azrBlueprint_path "aca.containers")"
    CONTAINERS="$(yq -r "${CONTAINERS_PATH} // {} | keys | .[]" "${gBLUEPRINT_FILE}")"
    while IFS= read -r KEY; do
        [[ -z "${KEY}" ]] && continue
        APP_NAME="$(    azrRegistry_get "$(azrSchema_get "registryKeys.containerAppsContainers").${KEY}")"
        [[ -z "${APP_NAME}" ]] && continue

        log "Checking the Container App '${APP_NAME}' ..."
        if azrResource_exists az containerapp show \
            --name "${APP_NAME}" \
            --resource-group "${gAZ_RG}"; then
            log "Deleting the Container App '${APP_NAME}' ..."
            printf '\n'
            az containerapp delete \
                --name "${APP_NAME}" \
                --resource-group "${gAZ_RG}" \
                --yes \
                --output none
            printf ' DELETED.'
        fi
    done <<< "${CONTAINERS}"

    log "Checking the ${display} Environment '${ENV_NAME}' ..."
    if azrResource_exists az containerapp env show \
        --name "${ENV_NAME}" \
        --resource-group "${gAZ_RG}"; then
        log "Deleting the ${display} Environment '${ENV_NAME}' ..."
        printf '\n'
        az containerapp env delete \
            --name "${ENV_NAME}" \
            --resource-group "${gAZ_RG}" \
            --yes \
            --output none
        printf ' DELETED.'
    fi
    azrRegistry_del "${resource}"

    # Delete the Container Registry only when these scripts created it with the
    # default name. A name from the parameters can be shared with other apps.
    local ACR_NAME ACR_DEFAULT_NAME
    ACR_NAME="$(azrRegistry_get "$(azrSchema_get "registryKeys.acrName")")"
    ACR_DEFAULT_NAME="$(azrContainerApps_registryDefaultName)"
    if [[ -n "${ACR_NAME}" && "${ACR_NAME}" != "${ACR_DEFAULT_NAME}" ]]; then
        log "Container Registry '${ACR_NAME}' is not the default name '${ACR_DEFAULT_NAME}'. It is kept."
        printf ' KEPT.'
    elif [[ -n "${ACR_NAME}" ]]; then
        log "Checking the Container Registry '${ACR_NAME}' ..."
        if azrResource_exists az acr show \
            --name "${ACR_NAME}" \
            --resource-group "${gAZ_RG}"; then
            log "Deleting the Container Registry '${ACR_NAME}' ..."
            printf '\n'
            az acr delete \
                --name "${ACR_NAME}" \
                --resource-group "${gAZ_RG}" \
                --yes \
                --output none
            printf ' DELETED.'
        fi
    fi
    azrRegistry_del "$(azrSchema_get "registryKeys.acr")"
}

# EOF
