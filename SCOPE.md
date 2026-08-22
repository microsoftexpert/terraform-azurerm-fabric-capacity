# SCOPE — terraform-azurerm-fabric-capacity

## Design intent
Manages a single Microsoft Fabric capacity (`Microsoft.Fabric/capacities`). The one resource `azurerm_fabric_capacity` is named `this`. Secure by default: the empty call grants no capacity administration, and every relaxation is an explicit caller opt-in. This is a standalone primitive; cross-cutting concerns (diagnostics, private endpoints, workspace-level data protections) are composed from sibling modules or configured on the Fabric workspaces assigned to the capacity, and are consumed here by `id`.

## In scope
- `azurerm_fabric_capacity` — a single resource named `this`, carrying one `sku` block and an optional `timeouts` block.

## 🔑 Required Azure RBAC Roles / Permissions
- `Contributor` at the target scope (resource group or subscription), or a custom role granting `Microsoft.Fabric/capacities/*` at the smallest scope that works.
- Registering the resource provider requires `Microsoft.Fabric/register/action` on the subscription (held by `Contributor` or `Owner`).

## Azure Prerequisites
- An existing resource group in a supported US Azure region.
- The `Microsoft.Fabric` resource provider registered on the target subscription.
- The Microsoft Entra ID principals named as capacity administrators must already exist (users by User Principal Name, service principals by object ID).
- The caller configures the `provider "azurerm" { features {} }` block, auth, and subscription; the module declares none of these.

## Consumes
| Input | Type | Source module |
|---|---|---|
| `resource_group_name` | `string` | `terraform-azurerm-resource-group` (`name`) |
| `location` | `string` | caller / `terraform-azurerm-resource-group` (`location`) |
| `administration_members` | `list(string)` | Microsoft Entra ID principals / `terraform-azurerm-user-assigned-identity` (`principal_id`) |

## Emits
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

> No plaintext secret is emitted; any unavoidable secret output is marked `sensitive = true`.

## Provider gotchas
- `name`, `resource_group_name`, and `location` are force-new — changing any of them destroys and recreates the capacity.
- `sku.name` is an in-place update (a resize), not a replacement; `sku.tier` accepts only `Fabric`.
- `administration_members` is an updatable set; an empty set leaves the capacity without administrators.
- Pause and resume are runtime operations (portal, CLI, or Fabric API), not fields on this resource, and are therefore not managed here.
- The provider will not initialize without a caller-side `features {}` block; that belongs to the root module, not here.

## Design decisions
- Per this module suite's single-primary-resource convention, the resource is named `this`.
- Per this suite's secure-by-default convention, the empty call grants no capacity administration; naming Entra principals in `administration_members` is an explicit caller opt-in.
- `sku.name` and `sku.tier` are validated against closed value sets so a malformed size or tier fails at plan time rather than deep in an apply.
- These are this module suite's conventions; all argument facts are confirmed against the live provider schema.
