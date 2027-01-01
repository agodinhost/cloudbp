# Azure Storage Account functions.
# shellcheck source=src/vendors/azure/commons/azr-commons.sh
source "$(dirname "${BASH_SOURCE[0]}")/azr-commons.sh"
# ---------------------------------------------------------------------------

azrStorageAccount_setRegistry() {
    local -n resObj2="${1:?resObj2 is required}"
    local resource="${resObj2[0]}"
    local display="${resObj2[1]}"
    local SA_NAME="${resObj2[3]}"

    azrRegistry_set "${resource}.name" "${SA_NAME}"

    log "Reading the ${display} CONNECTION string of '${SA_NAME}' ..."
    local SA_CONNECTION
    SA_CONNECTION="$(az storage account show-connection-string \
            --resource-group "${gAZ_RG}" \
            --name "${SA_NAME}" \
            --query connectionString \
            --output tsv)"
    if [[ -z "${SA_CONNECTION}" ]]; then
        error "Could not read the ${display} CONNECTION string of '${SA_NAME}'."
    fi
    printf ' OK.'

    azrRegistry_set "${resource}.connection" "${SA_CONNECTION}"
}

azrStorageAccount_create() {
    local -n resObj="${1:?resObj is required}"
    local resource="${resObj[0]}"
    local display="${resObj[1]}"
    local SA_NAME="${resObj[3]}"

    log "${display}: ${SA_NAME}"
    log "Checking the ${display} '${SA_NAME}' ..."
    if ! azrResource_exists az storage account show \
    --resource-group "${gAZ_RG}" \
    --name "${SA_NAME}"; then
        azrResourceProvider_register "Microsoft.Storage"

        log "Creating the ${display} '${SA_NAME}' in location '${gAZ_LOCATION}' ..."
        printf "\n"
        az storage account create \
            --resource-group "${gAZ_RG}" \
            --name "${SA_NAME}" \
            --location "${gAZ_LOCATION}" \
            --sku "Standard_LRS" \
            --kind "StorageV2" \
            --access-tier "Hot" \
            -o none
        printf ' CREATED.'

        azrStorageAccount_setRegistry resObj
    fi
}

azrStorageAccount_delete() {
    local -n resObj="${1:?resObj is required}"
    local resource="${resObj[0]}"
    local display="${resObj[1]}"
    local SA_NAME="${resObj[3]}"

    log "Checking ${display}: '${SA_NAME}' ..."
    if azrResource_exists az storage account show \
        --name "${SA_NAME}" \
        --resource-group "${gAZ_RG}"; then
        log "Deleting ${display}: '${SA_NAME}' ..."
        printf "\n"
        az storage account delete \
            --name "${SA_NAME}" \
            --resource-group "${gAZ_RG}" \
            --output none \
            --yes
        printf " DELETED."

        azrRegistry_del "${resource}"
    fi
}

# EOF
