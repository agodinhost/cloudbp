# Azure Key Vault functions.
# shellcheck source=src/vendors/azure/commons/azr-commons.sh
source "$(dirname "${BASH_SOURCE[0]}")/azr-commons.sh"
# ---------------------------------------------------------------------------

# sku = standard OR premium. There is no free tier.
# Billed as you use it.
azrKeyVault_create() {
    local -n resObj="${1:?resObj is required}"
    local resource="${resObj[0]}"
    local display="${resObj[1]}"
    local KV_NAME="${resObj[3]}"

    log "Checking ${display}: '${KV_NAME}' ..."
    if ! azrResource_exists az keyvault show --name "${KV_NAME}"; then
        azrResourceProvider_register "Microsoft.KeyVault"
        log "Creating ${display} '${KV_NAME}' in '${gAZ_LOCATION}' ..."
        if ! az keyvault create \
        --name "${KV_NAME}" \
        --resource-group "${gAZ_RG}" \
        --location "${gAZ_LOCATION}" \
        --sku standard \
        --enable-rbac-authorization true \
        --output none; then
            error "Failed to create ${display} '${KV_NAME}' in '${gAZ_LOCATION}'"
        fi
        printf ' CREATED.'
    fi
    azrRegistry_once "${resource}.name" "${KV_NAME}"
}

# Sets one secret in Key Vault. Creates it or updates its value.
azrKeyVault_secretSet() {
    local KV_NAME="${1:?Key Vault name is required}"
    local SECRET_NAME="${2:?Secret name is required}"
    local SECRET_VALUE="${3?Secret value is required}"

    if ! az keyvault secret set \
        --vault-name "${KV_NAME}" \
        --name "${SECRET_NAME}" \
        --value "${SECRET_VALUE}" \
        --output none; then
        error "Failed to set Key Vault secret '${SECRET_NAME}' in '${KV_NAME}'"
    fi
    printf ' SET.'
}

azrKeyVault_delete() {
    local -n resObj="${1:?resObj is required}"
    local resource="${resObj[0]}"
    local display="${resObj[1]}"
    local KV_NAME="${resObj[3]}"

    log "Checking ${display}: '${KV_NAME}' ..."
    if azrResource_exists az keyvault show \
        --name "${KV_NAME}" \
        --resource-group "${gAZ_RG}"; then
        log "Deleting ${display}: '${KV_NAME}' ..."
        printf "\n"
        az keyvault delete \
            --name "${KV_NAME}" \
            --resource-group "${gAZ_RG}" \
            --output none \
            --yes
        printf " DELETED."

        log "Purging ${display}: '${KV_NAME}' ..."
        printf "\n"
        az keyvault purge \
            --name "${KV_NAME}" \
            --location "${gAZ_LOCATION}" \
            --output none
        printf " PURGED."
    fi
    azrRegistry_del "${resource}"
}

# EOF
