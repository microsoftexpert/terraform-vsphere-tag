variable "category_name" {
 description = <<-EOT
 The display name of the tag category to create (vsphere_tag_category.name).
 Required. Must be unique within vCenter Server.
 Example: category_name = "environment"
 EOT
 type = string

 validation {
 condition = length(trimspace(var.category_name)) > 0
 error_message = "category_name must be a non-empty string."
 }
}

variable "cardinality" {
 description = <<-EOT
 How many tags from this category may be assigned to a single object at once
 (vsphere_tag_category.cardinality). Required. One of:
 - "SINGLE": an object may hold at most one tag from this category (more restrictive)
 - "MULTIPLE": an object may hold many tags from this category

 Immutable: changing cardinality forces the category (and every tag in it) to be
 destroyed and recreated. There is no universally "safe" value, so it is required
 rather than defaulted — choose deliberately.
 EOT
 type = string

 validation {
 condition = contains(["SINGLE", "MULTIPLE"], var.cardinality)
 error_message = "cardinality must be one of: SINGLE, MULTIPLE."
 }
}

variable "associable_types" {
 description = <<-EOT
 The set of vCenter managed-object types whose objects may carry tags from this
 category (vsphere_tag_category.associable_types). Required; at least one type.

 Additive-only: you may ADD associable types to an existing category in place, but
 REMOVING a type is rejected by vCenter and will error on the next apply. Enumerate
 the full intended set up front. To allow a tag to apply to every object type, list
 all of the valid types below.

 Valid types (vSphere 8 / vmware/vsphere provider 2.16.1):
 Folder, ClusterComputeResource, Datacenter, Datastore, StoragePod,
 DistributedVirtualPortgroup, DistributedVirtualSwitch,
 VmwareDistributedVirtualSwitch, HostSystem,
 com.vmware.content.Library, com.vmware.content.library.Item,
 HostNetwork, Network, OpaqueNetwork, ResourcePool, VirtualApp, VirtualMachine

 Example: associable_types = ["VirtualMachine", "Datastore"]
 EOT
 type = set(string)

 validation {
 condition = length(var.associable_types) > 0
 error_message = "associable_types must contain at least one object type."
 }

 validation {
 condition = alltrue([
 for t in var.associable_types: contains([
 "Folder",
 "ClusterComputeResource",
 "Datacenter",
 "Datastore",
 "StoragePod",
 "DistributedVirtualPortgroup",
 "DistributedVirtualSwitch",
 "VmwareDistributedVirtualSwitch",
 "HostSystem",
 "com.vmware.content.Library",
 "com.vmware.content.library.Item",
 "HostNetwork",
 "Network",
 "OpaqueNetwork",
 "ResourcePool",
 "VirtualApp",
 "VirtualMachine",
 ], t)
 ])
 error_message = "associable_types may only contain: Folder, ClusterComputeResource, Datacenter, Datastore, StoragePod, DistributedVirtualPortgroup, DistributedVirtualSwitch, VmwareDistributedVirtualSwitch, HostSystem, com.vmware.content.Library, com.vmware.content.library.Item, HostNetwork, Network, OpaqueNetwork, ResourcePool, VirtualApp, VirtualMachine."
 }
}

variable "category_description" {
 description = <<-EOT
 Optional free-text description for the tag category
 (vsphere_tag_category.description). Defaults to null (no description set).
 EOT
 type = string
 default = null
}

variable "tags" {
 description = <<-EOT
 Child tags to create within this category. Keyed map: the map KEY is the tag's
 display name (vsphere_tag.name, unique within the category); the value object
 carries the tag's optional attributes. Rendered with for_each, so adding or
 removing a tag never re-indexes the surviving tags. Defaults to {} (a category
 with no tags yet — tags can be added later).

 tags = {
 "production" = { description = "Production workloads" } # description optional
 "staging" = {} # no description
 }
 EOT
 type = map(object({
 description = optional(string, null)
 }))
 default = {}

 validation {
 condition = alltrue([for k in keys(var.tags): length(trimspace(k)) > 0])
 error_message = "Each tag name (a key in the tags map) must be a non-empty string."
 }
}
