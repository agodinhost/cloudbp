# Azure Resource Group functions.
# shellcheck source=src/vendors/azure/commons/azr-commons.sh
source "$(dirname "${BASH_SOURCE[0]}")/azr-commons.sh"
# ---------------------------------------------------------------------------

azrResourceGroup_create() {
    local RG_NAME="${1}"
    log "Checking Resource Group: '${RG_NAME}' ..."
    if ! azrResource_exists az group show --name "${RG_NAME}"; then
        azrResourceProvider_register "Microsoft.Resources"
        log "Creating Resource Group '${RG_NAME}' in '${gAZ_LOCATION}' ..."
        if ! az group create \
            --name "${RG_NAME}" \
            --location "${gAZ_LOCATION}" \
            --output none; then
            error "Failed to create Resource Group '${RG_NAME}' in '${gAZ_LOCATION}'"
        fi
        printf ' CREATED.'
    fi
}

azrResourceGroup_delete() {
    local RG_NAME="${1}"
    log "Checking Resource Group: '${RG_NAME}' ..."
    if azrResource_exists az group show \
        --name "${RG_NAME}"; then
        log "Deleting Resource Group: '${RG_NAME}' ..."
        printf "\n"
        az group delete \
            --name "${RG_NAME}" \
            --output none \
            --yes
            #--no-wait
        printf " DELETED."
    fi
    azrRegistry_del "resourceGroup"
}

# EOF
