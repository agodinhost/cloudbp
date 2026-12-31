# Azure Resource Group functions.
# shellcheck source=src/vendors/azure/commons/azr-commons.sh
source "$(dirname "${BASH_SOURCE[0]}")/azr-commons.sh"
# ---------------------------------------------------------------------------

azrResourceGroup_create() {
    local -n resObj="${1:?resObj is required}"
    local resource="${resObj[0]}"
    local display="${resObj[1]}"
    local resourceName="${resObj[3]}"

    log "Checking ${display}: '${resourceName}' ..."
    if ! azrResource_exists az group show --name "${resourceName}"; then
        azrResourceProvider_register "Microsoft.Resources"
        log "Creating ${display} '${resourceName}' in '${gAZ_LOCATION}' ..."
        if ! az group create \
            --name "${resourceName}" \
            --location "${gAZ_LOCATION}" \
            --output none; then
            error "Failed to create ${display} '${resourceName}' in '${gAZ_LOCATION}'"
        fi
        printf ' CREATED.'
    fi
    azrRegistry_once "${resource}.name" "${resourceName}"
}

azrResourceGroup_delete() {
    local -n resObj="${1:?resObj is required}"
    local resource="${resObj[0]}"
    local display="${resObj[1]}"
    local resourceName="${resObj[3]}"

    log "Checking ${display}: '${resourceName}' ..."
    if azrResource_exists az group show \
        --name "${resourceName}"; then
        log "Deleting ${display}: '${resourceName}' ..."
        printf "\n"
        az group delete \
            --name "${resourceName}" \
            --output none \
            --yes
            #--no-wait
        printf " DELETED."
    fi
    azrRegistry_del "${resource}"
}

# EOF
