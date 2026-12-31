# Azure Cosmos DB functions.
# shellcheck source=src/vendors/azure/commons/azr-commons.sh
source "$(dirname "${BASH_SOURCE[0]}")/azr-commons.sh"

azrCosmosdb_setEndpoint() {
    local COSMOSDB_NAME="${1}"

    local COSMOSDB_ENDPOINT COSMOSDB_KEY
    log "Reading the Cosmos DB ENDPOINT of '${COSMOSDB_NAME}' ..."
    COSMOSDB_ENDPOINT="$(az cosmosdb show \
        --name "${COSMOSDB_NAME}" \
        --resource-group "${gAZ_RG}" \
        --query documentEndpoint \
        --output tsv)"
    if [[ -z "${COSMOSDB_ENDPOINT}" ]]; then
        error "Could not read the Cosmos DB ENDPOINT of '${COSMOSDB_NAME}'."
    fi
    printf ' OK.'
    azrRegistry_set "$(azrSchema_get "registryKeys.cosmosdbEndpoint")" "${COSMOSDB_ENDPOINT}"

    log "Reading the Cosmos DB KEY of '${COSMOSDB_NAME}' ..."
    COSMOSDB_KEY="$(az cosmosdb keys list \
        --name "${COSMOSDB_NAME}" \
        --resource-group "${gAZ_RG}" \
        --query primaryMasterKey \
        --output tsv)"
    if [[ -z "${COSMOSDB_KEY}" ]]; then
        error "Could not read the Cosmos DB KEY of '${COSMOSDB_NAME}'."
    fi
    printf ' OK.'
    azrRegistry_set "$(azrSchema_get "registryKeys.cosmosdbKey")" "${COSMOSDB_KEY}"
}

azrCosmosdb_accountCreate() {
    local COSMOSDB_NAME="${1}"

    local CAPACITY_MODE CONSISTENCY_LEVEL
    CAPACITY_MODE="$(blueprint_resolve "cosmosdb.capacityMode" "Provisioned")"
    CONSISTENCY_LEVEL="$(blueprint_resolve "cosmosdb.consistencyLevel" "Session")"

    local ACCOUNT_PATH ACCOUNT_JSON
    ACCOUNT_PATH="$(azrBlueprint_path "cosmosdb.account")"
    ACCOUNT_JSON="$(yq -o=json -I=0 "${ACCOUNT_PATH} // {}" "${gBLUEPRINT_FILE}")"

    local args=()
    local arg
    while IFS= read -r arg; do
        args+=("${arg}")
    done < <(azrJson_toArgs "${ACCOUNT_JSON}")

    if ! jq -e 'has("defaultConsistencyLevel")' <<< "${ACCOUNT_JSON}" >/dev/null; then
        args+=(--default-consistency-level "${CONSISTENCY_LEVEL}")
    fi
    if ! jq -e 'has("capabilities")' <<< "${ACCOUNT_JSON}" >/dev/null; then
        if [[ "${CAPACITY_MODE,,}" == "serverless" ]]; then
            args+=(--capabilities EnableServerless)
        fi
    fi
    if ! jq -e 'has("locations")' <<< "${ACCOUNT_JSON}" >/dev/null; then
        args+=(--locations "regionName=${gAZ_LOCATION}" failoverPriority=0 isZoneRedundant=False)
    fi

    log "Creating the Cosmos DB '${COSMOSDB_NAME}' ..."
    printf '\n'
    az cosmosdb create \
        --name "${COSMOSDB_NAME}" \
        --resource-group "${gAZ_RG}" \
        "${args[@]}" \
        --output none
    printf ' CREATED.'
    azrCosmosdb_setEndpoint "${COSMOSDB_NAME}"
}

azrCosmosdb_databaseEnsure() {
    local COSMOSDB_NAME="${1}"

    local CAPACITY_MODE COSMOSDB_DATABASE
    CAPACITY_MODE="$(blueprint_resolve "cosmosdb.capacityMode" "Provisioned")"
    COSMOSDB_DATABASE="$(blueprint_resolve "cosmosdb.database.name")"

    log "Checking the Cosmos DB Database '${COSMOSDB_DATABASE}' ..."
    if azrResource_exists az cosmosdb sql database show \
        --account-name "${COSMOSDB_NAME}" \
        --name "${COSMOSDB_DATABASE}" \
        --resource-group "${gAZ_RG}"; then
        return 0
    fi

    local DB_PATH DB_JSON
    DB_PATH="$(azrBlueprint_path "cosmosdb.database")"
    DB_JSON="$(yq -o=json -I=0 "${DB_PATH} // {}" "${gBLUEPRINT_FILE}")"

    local SKIP_KEYS="name,containers"
    if [[ "${CAPACITY_MODE,,}" == "serverless" ]]; then
        SKIP_KEYS="${SKIP_KEYS},throughput,maxThroughput"
    fi

    local args=()
    local arg
    while IFS= read -r arg; do
        args+=("${arg}")
    done < <(azrJson_toArgs "${DB_JSON}" "${SKIP_KEYS}")

    log "Creating the Cosmos DB Database '${COSMOSDB_DATABASE}' ..."
    printf '\n'
    az cosmosdb sql database create \
        --account-name "${COSMOSDB_NAME}" \
        --name "${COSMOSDB_DATABASE}" \
        --resource-group "${gAZ_RG}" \
        "${args[@]}" \
        --output none
    printf ' CREATED.'
    azrRegistry_set "$(azrSchema_get "registryKeys.cosmosdbDatabaseName")" "${COSMOSDB_DATABASE}"
}

# Creates one container when it does not exist.
# > azrCosmosdb_containerEnsure STATE_PATH JSON CONTAINER_NAME ACCOUNT DATABASE RG
azrCosmosdb_containerEnsure() {
    local STATE_PATH="${1}"
    local CONTAINER_JSON="${2}"
    local COSMOSDB_CONTAINER="${3}"
    local COSMOSDB_NAME="${4}"
    local COSMOSDB_DATABASE="${5}"
    local COSMOSDB_RG="${6}"

    log "Checking the Cosmos DB Container '${COSMOSDB_CONTAINER}' ..."
    if azrResource_exists az cosmosdb sql container show \
        --name "${COSMOSDB_CONTAINER}" \
        --database-name "${COSMOSDB_DATABASE}" \
        --account-name "${COSMOSDB_NAME}" \
        --resource-group "${COSMOSDB_RG}"; then
        return 0
    fi

    local CAPACITY_MODE
    CAPACITY_MODE="$(blueprint_resolve "cosmosdb.capacityMode" "Provisioned")"

    local SKIP_KEYS="name,lease,indexingMode,indexingPolicy"
    if [[ "${CAPACITY_MODE,,}" == "serverless" ]]; then
        SKIP_KEYS="${SKIP_KEYS},throughput,maxThroughput"
    fi

    local args=()
    local arg
    while IFS= read -r arg; do
        args+=("${arg}")
    done < <(azrJson_toArgs "${CONTAINER_JSON}" "${SKIP_KEYS}")

    # Use indexingPolicy when present. Else build the policy from indexingMode.
    local INDEXING_TYPE INDEXING_POLICY INDEXING_MODE
    INDEXING_TYPE="$(jq -j -r '.indexingPolicy | type' <<< "${CONTAINER_JSON}")"
    INDEXING_POLICY=""
    if [[ "${INDEXING_TYPE}" == "object" ]]; then
        INDEXING_POLICY="$(jq -j -c '.indexingPolicy' <<< "${CONTAINER_JSON}")"
    elif [[ "${INDEXING_TYPE}" == "string" ]]; then
        INDEXING_POLICY="$(jq -j -r '.indexingPolicy' <<< "${CONTAINER_JSON}")"
    fi
    if [[ -n "${INDEXING_POLICY}" ]]; then
        args+=(--idx "${INDEXING_POLICY}")
    else
        INDEXING_MODE="$(jq -j -r '.indexingMode // empty' <<< "${CONTAINER_JSON}")"
        if [[ -n "${INDEXING_MODE}" ]]; then
            args+=(--idx "$(jq -j -cn --arg mode "${INDEXING_MODE}" \
                '{indexingMode: $mode, automatic: ($mode == "consistent")}')")
        fi
    fi

    log "Creating the Cosmos DB Container '${COSMOSDB_CONTAINER}' ..."
    printf '\n'
    az cosmosdb sql container create \
        --name "${COSMOSDB_CONTAINER}" \
        --database-name "${COSMOSDB_DATABASE}" \
        --account-name "${COSMOSDB_NAME}" \
        --resource-group "${COSMOSDB_RG}" \
        "${args[@]}" \
        --output none
    printf ' CREATED.'
    azrRegistry_set "${STATE_PATH}" "${COSMOSDB_CONTAINER}"
}

azrCosmosdb_containerCreate() {
    local key="${1}"
    local json="${2}"
    local COSMOSDB_NAME="${3}"
    local COSMOSDB_DATABASE="${4}"
    local COSMOSDB_RG="${5}"

    local COSMOSDB_CONTAINER
    COSMOSDB_CONTAINER="$(jq -j -r '.name // empty' <<< "${json}")"
    if [[ -z "${COSMOSDB_CONTAINER}" ]]; then
        COSMOSDB_CONTAINER="${key}"
    fi

    local CONTAINERS_KEY LEASES_KEY
    CONTAINERS_KEY="$(azrSchema_get "registryKeys.cosmosdbContainers")"
    LEASES_KEY="$(azrSchema_get "registryKeys.cosmosdbLeases")"

    azrCosmosdb_containerEnsure \
        "${CONTAINERS_KEY}.${key}" \
        "${json}" \
        "${COSMOSDB_CONTAINER}" \
        "${COSMOSDB_NAME}" \
        "${COSMOSDB_DATABASE}" \
        "${COSMOSDB_RG}"

    # Create a lease container for change feed when "lease" is set.
    local LEASE_TYPE LEASE_NAME LEASE_JSON
    LEASE_TYPE="$(jq -j -r '.lease | type' <<< "${json}")"
    if [[ "${LEASE_TYPE}" == "string" ]]; then
        LEASE_NAME="$(jq -j -r '.lease' <<< "${json}")"
        LEASE_JSON="$(jq -j -cn --arg name "${LEASE_NAME}" \
            '{name: $name, partitionKeyPath: "/id"}')"
    elif [[ "${LEASE_TYPE}" == "object" ]]; then
        LEASE_NAME="$(jq -j -r --arg default "${key}-LEASE" '.lease.name // $default' <<< "${json}")"
        LEASE_JSON="$(jq -j -c --arg name "${LEASE_NAME}" \
            '.lease + {name: $name, partitionKeyPath: (.lease.partitionKeyPath // "/id")}' \
            <<< "${json}")"
    else
        return 0
    fi

    azrCosmosdb_containerEnsure \
        "${LEASES_KEY}.${key}" \
        "${LEASE_JSON}" \
        "${LEASE_NAME}" \
        "${COSMOSDB_NAME}" \
        "${COSMOSDB_DATABASE}" \
        "${COSMOSDB_RG}"
}

azrCosmosdb_containersEnsure() {
    local COSMOSDB_NAME="${1}"

    local COSMOSDB_DATABASE CONTAINERS_PATH
    COSMOSDB_DATABASE="$(blueprint_resolve "cosmosdb.database.name")"
    CONTAINERS_PATH="$(azrBlueprint_path "cosmosdb.database.containers")"

    blueprint_forEach \
        "${CONTAINERS_PATH}" \
        azrCosmosdb_containerCreate \
        "${COSMOSDB_NAME}" \
        "${COSMOSDB_DATABASE}" \
        "${gAZ_RG}"
}

azrCosmosdb_create() {
    local -n resObj="${1:?resObj is required}"
    local resource="${resObj[0]}"
    local display="${resObj[1]}"
    local resourceName="${resObj[3]}"

    log "Checking the ${display} '${resourceName}' ..."
    if ! azrResource_exists az cosmosdb show \
    --name "${resourceName}" \
    --resource-group "${gAZ_RG}"; then
        azrResourceProvider_register "Microsoft.DocumentDB"
        azrCosmosdb_accountCreate "${resourceName}"
    fi
    azrRegistry_once "${resource}.name" "${resourceName}"

    # Record the ENDPOINT and the KEY when they are missing, for example when the
    # account was created outside these scripts.
    if [[ -z "$(azrRegistry_get "$(azrSchema_get "registryKeys.cosmosdbEndpoint")")" ]] ||
        [[ -z "$(azrRegistry_get "$(azrSchema_get "registryKeys.cosmosdbKey")")" ]]; then
        azrCosmosdb_setEndpoint "${resourceName}"
    fi

    azrCosmosdb_databaseEnsure "${resourceName}"
    azrCosmosdb_containersEnsure "${resourceName}"
}

azrCosmosdb_delete() {
    local -n resObj="${1:?resObj is required}"
    local resource="${resObj[0]}"
    local display="${resObj[1]}"
    local COSMOSDB_NAME="${resObj[3]}"

    log "Checking ${display}: '${COSMOSDB_NAME}' ..."
    if azrResource_exists az cosmosdb show \
        --name "${COSMOSDB_NAME}" \
        --resource-group "${gAZ_RG}"; then
        log "Deleting ${display}: '${COSMOSDB_NAME}' ..."
        printf "\n"
        az cosmosdb delete \
            --name "${COSMOSDB_NAME}" \
            --resource-group "${gAZ_RG}" \
            --output none
        printf " DELETED."
    fi
    azrRegistry_del "${resource}"
}

# EOF
