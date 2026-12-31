# Creates keyVault. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create keyVault
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-keyVault.sh"

azrCheck
azrRegistry_rgLoad

#case "${gAZ_STAGE}" in
#    dev|hml)
#        error "key vault not used in environment '${gAZ_STAGE}'."
#        ;;
#esac

azrRegistry_not_created "keyvault.name" "Key Vault"

# resource name = gAZ_APP_NAME + resource-type + gAZ_STAGE
AZURE_KV="${gAZ_APP_NAME}-keyvault-${gAZ_STAGE}"
log "Key Vault: ${AZURE_KV}"
azrKeyVault_create "${AZURE_KV}"
azrRegistry_once "keyvault.name" "${AZURE_KV}"

log "DONE."
