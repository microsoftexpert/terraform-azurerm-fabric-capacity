output "id" {
  description = "The Azure Resource ID of the Fabric capacity."
  value       = azurerm_fabric_capacity.this.id
}

output "name" {
  description = "The name of the Fabric capacity."
  value       = azurerm_fabric_capacity.this.name
}

output "resource_group_name" {
  description = "The name of the resource group that contains the Fabric capacity."
  value       = azurerm_fabric_capacity.this.resource_group_name
}

output "location" {
  description = "The Azure region the Fabric capacity is deployed into."
  value       = azurerm_fabric_capacity.this.location
}

output "sku_name" {
  description = "The capacity SKU name (for example F2, F64)."
  value       = one(azurerm_fabric_capacity.this.sku[*].name)
}

output "sku_tier" {
  description = "The capacity SKU tier (Fabric)."
  value       = one(azurerm_fabric_capacity.this.sku[*].tier)
}

output "administration_members" {
  description = "The Microsoft Entra ID principals configured as capacity administrators."
  value       = azurerm_fabric_capacity.this.administration_members
}

# -----------------------------------------------------------------------------
# Derived facts - consequential, invisible in state, inferable from nothing else.
# -----------------------------------------------------------------------------

output "capacity_units" {
  description = "The numeric capacity-unit count behind the SKU name - the 2 in F2, the 64 in F64. Emitted because the SKU strings sort lexically rather than numerically, so F1024 reads as smaller than F2 in any alphabetical listing, and because the number is what actually doubles: every step up the list is twice the capacity and twice the rate."
  value       = tonumber(replace(var.sku.name, "F", ""))
}

output "sku_step_doubles_cost" {
  description = "Constant true. The F-series is a doubling ladder - F2, F4, F8 and so on - so moving one step up the list does not increase the bill incrementally, it doubles it. A resize is an in-place update with no replacement and no warning beyond the changed string, which makes it the easiest expensive edit in this module."
  value       = true
}

output "includes_power_bi_free_viewer_entitlement" {
  description = "True at F64 and above, where Fabric includes the entitlement that lets users without a Power BI Pro licence view content hosted on the capacity. Below F64 those viewers each need their own licence, so the jump from F32 to F64 can be cheaper overall than it looks despite doubling the capacity price - and dropping below F64 silently removes an entitlement people were relying on."
  value       = tonumber(replace(var.sku.name, "F", "")) >= 64
}

output "billed_whether_used" {
  description = "Constant true. A Fabric capacity bills for its SKU continuously from creation, whether or not a workspace is assigned to it or a single query runs. It CAN be paused to stop compute charges - but pausing is a runtime operation this resource does not model, so a capacity left running is a bill with nothing in the Terraform state to show for it."
  value       = true
}

output "pause_is_not_a_terraform_operation" {
  description = "Constant true, and the practical corollary of the line above. Pausing and resuming a Fabric capacity is done through the portal, CLI or API - there is no argument here for it, and no drift is reported when someone pauses the capacity outside Terraform. A plan on a paused capacity looks exactly like a plan on a running one."
  value       = true
}

output "has_no_administrators" {
  description = "True when administration_members is empty. The capacity is created and bills regardless, but nobody can assign workspaces to it, resize it or pause it through Fabric until an administrator exists - so the empty call produces a capacity that costs money and cannot be used. Reported rather than refused, because the administrators can legitimately be granted elsewhere."
  value       = length(var.administration_members) == 0
}

output "administrator_count" {
  description = "How many principals hold capacity administration. These can assign workspaces, resize the capacity and pause or resume it - which makes the set a cost-control boundary as much as an access one."
  value       = length(var.administration_members)
}

output "resize_is_in_place" {
  description = "Constant true, and unusual enough to state. Changing sku.name RESIZES the capacity rather than replacing it - no destroy, no new resource, no interruption in the plan output. That is convenient and it is also why a one-character edit from F64 to F128 reads as a trivial diff."
  value       = true
}

output "name_is_immutable_and_lowercase_only" {
  description = "Constant true. The capacity name is force-new and the provider enforces lowercase letters and digits only, starting with a letter, 3 to 63 characters - no hyphens, which most Azure naming conventions use. So a name following a house convention with hyphens is refused, and correcting a name after creation replaces the capacity."
  value       = true
}

output "tier_has_exactly_one_legal_value" {
  description = "Constant true. sku.tier is a closed set with a single member, \"Fabric\". The argument exists because the underlying API models a tier, not because there is a choice to make - so the honest advice is to leave it at the module default rather than restating it, since the only thing that can be typed there is either right or rejected."
  value       = true
}
