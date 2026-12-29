
# TODO

| Arquivo | Estratégia |
| --------- | ---- |
| blueprint.yaml   | Provisionamento dos recursos |
| templates\*                | Templates preenchidos após 1 |
| .env                | estático, preenchido com templates |
| application.yaml | estático, preenchido com templates |
| host.json          | estático, preenchido com templates |
| local.settings.json | estático, preenchido com templates |
| &nbsp;| |
| .env | Bash |
| .yaml / .yml | yq |
| .json | jq |

- [ ] incluir os arquivos gerados com credenciais no .gitignore, mantendo no Git apenas templates sem segredos.

- [ ] o arquvo blueprint.yaml DEVE definir apenas o que foi provisionado, e a ordem desse provisionamento DEVE ser respeitada.
  - [ ] todos resources devem ter defaults (cheapest as possible).
  - [ ] ver alguma forma de minimamente identificar quem foi provisionado.

- [ ] apresentar recursos provisionados com alguma indicação visual.

- [ ] incluir o cloud provider na estrutura do blueprint.yaml, use no lugar de app.

- [ ] seleção via prompt, ver interface do stew.
  - ver selector options abaixo

- [ ] opção para seleção de templates, incluir no blueprint atual.

- [ ] instalador, deve baixar a última versão do artifactory.
  - [ ] vejo isso como um projeto a parte, ver 1 abaixo.

- [ ] Não usar os arquivos locais como fonte definitiva do estado dos recursos Azure. Os scripts devem consultar os recursos existentes pelo Azure CLI e atualizar os arquivos com os valores reais.

- [ ] Assim, se você executar novamente o provisionamento, os arquivos locais serão sincronizados com a infraestrutura existente.

- [ ] renomear hml para qa.

- [ ] incluir uma opção para exibir TODOS comandos executados.

- [ ] esses scripts são prova de conceito. A versão final DEVE ser em golang, em um único executável - para não depender do bash e facilitar a distribuição.

# para ler/gravar arquivos json
> winget install --id jqlang.jq --exact

# para ler/gravar arquivos yaml
> winget install --id MikeFarah.yq --exact

## 1. Instalação

1. pesquisei com stew e eget, ambos foram escritos para instalar 1 executável em uma pasta já disponibilida no PATH (eles não alteram o PATH). o stew busca um executável REAL no zip e sou forçado a escolher UM dos meus scripts (o stew copia apenas ESSE script selecionado, ignorando TODOS os outros arquivos no zip).
2. outras opções:
   1. mise
   2. stew, eget, inst.
   3. homebrew (mac), SDKMAN (linux), jEnv, jabba.
   4. verdaccio para testes local. (ele suporta apenas pacotes npm)

- [ ] minha melhor opção, até esse momento, seria fazer um fork da stew e incluir o que preciso.
- [ ] [Stew, Eget and Install](obsidian://open?vault=OBSIDIAN&file=1-PERSONAL%2FNotes%2Fscaffold%2FStew%2C%20Eget%20and%20Install.md)

- posso, ainda, criar um shell dispatcher padrão na pasta do stew - esse dispatcher apontaria para a pasta home com todos os arquivos do pacote. poderia, inclusive, fazer uma opção "use" para selecionr uma entre várias versões instaladas.

## 2. Selector Options

- gum
> winget install charmbracelet.gum

```bash
#!/usr/bin/env bash

RESOURCE="$(gum choose \
    "CosmosDB" \
    "Storage" \
    "ServiceBus" \
    "ContainerApps")"

echo "Selected resource: ${RESOURCE}"

# confirm
if gum confirm "Create Azure CosmosDB?"; then
    echo "Creating..."
fi

# text input
APP_NAME="$(gum input --placeholder "Application name")"

# interactive filter
RESOURCE="$(printf '%s\n' \
    CosmosDB Storage ServiceBus ContainerApps |
    gum filter)"
    
    
```


## VER

- [benjuh/stew](https://github.com/benjuh/stew)  
  A CLI for creating, storing, and using templates to reduce boilerplate.

- [stew](https://stew.sh/)  
  An independent package manager for compiled binaries.  
  não atende, é limitado ao github é espera executáveis simples.

- stewBinPath = C:\Users\agodi\AppData\Local\stew\bin
- stewPath = C:\Users\agodi\AppData\Local\stew
