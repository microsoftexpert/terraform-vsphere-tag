# SCOPE.md — terraform-vsphere-tag

## Design intent
Creates a vCenter **tag category** and its **child tags** as one standalone unit. The category
is the keystone (`this`); the tags are `for_each` children keyed by display name, each referencing
the category by id so Terraform always orders the category before its tags. `cardinality` and
`associable_types` are **required** (no universally-safe default) and the provider treats them as
immutable / additive-only, making the category contract explicit. This is a **foundation** module:
it consumes no pre-existing MOIDs and sits at the root of the dependency graph. It creates the
category and tags only — *attaching* a tag to an inventory object is the job of each taggable
resource, which wires this module's `tag_ids` output into its own `tags` list.

## In scope
| Resource | Terraform type | Cardinality |
|---|---|---|
| Tag category (keystone) | `vsphere_tag_category` | one (`this`) |
| Child tags | `vsphere_tag` | `for_each` over `var.tags` (keyed by tag name) |

## Out of scope / consumed by ID
| Object | Source | Input variable |
|---|---|---|
| *(none)* | — | — |

> **This module consumes no pre-existing MOIDs.** Unlike most vSphere modules, a tag category is
> a global vCenter Inventory Service object — it is not scoped to a datacenter, datastore, or any
> other parent, so there is no `*_id` input to resolve. `associable_types` are object **type
> names** (strings), not MOIDs. *Attaching* tags to objects (which does consume MOIDs) is out of
> scope — that is the consuming module's responsibility.

## 🔑 Required vCenter Privileges
Minimum starting set for the integration account (validate via vCenter **Check Privileges**; this
is the floor, not necessarily complete). Do not use the built-in Administrator account.
- `InventoryService.Tagging.CreateCategory` — create the tag category (keystone)
- `InventoryService.Tagging.CreateTag` — create the child tags (`for_each` over `var.tags`)
- `InventoryService.Tagging.EditCategory` — edit the category description and **add** associable types in place
- `InventoryService.Tagging.EditTag` — edit a tag's description
- `InventoryService.Tagging.DeleteCategory` — destroy the category (cardinality change forces recreate; `terraform destroy`)
- `InventoryService.Tagging.DeleteTag` — remove a tag (a key dropped from `var.tags`; `terraform destroy`)

> Tags are **global** Inventory Service objects, so grant these at the **vCenter root**.
> `InventoryService.Tagging.AttachTag` (assign/unassign) is **not** required here — attaching a
> tag to an object is the consuming module's privilege, not this module's.

## vSphere Prerequisites
- vCenter Server 7.0 or later (provider `~> 2.0`, validated against v2.16.1)
- **Tagging requires vCenter Server — not supported on direct ESXi host connections.** `VSPHERE_SERVER` must point at vCenter
- License: any edition — tagging is a core vCenter capability with no special licensing requirement
- The category name must be unique within vCenter; each tag name must be unique within its category

## Emits
| Output | Description | Consumed by |
|---|---|---|
| `id` | Tag category URN (e.g. `urn:vmomi:InventoryServiceCategory:...`) — keystone identifier | cross-references |
| `name` | Tag category display name | logging, audit |
| `category_id` | Alias of `id`, under the name sibling modules consume | tag-based `vsphere_vm_storage_policy` rule sets that reference a category |
| `tag_ids` | Map of tag name → tag URN (empty when `var.tags = {}`) | the `tags` list of any taggable module: `tags = [module.terraform-vsphere-tag.tag_ids["production"]]` |

## Provider gotchas
- `cardinality` is **immutable** — changing it (`SINGLE` ↔ `MULTIPLE`) forces destroy/recreate of the category **and every tag in it** (tags reference the category by id).
- `associable_types` is **additive-only** — adding a type is in place, but **removing** a type is rejected by vCenter and errors on the next apply. Enumerate the full intended set up front.
- The `tags` map **key is the tag name** and the `for_each` identity — renaming a key is a destroy + create of that tag, not a rename; objects tagged with the old tag lose it.
- `id` / `category_id` are **URNs** (`urn:vmomi:InventoryServiceCategory:...`), not classic numeric MOIDs — but they are the cross-reference identifier other modules consume.
- **No universal tail** — `vsphere_tag_category` and `vsphere_tag` are not themselves taggable objects, so neither `tags` nor `custom_attributes` is exposed (verified against schema.json, v2.16.1).
- Tagging requires vCenter Server; it fails on direct ESXi connections.
- No `terraform apply` is performed by this module — plan-only; a human reviews and applies.
