# Azure Service Bus functions.
# shellcheck source=src/vendors/azure/commons/azr-commons.sh
source "$(dirname "${BASH_SOURCE[0]}")/azr-commons.sh"
# ---------------------------------------------------------------------------

azrServiceBus_setConnection() {
    local SBUS_NAME="${1}"

    log "Reading the Service Bus CONNECTION string of '${SBUS_NAME}' ..."
    local SBUS_CONNECTION
    SBUS_CONNECTION="$(az servicebus namespace authorization-rule keys list \
        --namespace-name "${SBUS_NAME}" \
        --resource-group "${gAZ_RG}" \
        --name RootManageSharedAccessKey \
        --query primaryConnectionString \
        --output tsv)"
    if [[ -z "${SBUS_CONNECTION}" ]]; then
        error "Could not read the Service Bus CONNECTION string of '${SBUS_NAME}'."
    fi
    printf ' OK.'
    azrRegistry_set "$(azrSchema_get "registryKeys.serviceBusConnection")" "${SBUS_CONNECTION}"
}

azrServiceBus_create() {
    local -n resObj="${1:?resObj is required}"
    local resource="${resObj[0]}"
    local display="${resObj[1]}"
    local SBUS_NAME="${resObj[3]}"

    log "Checking the ${display} '${SBUS_NAME}' ..."
    if ! azrResource_exists az servicebus namespace show \
        --resource-group "${gAZ_RG}" \
        --name "${SBUS_NAME}"; then
        azrResourceProvider_register "Microsoft.ServiceBus"
        log "Creating the ${display} '${SBUS_NAME}' ..."
        az servicebus namespace create \
          --resource-group "${gAZ_RG}" \
          --name "${SBUS_NAME}" \
          --location "${gAZ_LOCATION}" \
          --sku Standard \
          --output none
        printf ' CREATED.'
    fi
    azrRegistry_set "${resource}.name" "${SBUS_NAME}"
    azrServiceBus_setConnection "${SBUS_NAME}"

    local SBUS_TOPIC_DEF SBUS_TOPIC
    SBUS_TOPIC_DEF="${SBUS_NAME}-topic"
    SBUS_TOPIC="$(blueprint_resolve "servicebus.topic" "${SBUS_TOPIC_DEF}")"

    log "Checking the Azure Service Bus TOPIC '${SBUS_TOPIC}' ..."
    if ! azrResource_exists az servicebus topic show \
        --resource-group "${gAZ_RG}" \
        --namespace-name "${SBUS_NAME}" \
        --name "${SBUS_TOPIC}"; then
        log "Creating the Service Bus TOPIC '${SBUS_TOPIC}' ..."
        az servicebus topic create \
          --resource-group "${gAZ_RG}" \
          --namespace-name "${SBUS_NAME}" \
          --name "${SBUS_TOPIC}" \
          --output none
        printf ' CREATED.'
    fi
    azrRegistry_set "${resource}.topic" "${SBUS_TOPIC}"

    local SBUS_SUBSCRIPTION_DEF SBUS_SUBSCRIPTION
    SBUS_SUBSCRIPTION_DEF="${SBUS_NAME}-subscription"
    SBUS_SUBSCRIPTION="$(blueprint_resolve "servicebus.subscription" "${SBUS_SUBSCRIPTION_DEF}")"

    log "Checking the Azure Service Bus SUBSCRIPTION '${SBUS_SUBSCRIPTION}' ..."
    if ! azrResource_exists az servicebus topic subscription show \
        --resource-group "${gAZ_RG}" \
        --namespace-name "${SBUS_NAME}" \
        --topic-name "${SBUS_TOPIC}" \
        --name "${SBUS_SUBSCRIPTION}"; then
        log "Creating the Service Bus SUBSCRIPTION '${SBUS_SUBSCRIPTION}' ..."
        az servicebus topic subscription create \
          --resource-group "${gAZ_RG}" \
          --namespace-name "${SBUS_NAME}" \
          --topic-name "${SBUS_TOPIC}" \
          --name "${SBUS_SUBSCRIPTION}" \
          --max-delivery-count 5 \
          --output none
        printf ' CREATED.'
    fi
    azrRegistry_set "${resource}.subscription" "${SBUS_SUBSCRIPTION}"
}

azrServiceBus_delete() {
    local -n resObj="${1:?resObj is required}"
    local resource="${resObj[0]}"
    local display="${resObj[1]}"
    local SBUS_NAME="${resObj[3]}"

    log "Checking ${display}: '${SBUS_NAME}' ..."
    if azrResource_exists az servicebus namespace show \
        --name "${SBUS_NAME}" \
        --resource-group "${gAZ_RG}"; then
        log "Deleting ${display}: '${SBUS_NAME}' ..."
        printf "\n"
        az servicebus namespace delete \
            --name "${SBUS_NAME}" \
            --resource-group "${gAZ_RG}" \
            --output none
        printf " DELETED."
    fi
    azrRegistry_del "${resource}"
}

# EOF
