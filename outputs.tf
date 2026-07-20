# id (the keystone's managed identifier) is intentionally the first output.
output "id" {
 description = "The id of the tag category — its vSphere URN (e.g. urn:vmomi:InventoryServiceCategory:...). The cross-reference identifier for this category."
 value = vsphere_tag_category.this.id
}

output "name" {
 description = "The display name of the tag category."
 value = vsphere_tag_category.this.name
}

output "category_id" {
 description = "Alias of `id`: the tag category URN, exposed under the name sibling modules consume (e.g. a tag-based vm_storage_policy rule that references this category)."
 value = vsphere_tag_category.this.id
}

output "tag_ids" {
 description = <<-EOT
 Map of tag name => tag id (URN). Wire these into the `tags` list of any taggable
 sibling module, for example:
 tags = [module.tf_mod_vsphere_tag.tag_ids["production"]]
 Empty map when var.tags is {}.
 EOT
 value = { for name, tag in vsphere_tag.this: name => tag.id }
}
