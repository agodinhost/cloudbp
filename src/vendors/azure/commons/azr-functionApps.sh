# Azure Function App functions.
# shellcheck source=src/vendors/azure/commons/azr-commons.sh
source "$(dirname "${BASH_SOURCE[0]}")/azr-commons.sh"
# ---------------------------------------------------------------------------
#TODO: today we are creating ONE function - but the configuration should support more than one function.

azrFunctionApps_preconditions() {
    log 'Azure Functions Core Tools installed?'
    # The Core Tools installer does not always add 'func' to the PATH.
    FUNC="${FUNC:-func}"
    if ! command -v "${FUNC}" >/dev/null 2>&1; then
        for candidate in \
        "/c/Program Files/Microsoft/Azure Functions Core Tools/func.exe" \
        "/c/Program Files (x86)/Microsoft/Azure Functions Core Tools/func.exe"; do
            if [ -x "${candidate}" ]; then
                FUNC="${candidate}"
                break
            fi
        done
    fi
    if ! command -v "${FUNC}" >/dev/null 2>&1; then
        printf ' NOPE!'
        error "The Azure Functions Core Tools is not installed"
    fi
    printf ' YES.'
    log "Azure Functions Core Tools: $("${FUNC}" --version | tail -1)"
}


#TODO: the parameters below should be loaded according to a configuration inside the blueprint.yaml
azrFunctionApps_parametersCreate() {
    local FUNCTION_NAME="${1}"

    local SBUS_TOPIC SBUS_SUBSCRIPTION SBUS_CONNECTION
    SBUS_TOPIC="$(azrRegistry_req "$(azrSchema_get "registryKeys.serviceBusTopic")")"
    SBUS_SUBSCRIPTION="$(azrRegistry_req "$(azrSchema_get "registryKeys.serviceBusSubscription")")"
    SBUS_CONNECTION="$(azrRegistry_req "$(azrSchema_get "registryKeys.serviceBusConnection")")"

    local CONTAINERS_PATH CONTAINER_KEY
    CONTAINERS_PATH="$(azrBlueprint_path "cosmosdb.database.containers")"
    CONTAINER_KEY="$(yq -r "${CONTAINERS_PATH} // {} | keys | .[0]" "${gBLUEPRINT_FILE}")"
    if [[ -z "${CONTAINER_KEY}" ]]; then
        error "No Cosmos DB container found in blueprint.yaml"
    fi

    local COSMOSDB_ENDPOINT COSMOSDB_KEY COSMOSDB_DATABASE COSMOSDB_CONTAINER
    COSMOSDB_ENDPOINT="$(azrRegistry_req "$(azrSchema_get "registryKeys.cosmosdbEndpoint")")"
    COSMOSDB_KEY="$(azrRegistry_req "$(azrSchema_get "registryKeys.cosmosdbKey")")"
    COSMOSDB_DATABASE="$(azrRegistry_req "$(azrSchema_get "registryKeys.cosmosdbDatabaseName")")"
    COSMOSDB_CONTAINER="$(azrRegistry_req "$(azrSchema_get "registryKeys.cosmosdbContainers").${CONTAINER_KEY}")"

    log "Setting the Function App application settings ..."
    if ! az functionapp config appsettings set \
        --name "${FUNCTION_NAME}" \
        --resource-group "${gAZ_RG}" \
        --settings \
        "SERVICEBUS_CONNECTION=${SBUS_CONNECTION}" \
        "SERVICEBUS_TOPIC=${SBUS_TOPIC}" \
        "SERVICEBUS_WORKER_SUBSCRIPTION=${SBUS_SUBSCRIPTION}" \
        "COSMOSDB_ENDPOINT=${COSMOSDB_ENDPOINT}" \
        "COSMOSDB_KEY=${COSMOSDB_KEY}" \
        "COSMOSDB_DATABASE=${COSMOSDB_DATABASE}" \
        "COSMOSDB_SALDOS_CONTAINER=${COSMOSDB_CONTAINER}" \
        --output none; then
        error "Failed to set the application settings of the Function App '${FUNCTION_NAME}'."
    fi
    printf ' UPDATED.'
}

azrFunctionApps_create() {
    local -n resObj="${1:?resObj is required}"
    local resource="${resObj[0]}"
    local display="${resObj[1]}"
    local FUNCTION_NAME="${resObj[3]}"

    local RUNTIME RUNTIME_VERSION FUNCTIONS_VERSION OS_TYPE
    RUNTIME="$(blueprint_resolve "function.runtime" "java")"
    RUNTIME_VERSION="$(blueprint_resolve "function.runtimeVersion" "21")"
    FUNCTIONS_VERSION="$(blueprint_resolve "function.functionsVersion" "4")"
    OS_TYPE="$(blueprint_resolve "function.osType" "Linux")"

    local STORAGE_NAME
    STORAGE_NAME="$(azrRegistry_req "$(azrSchema_get "registryKeys.storageAccountName")")"

    log "Checking the ${display} '${FUNCTION_NAME}' ..."
    if ! azrResource_exists az functionapp show \
        --name "${FUNCTION_NAME}" \
        --resource-group "${gAZ_RG}"; then
        azrResourceProvider_register "Microsoft.Web"

        log "Creating the ${display} '${FUNCTION_NAME}' in '${gAZ_LOCATION}' ..."
        if ! az functionapp create \
            --name "${FUNCTION_NAME}" \
            --resource-group "${gAZ_RG}" \
            --storage-account "${STORAGE_NAME}" \
            --consumption-plan-location "${gAZ_LOCATION}" \
            --runtime "${RUNTIME}" \
            --runtime-version "${RUNTIME_VERSION}" \
            --functions-version "${FUNCTIONS_VERSION}" \
            --os-type "${OS_TYPE}" \
            --output none; then
            error "Failed to create the ${display} '${FUNCTION_NAME}' in '${gAZ_LOCATION}'."
        fi
        printf ' CREATED.'

        azrFunctionApps_parametersCreate "${FUNCTION_NAME}"
    fi
    azrRegistry_set "${resource}.name" "${FUNCTION_NAME}"
}

azrFunctionApps_delete() {
    local -n resObj="${1:?resObj is required}"
    local resource="${resObj[0]}"
    local display="${resObj[1]}"
    local FUNCTION_NAME="${resObj[3]}"

    log "Checking the ${display} '${FUNCTION_NAME}' ..."
    if azrResource_exists az functionapp show \
        --name "${FUNCTION_NAME}" \
        --resource-group "${gAZ_RG}"; then
        log "Deleting the ${display} '${FUNCTION_NAME}' ..."
        printf "\n"
        az functionapp delete \
            --name "${FUNCTION_NAME}" \
            --resource-group "${gAZ_RG}" \
            --output none
        printf " DELETED."
    fi
    azrRegistry_del "${resource}"
}

# EOF
