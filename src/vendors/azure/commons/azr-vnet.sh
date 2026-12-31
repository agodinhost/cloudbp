# Azure Virtual Network functions.
# shellcheck source=src/vendors/azure/commons/azr-commons.sh
source "$(dirname "${BASH_SOURCE[0]}")/azr-commons.sh"
# ---------------------------------------------------------------------------

azrVnet_create() {
    local -n resObj="${1:?resObj is required}"
    local resource="${resObj[0]}"
    local display="${resObj[1]}"
    local VNET_NAME="${resObj[3]}"

    log "Checking the ${display} '${VNET_NAME}' ..."
    if ! azrResource_exists az network vnet show \
    --resource-group "${gAZ_RG}" \
    --name "${VNET_NAME}"; then
        azrResourceProvider_register "Microsoft.Network"

        local VNET_PREFIX SNET_APP_NAME SNET_APP_PREFIX
        VNET_PREFIX="$(blueprint_resolve "vnet.prefix")"
        SNET_APP_NAME="$(blueprint_resolve "vnet.snetAppName")"
        SNET_APP_PREFIX="$(blueprint_resolve "vnet.snetAppPrefix")"

        log "Creating the Virtual Network (VNet) ..."
        printf "\n"
        az network vnet create \
            --resource-group "${gAZ_RG}" \
            --name "${VNET_NAME}" \
            --address-prefixes "${VNET_PREFIX}" \
            --subnet-name "${SNET_APP_NAME}" \
            --subnet-prefixes "${SNET_APP_PREFIX}" \
            --output none
        printf ' CREATED.'

        local SNET_PE_NAME SNET_PE_PREFIX
        SNET_PE_NAME="$(blueprint_resolve "vnet.snetPeName")"
        SNET_PE_PREFIX="$(blueprint_resolve "vnet.snetPePrefix")"

        log "Creating the Private Endpoint Subnet ..."
        printf "\n"
        az network vnet subnet create \
            --resource-group "${gAZ_RG}" \
            --vnet-name "${VNET_NAME}" \
            --name "${SNET_PE_NAME}" \
            --address-prefixes "${SNET_PE_PREFIX}" \
            --output none
        printf ' CREATED.'

        azrRegistry_set "${resource}.name" "${VNET_NAME}"
    fi
}

azrVnet_delete() {
    local -n resObj="${1:?resObj is required}"
    local resource="${resObj[0]}"
    local display="${resObj[1]}"
    local VNET_NAME="${resObj[3]}"

    log "Checking ${display}: '${VNET_NAME}' ..."
    if azrResource_exists az network vnet show \
        --name "${VNET_NAME}" \
        --resource-group "${gAZ_RG}"; then
        log "Deleting ${display}: '${VNET_NAME}' ..."
        printf "\n"
        az network vnet delete \
            --resource-group "${gAZ_RG}" \
            --name "${VNET_NAME}" \
            --output none
        printf " DELETED."
    fi
    azrRegistry_del "${resource}"
}

# EOF
