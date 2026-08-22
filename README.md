# ☁️ Azure **Fabric Capacity** Terraform Module

> Provisions a Microsoft Fabric capacity (`Microsoft.Fabric/capacities`) as a single, secure-by-default resource. Targets `hashicorp/azurerm ~> 4.0`.

[![Terraform](https://img.shields.io/badge/Terraform-%3E%3D%201.12.0-7B42BC?logo=terraform)](https://developer.hashicorp.com/terraform)
[![azurerm](https://img.shields.io/badge/azurerm-~%3E%204.0-0078D4?logo=microsoftazure)](https://registry.terraform.io/providers/hashicorp/azurerm/latest)
[![Module Version](https://img.shields.io/badge/module-v1.0.0-1F6FEB)](#)
[![Type](https://img.shields.io/badge/type-standalone-8957E5)](#)
[![Resources](https://img.shields.io/badge/resources-1-2E7D32)](#)

---

## 🧩 Overview

This module manages a single Microsoft Fabric capacity — the compute-and-billing unit that powers Fabric workspaces and their items (OneLake, Power BI, Data Engineering, Data Factory, Data Warehouse, and Real-Time Intelligence).

- 🧮 Creates one `azurerm_fabric_capacity` resource named `this`.
- 📏 Sizes the capacity with a validated `sku` (`F2` … `F2048`, tier `Fabric`).
- 👥 Assigns capacity administrators as explicit Microsoft Entra ID principals.
- 🏷️ Applies tags and optional operation timeouts.
- 🔒 Leaves nothing exposed by default — the empty call grants no capacity administration until the caller names principals.

> 💡 **Why it matters:** A Fabric capacity is the cost and throughput lever for every workspace assigned to it. Choosing the SKU deliberately (and keeping the administrator list least-privilege) is the difference between a predictable analytics platform and an unbounded bill.

## ❤️ Support this project

If this module saves you time, please consider supporting it:

- ⭐ Star the repository
- 🤝 Connect on LinkedIn: [linkedin.com/in/microsoftexpert](https://linkedin.com/in/microsoftexpert)
- ☕ Buy me a coffee: [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

## 🗺️ Where this fits in the family

```mermaid
flowchart TB
  rg["Resource Group"]
  admins["Entra ID principals<br/>(capacity administrators)"]
  fc["terraform-azurerm-fabric-capacity"]
  ws["Fabric workspaces & items<br/>(OneLake, Power BI, Data Engineering)"]

  rg -->|"contains"| fc
  admins -->|"administer"| fc
  fc -->|"powers / assigned to"| ws

  classDef self fill:#0078D4,stroke:#004578,color:#fff;
  classDef keystone fill:#004578,stroke:#004578,color:#fff;
  classDef ext fill:#EEF3F8,stroke:#B8C4D0,color:#1A1A1A;

  class fc self;
  class ws keystone;
  class rg,admins ext;
```

## 🧬 What this module builds

```mermaid
flowchart LR
  subgraph inputs["Inputs"]
    name["name"]
    rgn["resource_group_name"]
    loc["location"]
    sku["sku { name, tier }"]
    admins["administration_members"]
    tags["tags"]
  end

  this["azurerm_fabric_capacity.this"]

  subgraph outputs["Outputs"]
    id["id"]
    oname["name"]
    oskun["sku_name"]
  end

  name -->|"identity"| this
  rgn -->|"placement"| this
  loc -->|"placement"| this
  sku -->|"sizing / cost"| this
  admins -->|"capacity admins"| this
  tags -->|"metadata"| this

  this -->|"emits"| id
  this -->|"emits"| oname
  this -->|"emits"| oskun

  classDef self fill:#0078D4,stroke:#004578,color:#fff;
  classDef keystone fill:#004578,stroke:#004578,color:#fff;
  classDef ext fill:#EEF3F8,stroke:#B8C4D0,color:#1A1A1A;

  class this keystone;
  class name,rgn,loc,sku,admins,tags,id,oname,oskun ext;
```

**Resource inventory**

| Resource | Count | Role |
|---|---|---|
| `azurerm_fabric_capacity.this` | 1 | The keystone Fabric capacity. Carries a single `sku` block and an optional `timeouts` block. |

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform floor | `>= 1.12.0` |
| Provider | `hashicorp/azurerm`, pinned `~> 4.0` |
| Provider block | None in this module — the caller configures `provider "azurerm" { features {} }`, auth, and subscription. |

**Schema notes that bite** (verified against the live provider schema):

- `name` is force-new. Renaming the capacity destroys and recreates it.
- `resource_group_name` is force-new. Moving the capacity to a different resource group replaces it.
- `location` is force-new. Changing regions replaces the capacity; SKU availability also varies by region.
- `sku.name` is an in-place update, not a replacement — changing it resizes the capacity live. `sku.tier` accepts only `Fabric`.
- `administration_members` is an updatable set. It is not a secret and can be changed without replacement, but an empty set leaves the capacity without administrators.
- Pause and resume are runtime operations performed through the Azure portal, CLI, or the Fabric API — they are not fields on this resource and are therefore not managed by Terraform.

## 🔑 Required Azure RBAC Roles / Permissions

- `Contributor` at the target scope (the resource group or subscription), or a custom role granting `Microsoft.Fabric/capacities/*` at the smallest scope that works.
- Registering the `Microsoft.Fabric` resource provider requires `Microsoft.Fabric/register/action` on the subscription (typically held by `Contributor` or `Owner`).

## Azure Prerequisites

- An existing resource group in a supported US Azure region.
- The `Microsoft.Fabric` resource provider registered on the target subscription.
- The Microsoft Entra ID principals you intend to name as capacity administrators must already exist (users by User Principal Name, service principals by object ID).
- The caller configures the `provider "azurerm" { features {} }` block, authentication, and subscription; this module declares none of these.

## 📁 Module Structure

```text
terraform-azurerm-fabric-capacity/
├── providers.tf   # required_version + azurerm ~> 4.0 pin; no provider block
├── variables.tf   # deeply-typed inputs; sku validation; tags + timeouts tail
├── main.tf        # azurerm_fabric_capacity.this + dynamic sku/timeouts
├── outputs.tf     # id first, then name and computed attributes
├── README.md      # this document
├── SCOPE.md       # the cross-module contract
├── LICENSE        # MIT
└── .gitignore     # canonical library ignore set
```

## ⚙️ Quick Start

```hcl
provider "azurerm" {
  features {}
}

module "fabric_capacity" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-fabric-capacity.git?ref=v1.0.0"

  name                = "fabricprod01"
  resource_group_name = "rg-analytics-prod"
  location            = "eastus2"

  sku = {
    name = "F64"
  }

  administration_members = ["analytics-admin@contoso.com"]

  tags = {
    environment = "prod"
    workload    = "fabric"
  }
}
```

> ℹ️ The caller owns the provider configuration, authentication, and the mandatory `features {}` block. This module never declares a provider.

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Source module |
|---|---|---|
| `resource_group_name` | `string` | `terraform-azurerm-resource-group` (`name`) |
| `location` | `string` | caller / `terraform-azurerm-resource-group` (`location`) |
| `administration_members` | `list(string)` | Microsoft Entra ID principals / `terraform-azurerm-user-assigned-identity` (`principal_id`) |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | Fabric capacity Resource ID (first) | diagnostics, private endpoints, downstream references |
| `name` | Fabric capacity name | tagging / naming conventions |
| `resource_group_name` | Containing resource group name | documentation / compositions |
| `location` | Deployed region | documentation / compositions |
| `sku_name` | Capacity SKU name | cost reporting / sizing reviews |
| `sku_tier` | Capacity SKU tier (`Fabric`) | documentation |
| `administration_members` | Configured administrators | governance / access reviews |

## 📚 Example Library

<details><summary><strong>1 · Minimal development capacity (F2)</strong></summary>

```hcl
module "fabric_dev" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-fabric-capacity.git?ref=v1.0.0"

  name                = "fabricdev01"
  resource_group_name = "rg-analytics-dev"
  location            = "eastus"

  sku = {
    name = "F2"
  }

  administration_members = ["data-platform-dev@contoso.com"]
}
```

> 💡 `F2` is the smallest SKU — ideal for evaluation and development. `sku.tier` defaults to `Fabric`, so only `name` is required.

</details>

<details><summary><strong>2 · Production capacity (F64)</strong></summary>

```hcl
module "fabric_prod" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-fabric-capacity.git?ref=v1.0.0"

  name                = "fabricprod01"
  resource_group_name = "rg-analytics-prod"
  location            = "eastus2"

  sku = {
    name = "F64"
  }

  administration_members = ["analytics-admin@contoso.com"]

  tags = {
    environment = "prod"
    cost_center = "BI-2026"
  }
}
```

> ℹ️ `F64` and above unlock the Fabric free-viewer entitlement, letting users consume Power BI content without a per-user Pro license.

</details>

<details><summary><strong>3 · Multiple administration members</strong></summary>

```hcl
module "fabric_shared" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-fabric-capacity.git?ref=v1.0.0"

  name                = "fabricshared01"
  resource_group_name = "rg-analytics-shared"
  location            = "centralus"

  sku = {
    name = "F32"
  }

  administration_members = [
    "platform-lead@contoso.com",
    "analytics-admin@contoso.com",
    "data-governance@contoso.com",
  ]
}
```

> 🔒 List only the principals that must administer the capacity. Every member can assign workspaces, resize, and pause/resume the capacity.

</details>

<details><summary><strong>4 · Sizing for OneLake and large data volumes (F256)</strong></summary>

```hcl
module "fabric_onelake" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-fabric-capacity.git?ref=v1.0.0"

  name                = "fabriconelake01"
  resource_group_name = "rg-lakehouse-prod"
  location            = "westus2"

  sku = {
    name = "F256"
  }

  administration_members = ["lakehouse-admin@contoso.com"]

  tags = {
    workload = "onelake"
    tier     = "enterprise"
  }
}
```

> 💡 Higher SKUs raise the capacity units available to OneLake reads/writes and concurrent lakehouse operations. Size against your measured consumption, not a guess.

</details>

<details><summary><strong>5 · Sizing for Power BI embedded workloads (F64)</strong></summary>

```hcl
module "fabric_powerbi" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-fabric-capacity.git?ref=v1.0.0"

  name                = "fabricpbi01"
  resource_group_name = "rg-reporting-prod"
  location            = "eastus2"

  sku = {
    name = "F64"
  }

  administration_members = ["reporting-admin@contoso.com"]

  tags = {
    workload = "power-bi-embedded"
  }
}
```

> ℹ️ For embedded reporting at scale, `F64` is the common baseline because it removes the free-viewer license requirement for consumers.

</details>

<details><summary><strong>6 · Sizing for Data Engineering / Spark (F128)</strong></summary>

```hcl
module "fabric_spark" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-fabric-capacity.git?ref=v1.0.0"

  name                = "fabricspark01"
  resource_group_name = "rg-dataeng-prod"
  location            = "centralus"

  sku = {
    name = "F128"
  }

  administration_members = ["data-engineering@contoso.com"]
}
```

> 💡 Spark starter pools and job-queue limits scale with the SKU — Data Engineering workloads with concurrent notebooks and pipelines benefit from a larger capacity.

</details>

<details><summary><strong>7 · Explicit SKU tier</strong></summary>

```hcl
module "fabric_explicit_tier" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-fabric-capacity.git?ref=v1.0.0"

  name                = "fabricexplicit01"
  resource_group_name = "rg-analytics-prod"
  location            = "eastus"

  sku = {
    name = "F16"
    tier = "Fabric"
  }

  administration_members = ["analytics-admin@contoso.com"]
}
```

> ℹ️ `tier` accepts only `Fabric` and defaults to it; setting it explicitly is optional and documented here for completeness.

</details>

<details><summary><strong>8 · Tagging strategy for cost allocation</strong></summary>

```hcl
module "fabric_tagged" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-fabric-capacity.git?ref=v1.0.0"

  name                = "fabrictagged01"
  resource_group_name = "rg-analytics-prod"
  location            = "eastus2"

  sku = {
    name = "F32"
  }

  administration_members = ["finops-admin@contoso.com"]

  tags = {
    environment = "prod"
    cost_center = "FIN-1024"
    owner       = "analytics-platform"
    managed_by  = "terraform"
  }
}
```

> 💡 Consistent tags make Fabric capacity spend attributable in Cost Management. Capacity is a top-line analytics cost, so tag it deliberately.

</details>

<details><summary><strong>9 · Custom operation timeouts</strong></summary>

```hcl
module "fabric_timeouts" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-fabric-capacity.git?ref=v1.0.0"

  name                = "fabrictimeouts01"
  resource_group_name = "rg-analytics-prod"
  location            = "eastus"

  sku = {
    name = "F64"
  }

  administration_members = ["analytics-admin@contoso.com"]

  timeouts = {
    create = "30m"
    update = "30m"
    delete = "30m"
  }
}
```

> ℹ️ Timeouts are optional. Omit the block to use the provider defaults.

</details>

<details><summary><strong>10 · Service principal as administrator</strong></summary>

```hcl
module "fabric_sp_admin" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-fabric-capacity.git?ref=v1.0.0"

  name                = "fabricsp01"
  resource_group_name = "rg-analytics-prod"
  location            = "eastus2"

  sku = {
    name = "F8"
  }

  # A service principal is named by its object ID rather than a UPN.
  administration_members = ["00000000-0000-0000-0000-000000000000"]
}
```

> 🔒 Use a service principal or managed identity for automated administration instead of a personal account, keeping the automation path free of standing user credentials.

</details>

<details><summary><strong>11 · Multiple capacities with <code>for_each</code></strong></summary>

```hcl
locals {
  capacities = {
    dev  = { name = "fabricdev01", location = "eastus", sku = "F2" }
    test = { name = "fabrictest01", location = "eastus", sku = "F8" }
    prod = { name = "fabricprod01", location = "eastus2", sku = "F64" }
  }
}

module "fabric" {
  source   = "git::https://github.com/microsoftexpert/terraform-azurerm-fabric-capacity.git?ref=v1.0.0"
  for_each = local.capacities

  name                = each.value.name
  resource_group_name = "rg-analytics-${each.key}"
  location            = each.value.location

  sku = {
    name = each.value.sku
  }

  administration_members = ["analytics-admin@contoso.com"]

  tags = {
    environment = each.key
  }
}
```

> 💡 Keying on a stable identifier (`dev`/`test`/`prod`) means adding or removing one environment never re-indexes the rest.

</details>

<details><summary><strong>12 · Least-privilege administrator (break-glass)</strong></summary>

```hcl
module "fabric_least_priv" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-fabric-capacity.git?ref=v1.0.0"

  name                = "fabriccritical01"
  resource_group_name = "rg-analytics-prod"
  location            = "eastus2"

  sku = {
    name = "F64"
  }

  # A single, tightly controlled administrator group.
  administration_members = ["fabric-capacity-admins@contoso.com"]
}
```

> 🔒 Prefer a managed Entra security group over enumerating individuals — membership is then governed by your identity platform, and the Terraform state stays stable across joiners and leavers.

</details>

<details><summary><strong>13 · Region selection with SKU availability in mind</strong></summary>

```hcl
module "fabric_region_aware" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-fabric-capacity.git?ref=v1.0.0"

  name                = "fabricwestus01"
  resource_group_name = "rg-analytics-west"
  location            = "westus2"

  sku = {
    name = "F512"
  }

  administration_members = ["analytics-admin@contoso.com"]
}
```

> ⚠️ The largest SKUs are not offered in every region. Confirm the target SKU is available in the chosen region before planning, and remember `location` is force-new.

</details>

<details><summary><strong>14 · 🏗️ End-to-end composition (resource group + capacity + admins)</strong></summary>

```hcl
provider "azurerm" {
  features {}
}

module "resource_group" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-resource-group.git?ref=v1.0.0"

  name     = "rg-analytics-prod"
  location = "eastus2"

  tags = {
    environment = "prod"
    workload    = "fabric"
  }
}

module "fabric_capacity" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-fabric-capacity.git?ref=v1.0.0"

  name                = "fabricprod01"
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location

  sku = {
    name = "F64"
  }

  administration_members = [
    "analytics-admin@contoso.com",
    "fabric-capacity-admins@contoso.com",
  ]

  tags = { environment = "prod" }
}

output "fabric_capacity_id" {
  value = module.fabric_capacity.id
}
```

> 💡 The resource group's `name` and `location` outputs feed the capacity's placement inputs, so the composition creates the group first and the capacity inside it — no `depends_on` needed.

</details>

## 📥 Inputs

**Required**

| Name | Type | Description |
|---|---|---|
| `name` | `string` | Fabric capacity name (force-new). |
| `resource_group_name` | `string` | Existing resource group (force-new). |
| `location` | `string` | Azure region (force-new). |
| `sku` | `object` | Capacity SKU; see the schema below. |

**Optional**

| Name | Type | Default | Description |
|---|---|---|---|
| `administration_members` | `list(string)` | `[]` | Entra ID capacity administrators. |
| `tags` | `map(string)` | `{}` | Tags applied to the capacity. |
| `timeouts` | `object` | `null` | Create/read/update/delete timeouts. |

<details><summary><strong>Full object() schemas</strong></summary>

```hcl
variable "sku" {
  type = object({
    name = string                            # F2..F2048
    tier = optional(string, "Fabric")        # only "Fabric" is valid
  })
}

variable "administration_members" {
  type    = list(string)
  default = []
}

variable "tags" {
  type    = map(string)
  default = {}
}

variable "timeouts" {
  type = object({
    create = optional(string)
    read   = optional(string)
    update = optional(string)
    delete = optional(string)
  })
  default = null
}
```

`sku.name` is validated against `F2, F4, F8, F16, F32, F64, F128, F256, F512, F1024, F2048`; `sku.tier` is validated against `Fabric`.

</details>

## 🧾 Outputs

| Output | Description | Kind |
|---|---|---|
| `id` | The Azure Resource ID of the Fabric capacity | Passthrough |
| `name` | The name of the Fabric capacity | Passthrough |
| `resource_group_name` | The name of the resource group that contains the Fabric capacity | Passthrough |
| `location` | The Azure region the Fabric capacity is deployed into | Passthrough |
| `sku_name` | The capacity SKU name (for example F2, F64) | Passthrough |
| `sku_tier` | The capacity SKU tier (Fabric) | Passthrough |
| `administration_members` | The Microsoft Entra ID principals configured as capacity administrators | Passthrough |
| `capacity_units` | The numeric capacity-unit count behind the SKU name - the 2 in F2, the 64 in F64 | Passthrough |
| `sku_step_doubles_cost` | Constant true | Constant |
| `includes_power_bi_free_viewer_entitlement` | True at F64 and above, where Fabric includes the entitlement that lets users without a Power BI Pro licence view content hosted on the capacity | Passthrough |
| `billed_whether_used` | Constant true | Constant |
| `pause_is_not_a_terraform_operation` | Constant true, and the practical corollary of the line above | Constant |
| `has_no_administrators` | True when administration_members is empty | Passthrough |
| `administrator_count` | How many principals hold capacity administration | Passthrough |
| `resize_is_in_place` | Constant true, and unusual enough to state | Constant |
| `name_is_immutable_and_lowercase_only` | Constant true | Constant |
| `tier_has_exactly_one_legal_value` | Constant true | Constant |

## 🧠 Architecture Notes

- **Force-new identity fields.** `name`, `resource_group_name`, and `location` each force replacement. Treat them as immutable after the first apply; plan a migration if any must change.
- **Resizing is in place.** Changing `sku.name` updates the capacity live rather than replacing it. This is how you scale up for a heavy Data Engineering or OneLake workload and scale down afterward — but note the change happens through Terraform state, so keep the module the single owner of the SKU.
- **The `sku` block is rendered dynamically** from a single-element collection, with `try()` guarding the optional `tier` so an omitted tier renders as `Fabric` rather than an error.
- **Administrators must be explicit.** The empty call sets no administrators; a capacity without administrators cannot be used effectively. Supply at least one Entra principal, and prefer a security group so state stays stable.
- **Pause/resume and cost control live outside Terraform.** The capacity's running state is a runtime operation (portal, CLI, or Fabric API). This resource manages the capacity's existence and size, not its paused/resumed state, so cost automation belongs in an operational tool, not in this module.
- **`features {}` dependence.** The provider will not initialize without a caller-side `provider "azurerm" { features {} }` block; that block belongs to the root module.

## 🧱 Design Principles

| Concern | Secure default (empty call) | Opt-out (caller must type it) |
|---|---|---|
| Capacity administration | `administration_members = []` (no principals granted) | supply explicit Entra principals |
| SKU sizing | no default — the caller must choose a size deliberately | set `sku.name` |
| SKU tier | `Fabric` (the only supported tier), validated | — |
| Identity model | administrators are named Entra principals, not embedded credentials | — |

> This resource exposes no public-network, TLS, or encryption toggles at this layer — data-plane protections (managed private endpoints, workspace-level private links, customer-managed keys) are configured on the Fabric workspaces assigned to the capacity, not on the capacity resource itself.

## 🚀 Runbook

```powershell
terraform init -backend=false
terraform validate
terraform fmt -check
```

- Pin the module with `?ref=v1.0.0` — never a branch.
- This library is plan-only during authoring; a human runs `terraform plan` and `terraform apply` from CI against real credentials.

## 🧪 Testing

The offline proof gate runs without any cloud credentials:

- `terraform init -backend=false` installs the pinned provider without configuring a backend.
- `terraform validate` proves the configuration is type-correct against the pinned provider schema — it catches every typing mistake the `object()` schemas are designed to surface, including an out-of-range `sku.name`.
- `terraform fmt -check` enforces canonical formatting.

Only `terraform plan` (run by a human, against real credentials, from CI) exercises the ARM API. `validate` and `fmt` never call Azure.

## 💬 Example Output

```text
Apply complete! Resources: 1 added, 0 changed, 0 destroyed.

Outputs:

id                      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-analytics-prod/providers/Microsoft.Fabric/capacities/fabricprod01"
name                    = "fabricprod01"
resource_group_name     = "rg-analytics-prod"
location                = "eastus2"
sku_name                = "F64"
sku_tier                = "Fabric"
administration_members  = [
  "analytics-admin@contoso.com",
]
```

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `sku.name must be one of: F2, F4, ...` at plan time | An unsupported SKU string was supplied | Use a valid Fabric SKU (`F2` … `F2048`). |
| Plan shows the capacity being **replaced** after a rename | `name`, `resource_group_name`, or `location` changed — all force-new | Keep these stable; create a new capacity and migrate workspaces if a change is unavoidable. |
| `Microsoft.Fabric` provider not registered | The resource provider is not registered on the subscription | Register `Microsoft.Fabric` (`az provider register --namespace Microsoft.Fabric`). |
| SKU not available in the chosen region | The larger SKUs are not offered everywhere | Choose a region that offers the SKU, or a smaller SKU; remember `location` is force-new. |
| Capacity created but unusable | No administrators were set | Provide at least one principal in `administration_members`. |
| `provider not initialized` / `features` error | The caller root module lacks `provider "azurerm" { features {} }` | Add the `features {}` block to the root module. |

## 🔗 Related Docs

- Terraform Registry: [`azurerm_fabric_capacity`](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/fabric_capacity)
- Microsoft Learn: [Microsoft Fabric capacity licenses and SKUs](https://learn.microsoft.com/fabric/enterprise/licenses)
- Microsoft Learn: [Plan your capacity size](https://learn.microsoft.com/fabric/enterprise/plan-capacity)
- Microsoft Learn: [Pause and resume your capacity](https://learn.microsoft.com/fabric/enterprise/pause-resume)
- Sibling modules: `terraform-azurerm-resource-group`, `terraform-azurerm-user-assigned-identity`
- This module's `SCOPE.md`

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
