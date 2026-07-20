# tf_mod_vsphere_tag — a tag category (keystone) plus its child tags.
#
# Tagging requires vCenter Server; it is not supported on direct ESXi connections.
# This module creates the category and the tags only. Attaching a tag to an
# inventory object is the job of each taggable resource (via its own `tags`
# argument), wired from this module's `tag_ids` output.

# Keystone: the tag category. Child tags reference it by id, so it is created first.
resource "vsphere_tag_category" "this" {
 name = var.category_name
 cardinality = var.cardinality # immutable — changing requires destroy/recreate
 associable_types = var.associable_types # additive-only — adding a type is in-place; removing one is rejected by vCenter
 description = var.category_description
}

# Child tags. Keyed by tag name via for_each so adding/removing one never
# re-indexes the others. No nested blocks exist on this resource (verified against
# schema.json, provider 2.16.1), so no dynamic blocks are required.
resource "vsphere_tag" "this" {
 for_each = var.tags

 name = each.key
 category_id = vsphere_tag_category.this.id # implicit dependency — category before tags
 description = each.value.description
}
