###############################################################################
# Primary identity
###############################################################################

variable "name" {
  description = <<-EOT
    THE STRICTEST NAMING RULE IN THIS LIBRARY'S NEIGHBOURHOOD, and stricter than almost every other Azure
    resource: `^[a-z]([a-z\d]{2,62})$` - **3 to 63 characters, lowercase letters and digits ONLY, and it
    must start with a lowercase letter.** No hyphens. No underscores. No periods. No uppercase.

    That rules out most house naming conventions outright. `fab-capacity-prod` is refused, `fabprod01` is
    accepted, and there is no separator available to make a long name readable - so pick a short one
    deliberately rather than truncating a standard pattern and hoping.

    FORCE-NEW, and a Fabric capacity is not a cheap thing to recreate: every workspace assigned to it has
    to be reassigned, and the capacity bills from the moment it exists. Getting the name right first
    matters more here than on a resource you can rename by rebuilding in a minute.

    Name of the Microsoft Fabric capacity (the `Microsoft.Fabric/capacities`
    resource). Must be globally unique, lower-case alphanumeric, and stable for
    the life of the resource.

    Force-new: changing `name` destroys and recreates the capacity.
  EOT
  type        = string

  validation {
    condition     = length(var.name) >= 3 && length(var.name) <= 63
    error_message = "name must be 3 to 63 characters - the provider's own bound, expressed in its regex as one leading letter plus 2 to 62 further characters."
  }

  validation {
    condition     = can(regex("^[a-z][a-z0-9]*$", var.name))
    error_message = "name may contain only LOWERCASE letters and digits, and must start with a lowercase letter. Hyphens, underscores, periods and uppercase letters are all refused - which rules out most house naming conventions, so choose a short name rather than truncating a standard pattern."
  }

  validation {
    condition     = !startswith(var.name, "/subscriptions/")
    error_message = "name must be the capacity's bare NAME, not an Azure Resource ID."
  }
}

###############################################################################
# Required placement
###############################################################################

variable "resource_group_name" {
  description = <<-EOT
    Force-new, via `commonschema.ResourceGroupName()` - the flag lives in the helper rather than on the
    field, so a `ForceNew: true` grep of the provider's resource file does not show it.

    PUT THE CAPACITY WHERE ITS COST IS ACCOUNTED FOR. A Fabric capacity is a continuous bill rather than a
    per-use charge, and the resource group is what most cost reports group by. A capacity sitting in a
    shared platform group tends to become nobody's line item, which is how an F64 survives the project
    that needed it.

    Name of the existing resource group that will contain the Fabric capacity.
    This module references the resource group; it does not create it.

    Force-new: changing `resource_group_name` destroys and recreates the
    capacity.
  EOT
  type        = string

  validation {
    condition     = length(var.resource_group_name) <= 90 && !endswith(var.resource_group_name, ".")
    error_message = "resource_group_name must be at most 90 characters and may not end with a period - Azure's own rules for a resource group name."
  }

  validation {
    condition     = !startswith(var.resource_group_name, "/subscriptions/")
    error_message = "resource_group_name must be the group's NAME, not its Resource ID."
  }
}

variable "location" {
  description = <<-EOT
    Force-new, via `commonschema.Location()`. Both the canonical form ("eastus2") and the display form
    ("East US 2") are accepted, because the provider lowercases and strips spaces before comparing - so
    this module does not validate against a region list, which would go stale the moment Azure opens one.

    THE CAPACITY'S REGION IS WHERE THE COMPUTE RUNS AND WHERE ONELAKE DATA COMES TO REST for workspaces
    assigned to it, so it is a data-residency decision and not only a latency one. Fabric is not available
    in every region, and moving a capacity is a destroy-and-recreate with every workspace reassigned.

    Azure region for the Fabric capacity (for example "eastus", "eastus2",
    "westus2", "centralus"). Region availability for individual SKUs varies;
    confirm the target SKU is offered in the chosen region.

    Force-new: changing `location` destroys and recreates the capacity.
  EOT
  type        = string

  validation {
    condition     = !can(regex("/", var.location))
    error_message = "location must be a region name such as \"eastus2\" or \"East US 2\", not a Resource ID or a path. A value containing \"/\" is never a region. Both forms are accepted because the provider normalises before comparing."
  }
}

variable "sku" {
  description = <<-EOT
    EVERY STEP UP THIS LADDER DOUBLES BOTH CAPACITY AND COST. The eleven SKUs are F2, F4, F8, F16, F32,
    F64, F128, F256, F512, F1024 and F2048, and the number is the capacity-unit count - so F64 is
    thirty-two times an F2, in throughput and in price. There is no intermediate size to retreat to; the
    choice is which power of two you are paying for. See `sku_step_doubles_cost` and `capacity_units`.

    **F64 IS A THRESHOLD, NOT JUST A SIZE.** At F64 and above, Fabric includes the entitlement that lets
    users without a Power BI Pro licence view content hosted on the capacity. Below F64 every viewer needs
    their own licence. So the jump from F32 to F64 can be cheaper overall than it looks, and the jump from
    F64 down to F32 can be far more expensive than it looks - neither of which appears anywhere in the
    plan. See `includes_power_bi_free_viewer_entitlement`.

    RESIZING IS IN PLACE, WHICH IS UNUSUAL ENOUGH TO STATE. `sku.name` is not force-new: changing it
    resizes the capacity without destroying it or disturbing the workspaces assigned to it. `sku.tier` has
    exactly one legal value, `Fabric`, so it is a required argument with no decision in it.

    AND PAUSING IS NOT A TERRAFORM OPERATION. A capacity bills continuously from creation, whether or not
    a single workspace uses it; the pause/resume that makes Fabric affordable is a portal or API action
    that Terraform neither performs nor observes. `terraform plan` on a paused capacity looks exactly like
    one on a running capacity. See `billed_whether_used` and `pause_is_not_a_terraform_operation`.

    Capacity SKU. Sizing is the primary cost and performance lever for a Fabric
    capacity, and it drives OneLake, Power BI, Data Engineering, Data Factory,
    and Real-Time Intelligence throughput for every workspace assigned to it.

      name = capacity size, one of:
             F2, F4, F8, F16, F32, F64, F128, F256, F512, F1024, F2048
             (F64 and above unlock the Fabric free-viewer entitlement for
             Power BI content).
      tier = capacity tier. Only "Fabric" is valid; defaults to "Fabric".

    Changing `name` resizes the capacity in place (an update, not a
    replacement). No default is provided, so the caller must choose a size
    deliberately.
  EOT
  type = object({
    name = string
    tier = optional(string, "Fabric")
  })

  validation {
    condition     = can(regex("^F(2|4|8|16|32|64|128|256|512|1024|2048)$", var.sku.name))
    error_message = "sku.name must be one of: F2, F4, F8, F16, F32, F64, F128, F256, F512, F1024, F2048."
  }

  validation {
    condition     = contains(["Fabric"], var.sku.tier)
    error_message = "sku.tier must be \"Fabric\" (the only tier supported by Microsoft Fabric capacities)."
  }
}

###############################################################################
# Optional configuration
###############################################################################

variable "administration_members" {
  description = <<-EOT
    Capacity administrators, as a list of Microsoft Entra ID principals
    identified by User Principal Name (for example "admin@contoso.com") or, for
    a service principal, its object ID.

    Least-privilege guidance: name only the principals that must administer the
    capacity (assign, pause/resume, resize). Defaults to an empty list so the
    empty call grants no capacity administration; supply explicit principals to
    opt in. At least one administrator is required before the capacity can be
    used, so a real deployment should set this.

    THE PROVIDER CHECKS ONLY THAT EACH ENTRY IS NON-EMPTY. It does not verify the format, and certainly
    not that the principal exists in the tenant - a typo applies cleanly and simply grants nothing to
    nobody. The check below catches the shape; only Entra can confirm the rest.

    Note the two accepted forms are genuinely different things: a UPN for a user, and an OBJECT ID (a
    GUID) for a service principal. A service principal's application/client ID is NOT accepted here, and
    it looks identical to an object ID, so the two are easy to swap with no error to show for it.
  EOT
  type        = list(string)
  default     = []

  validation {
    condition = alltrue([
      for m in var.administration_members :
      can(regex("^[^@[:space:]]+@[^@[:space:]]+[.][^@[:space:]]+$", m)) ||
      can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", m))
    ])
    error_message = "Each administration_members entry must be either a User Principal Name (\"admin@contoso.com\") or a service principal's OBJECT ID as a GUID. The provider only checks that the string is non-empty, so a typo would otherwise apply cleanly and grant capacity administration to nobody."
  }

  validation {
    condition     = length(var.administration_members) == length(distinct(var.administration_members))
    error_message = "administration_members contains a duplicate principal. The provider stores this as a set, so a duplicate is silently collapsed rather than refused - it is listed here because a duplicate usually means one of the two entries was meant to be a different principal."
  }
}

###############################################################################
# Universal tail
###############################################################################

variable "tags" {
  description = <<-EOT
    Tags to apply to the Fabric capacity.

    TAGS AND THE SKU ARE THE ONLY THINGS ABOUT THIS RESOURCE THAT CHANGE WITHOUT DESTROYING IT - `name`,
    `location` and `resource_group_name` are all force-new, and replacing a capacity means reassigning
    every workspace that was using it.

    TAG IT WITH WHO PAYS AND WHAT IT IS FOR. A Fabric capacity is a standing bill that is easy to lose
    track of precisely because nothing about it fails when it is idle, and the tag is what lets a cost
    review ask the owner rather than guess. An expected-review-date tag is worth more here than on most
    resources.

    Azure's own limits are checked below; the provider enforces none of them.
  EOT
  type        = map(string)
  default     = {}

  validation {
    condition     = length(var.tags) <= 50
    error_message = "tags may contain at most 50 entries - an Azure limit the provider does not enforce."
  }

  validation {
    condition     = alltrue([for k, v in var.tags : length(k) >= 1 && length(k) <= 512 && length(v) <= 256])
    error_message = "each tag NAME must be 1 to 512 characters and each tag VALUE at most 256 - Azure's limits, unchecked by the provider. The two are different numbers."
  }

  validation {
    condition     = alltrue([for k, v in var.tags : !can(regex("[<>%&?/]", k))])
    error_message = "a tag NAME may not contain any of < > % & ? / or a backslash - an Azure limit on names only. Tag VALUES accept any character."
  }
}

variable "timeouts" {
  description = <<-EOT
    Optional operation timeouts as Go duration strings, for example "45m". Omit for the provider's
    defaults, which are create 30m, update 30m, read 5m and delete 30m.

    A RESIZE RUNS THROUGH THE UPDATE TIMEOUT, and it is the operation most likely to need room: moving
    between capacity units is a real allocation rather than a metadata write, and a large step is slower
    than a small one. The default is usually adequate; raise `update` before raising anything else.

    THE DELETE TIMEOUT IS NOT WHAT PROTECTS YOU FROM DELETING A CAPACITY IN USE. Destroying this resource
    does not ask whether workspaces are assigned to it - the workspaces simply stop working. That is a
    sequencing question for the caller, not a timeout.

    OBJECT-TYPE CONVERSION SILENTLY DISCARDS UNKNOWN KEYS, so a misspelled key produces no error at
    `validate`, none at `plan`, and no trace in the value the provider receives.
  EOT
  type = object({
    create = optional(string)
    read   = optional(string)
    update = optional(string)
    delete = optional(string)
  })
  default = null

  validation {
    condition = var.timeouts == null ? true : length([
      for v in [var.timeouts.create, var.timeouts.read, var.timeouts.update, var.timeouts.delete] :
      v if v != null && !can(regex("^[0-9]+(ns|us|ms|s|m|h)([0-9]+(ns|us|ms|s|m|h))*$", trimspace(v)))
    ]) == 0
    error_message = "each timeout must be a Go duration such as \"30s\", \"45m\" or \"1h30m\". Anchored at both ends: a pattern testing only the final character accepts values like \"abcm\"."
  }

  validation {
    condition = var.timeouts == null ? true : length([
      for v in [var.timeouts.create, var.timeouts.read, var.timeouts.update, var.timeouts.delete] :
      v if v != null && can(regex("^0+(ns|us|ms|s|m|h)?$", trimspace(v)))
    ]) == 0
    error_message = "a timeout of zero aborts the operation immediately - it does not disable the limit and does not fall back to the provider default. Omit the key instead."
  }
}
