# CloudBP

CloudBP is a lightweight Bash CLI tool for step-by-step cloud resource provisioning.
It runs one action at a time: create, inspect, or delete one resource.
Each application project keeps its own YAML files with parameters and resource names.

The scripts use Bash and the provider CLI. For Azure, that CLI is `az`.
The tool is CloudBP. It can get more providers later, for example AWS and GCP.

**Core principle:** standardize the provisioning workflow, not the cloud providers' resources.

## Goals

- Reuse scripts and shared functions across projects.
- Execute one step at a time: provision, inspect, or delete a resource.
- Separate desired parameters from the values actually used.
- Pass resource names, endpoints, and identifiers between steps.
- Support safe reruns by checking the resource in the real cloud environment.
- Keep provider code separate without making services behave the same.
- Stay lightweight, portable, and easy to debug.

## Non-goals

CloudBP is **not** a replacement for Terraform, OpenTofu, or Pulumi.
It does not guarantee the same behavior across clouds.
It does not keep a full state file or do automatic rollback.

The resource registry does **not** replace a query to the cloud provider.
A recorded entry does not prove that a resource still exists.

## Structure

This folder is the CloudBP tool. It is independent of the application projects.

```text
cloudbp/                     the tool folder (can be on the OS PATH)
├── cloudbp.sh               dispatcher: runs one action
├── cloudbp.cmd              Windows wrapper for cloudbp.sh
├── src/
│   ├── commons.sh           shared functions, no provider CLI calls
│   └── vendors/             one folder per provider
│       ├── azure/           provider folder for Azure
│       │   ├── create-<resource>.sh one action file per resource
│       │   ├── delete-<resource>.sh one action file per resource
│       │   ├── update-<resource>.sh sets properties, features or secrets values
│       │   ├── select-<target>.sh   selects the stage or the vendor
│       │   ├── list-<target>.sh     lists one YAML file
│       │   ├── commons/             Azure shared functions
│       │   └── xx/                  preparation helpers
│       ├── aws/             provider folder for AWS (to add)
│       └── gcp/             provider folder for GCP (to add)
├── CloudBP-PREFIXES.yaml    resource type prefixes
├── tests/                   checks that do not need a cloud account
└── scraps/                  old files that no script uses
```

Every provider has the same shape: `src/vendors/<vendor>/<action>-<resource>.sh` and `src/vendors/<vendor>/commons/`.
Only `cloudbp.sh` is in the root.

Each application project has its own YAML files, in the folder where you run the command:

```text
<project>/cloudbp/
├── blueprint.yaml           manual parameters (read only)
├── registry.yaml            resource registry (read and written)
├── secrets.yaml             secret values, by stage (read only)
├── properties.yaml          property values, by stage (read only)
└── features.yaml            feature flags, by stage (read only)
```

| File | Purpose |
|---|---|
| `blueprint.yaml` | Manual parameters and stage values. The scripts only read it. |
| `registry.yaml` | Resource names, identifiers, and the values used during provisioning. The scripts read and write it. |
| `secrets.yaml` | Secret values, by stage. The scripts only read it. |
| `properties.yaml` | Property values, by stage. The scripts only read it. |
| `features.yaml` | Feature flags, by stage. The scripts only read it. |

Below `app` only `app.name` and the stage list stay. All provider values live below the
provider key, for example `azure`. The current provider is stored in `app.vendor` in `registry.yaml`.

The tool reads these files from the current folder, not from the tool folder.
Always run the command from the project folder that has the YAML files.

## Install the tool on the OS PATH

Add the tool folder to `PATH`. On Windows, add the folder that has `cloudbp.cmd`.
After that you can run `cloudbp` from any project folder.

```cmd
cloudbp create openTelemetry
```

On Linux or macOS, add the folder to `PATH` and call `cloudbp.sh`.

```bash
cloudbp.sh create openTelemetry
```

## How to run an action

`cloudbp.sh` takes the action and the resource. The action is `create`,
`delete`, `list` or `update`. For `list`, the resource is the target to list:
`registry`, `blueprint`, `properties` (property values), `features` (feature flags) or `secrets` (secret key names).
For `update`, the resource is `properties`, `features` or `secrets`.
The current vendor comes from `app.vendor` in `registry.yaml`.
Run it from the project folder that has the YAML files.

```bash
cd ../poc-carrefour/cloudbp
bash ../../cloudbp/cloudbp.sh create openTelemetry
bash ../../cloudbp/cloudbp.sh create containerApps
bash ../../cloudbp/cloudbp.sh delete openTelemetry
bash ../../cloudbp/cloudbp.sh list registry
bash ../../cloudbp/cloudbp.sh list blueprint
bash ../../cloudbp/cloudbp.sh list properties
bash ../../cloudbp/cloudbp.sh list features
bash ../../cloudbp/cloudbp.sh list secrets
bash ../../cloudbp/cloudbp.sh update properties
bash ../../cloudbp/cloudbp.sh update features
bash ../../cloudbp/cloudbp.sh update secrets
bash ../../cloudbp/cloudbp.sh select stage dev
bash ../../cloudbp/cloudbp.sh select vendor azure
```

Vendors: `azure`.

Azure resources: `appConfig containerApps cosmosdb functionApps keyVault openTelemetry
resourceGroup serviceBus storageAccount vnet`.

`cloudbp.sh` reads `src/vendors/<vendor>/<action>-<resource>.sh`.
Each action file is small. It sources its commons file and runs the action,
so no action lives in the dispatcher.

### Update values

`update` needs the App Configuration store or the Key Vault to exist. Run `create appConfig`
and `create keyVault` first. `update` uses the current stage as the App Configuration label.

- `update properties`: sets each item under `<vendor>.properties` in App Configuration.
  The key is the item path, for example `cosmosdb.connection`.
  A stage value overrides the `value` key. A value like `@resources:cosmosdb.endpoint`
  is read from `registry.yaml` for the current vendor and stage.
  The `description` key sets the key description. A nested item without a description
  uses the description of the nearest parent block.
- `update features`: sets each item under `<vendor>.features` as a feature flag.
  The value is `true` or `false`. The `description` key sets the feature description.
- `update secrets`: sets each item under `<vendor>.vault` as a Key Vault secret.
  A stage value overrides the `value` key. Underscores in key names become `-`,
  because Key Vault secret names allow only letters, digits and dashes.

An empty value for the stage is skipped with a warning. Rerun `update` after you fill it.
Values are not printed.

### Select the stage and the vendor

`select` changes the current value in `registry.yaml`. It uses no cloud account.

- `select stage <dev|hml|prd>`: sets `.<vendor>.stage` for the current vendor.
- `select vendor <vendor>`: sets `app.vendor`. The vendor must exist in `blueprint.yaml`.

### Step workflow

1. Resolve the project, provider, and stage (`dev`, `hml`, or `prd`).
2. Read global defaults and stage values from the YAML files.
3. Check the real resource in the cloud provider.
4. Create or reuse the resource.
5. Verify the result and write the values to `registry.yaml`.
6. Later steps and the application templates read those values.

## Add a new action

1. Create the file `src/vendors/azure/<action>-<resource>.sh` in the `azure` folder.
   The action is `create`, `delete`, `update` or `select`.
   Start the file with a short `#` comment and the line
   `# Usage: bash cloudbp.sh <action> <resource>`.
2. Source `commons/azr-<resource>.sh` when it exists. Else source `commons/azr-commons.sh`.
   Use `source "$(dirname "${BASH_SOURCE[0]}")/commons/azr-commons.sh"`.
   These files already source `../../../commons.sh`.
3. Call `azr_check` and then `azrRegistry_rgLoad` (or `registry_appLoad`).
4. Read and write the resource registry with the stage variants: `azrRegistry_get`,
   `azrRegistry_req`, `azrRegistry_set`, `azrRegistry_once` and `azrRegistry_del`.
   Write the short path only. Example: `azrRegistry_get "vnet.name"`.
   The function adds the `.azure.<stage>` part.
5. Quote every variable: write `"${VAR}"`, not `${VAR}`.
6. Check the file in the CI job (or at <https://www.shellcheck.net>) before you open a pull request.

## Add a new vendor

1. Create the folder for the vendor. Example: `src/vendors/aws/`.
2. Add `src/vendors/aws/commons/` for the shared functions of that vendor.
3. Create one action file per resource: `src/vendors/aws/create-<resource>.sh`, `src/vendors/aws/delete-<resource>.sh`.
4. Add the vendor name to `gCLOUDBP_VENDORS` in `cloudbp.sh`. The folder name is `<vendor name>`.
5. Keep the provider code inside its folder. Put provider-neutral code in `src/commons.sh`.

## Future ideas (not built yet)

- Blueprints: reusable, prefilled starting points for a provider and a workload.
  A project copies a blueprint, changes the settings, and runs the steps.
- A `cloudbp init` command to start a project from a blueprint.
- `status`, `validate`, and `dry-run` commands.
- A second provider, such as AWS or GCP.

## Online ways to check the scripts

### GitHub Actions (automatic)

The workflow `.github/workflows/ci.yml` has a job named `shell-scripts`.
It runs on every push and pull request.
It does three checks:

1. **Lint:** runs ShellCheck on every script.
2. **Syntax:** runs `bash -n` on every script.
3. **Tests:** runs `tests/shellcheck.test.sh`.

You do not install anything on your machine. GitHub runs the checks.

To see the result, open the repository **Actions** tab and select the `CI` workflow.

### ShellCheck.net (one file at a time)

Open <https://www.shellcheck.net>.
Paste a script in the page and click **Check**.
The site shows common errors, best practices and suggestions for each line.

This is the same tool that the CI job uses.
The CI job uses the command line version, so it checks all files together.

ShellCheck reads the file `.shellcheckrc` in the repository root.
That file tells ShellCheck that these scripts are Bash and how to follow
`source` calls such as `src/commons.sh` and `src/vendors/azure/commons/azr-commons.sh`.

## Run the checks on your machine (optional)

You only need Bash and, for lint, ShellCheck.
Run the commands from the repository root.

```bash
# Lint (needs the shellcheck command)
shellcheck cloudbp.sh src/*.sh src/vendors/azure/*.sh src/vendors/azure/commons/*.sh src/vendors/azure/xx/*.sh tests/*.sh

# Syntax check (only Bash)
for f in cloudbp.sh src/*.sh src/vendors/azure/*.sh src/vendors/azure/commons/*.sh src/vendors/azure/xx/*.sh tests/*.sh; do bash -n "$f"; done

# Tests (only Bash, no Azure account needed)
bash tests/shellcheck.test.sh
```

The test needs ShellCheck and does not touch Azure.

## Script names

- `cloudbp.sh`: the dispatcher. It checks the arguments and runs one action file.
- `src/commons.sh`: shared functions without provider CLI calls.
- `src/vendors/azure/create-<resource>.sh`: create one resource group or one resource.
- `src/vendors/azure/delete-<resource>.sh`: delete one resource group or one resource.
- `src/vendors/azure/commons/*.sh`: shared Azure functions only. They are never run alone.
- `src/vendors/azure/xx/*.sh`: prepare the files the other scripts read. Example: set the app name and the stage.

## Good practices for these scripts

- `src/commons.sh` sets `set -euo pipefail` (fail on error, unset variable and pipeline failure).
  Do not set it again in the other files.
- Use `local` for function variables.
- Quote all variables. Use `"${VAR}"` when the value can have spaces or special characters.
- Use `if ! command; then` to check a failure. Do not check `$?` after the command.
- Use `$(...)` instead of backticks.
- Keep comments short and in simple language.
- Do not put secrets in the scripts. Read them from environment variables or the vault.
- Use LF line endings. CRLF makes the script fail on Linux and in GitHub Actions.
- A function in a `commons` file must not call `exit`. Return a status and let the script decide.

## Files

- `cloudbp.sh`: the dispatcher.
- `src/commons.sh`: shared functions without provider CLI calls (`error`, `log`, `stage_validate`,
  `registry_get`, `registry_set`, `registry_appLoad`, `blueprint_resolve`, `blueprint_forEach`, ...).
  It also holds the paths of the YAML files.
- `src/vendors/azure/commons/azr-commons.sh`: shared Azure functions (`azr_check`, `azrRegistry_rgLoad`,
  the `azrRegistry_*` stage variants, `azrJson_toArgs`, `azrResourceProvider_register`, ...).
  It sources `src/commons.sh`.
- `src/vendors/azure/commons/azr-<resource>.sh`: Azure functions for one resource.
  Each one sources `azr-commons.sh` and is sourced by its action script.
- `blueprint.yaml`: manual parameters, in the project folder. The scripts only read it.
- `registry.yaml`: resource registry, in the project folder. The scripts read and write it.
- `secrets.yaml`: secret values, by stage, in the project folder. The scripts only read it.
- `properties.yaml`: property values, by stage, in the project folder. The scripts only read it.
- `features.yaml`: feature flags, by stage, in the project folder. The scripts only read it.
- `src/vendors/azure/select-stage.sh`: select the current stage of the current vendor in `registry.yaml`.
- `src/vendors/azure/select-vendor.sh`: select the current provider in `registry.yaml`.
- `src/vendors/azure/xx/xx-app-vendor.sh`: change the current provider in `registry.yaml`.
- `src/vendors/azure/list-registry.sh`: list the provisioned resources for the current vendor and stage
  from `registry.yaml`.
- `src/vendors/azure/list-blueprint.sh`: list the blueprint values for the current vendor and stage
  from `blueprint.yaml`. A stage value overrides the vendor default.
- `src/vendors/azure/list-properties.sh`: list the properties for the current vendor and stage
  from `properties.yaml`. A stage value overrides the `value` key.
- `src/vendors/azure/list-features.sh`: list the feature flags for the current vendor and stage
  from `features.yaml`. A stage value overrides the `value` key.
- `src/vendors/azure/list-secrets.sh`: list the secret key names for the current vendor from `secrets.yaml`.
- `src/vendors/azure/update-properties.sh`: set the properties from `properties.yaml` in App Configuration
  for the current vendor and stage.
- `src/vendors/azure/update-features.sh`: set the feature flags from `features.yaml` in App Configuration
  for the current vendor and stage.
- `src/vendors/azure/update-secrets.sh`: set the secrets from `secrets.yaml` in Key Vault
  for the current vendor and stage.
- `.shellcheckrc`: ShellCheck configuration for this folder.
- `tests/shellcheck.test.sh`: ShellCheck test for the dispatcher and every script.
- `scraps/`: old files that no script uses. Do not add new files here.
