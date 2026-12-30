# Creates keyvault. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create keyvault
source "$(dirname "${BASH_SOURCE[0]}")/commons/commons-az-keyvault.sh"

az_preconditions
az_registry_load_rg

#case "${gAZ_STAGE}" in
#    dev|hml)
#        error "key vault not used in environment '${gAZ_STAGE}'."
#        ;;
#esac

az_registry_not_created "keyvault.name" "Key Vault"

# resource name = gAZ_APP_NAME + resource-type + gAZ_STAGE
AZURE_KV="${gAZ_APP_NAME}-keyvault-${gAZ_STAGE}"
log "Key Vault: ${AZURE_KV}"
az_keyvault_create "${AZURE_KV}"
az_set_registry_once "keyvault.name" "${AZURE_KV}"

log "DONE."
