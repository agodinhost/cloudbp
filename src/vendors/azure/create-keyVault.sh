# Creates keyVault. Called by ../cloudbp.sh.
# Usage: bash cloudbp.sh create keyVault
source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-keyVault.sh"

azrCheck
azrRegistry_rgLoad

#case "${gCUR_STAGE}" in
#    dev|hml)
#        error "key vault not used in environment '${gCUR_STAGE}'."
#        ;;
#esac

azrRegistry_not_created "keyvault.name" "Key Vault"

# resource name = g_APPNAME + resource-type + gCUR_STAGE
AZURE_KV="${g_APPNAME}-keyvault-${gCUR_STAGE}"
log "Key Vault: ${AZURE_KV}"
azrKeyVault_create "${AZURE_KV}"
azrRegistry_once "keyvault.name" "${AZURE_KV}"

log "DONE."
