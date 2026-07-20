# terraform-vsphere-tag

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.12-7B42BC)
![vSphere](https://img.shields.io/badge/vmware%2Fvsphere-~%3E2.0-607078)
![Module](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Type](https://img.shields.io/badge/type-standalone-0969DA)
![Resources](https://img.shields.io/badge/resources-2-2E7D32)

A standalone module that creates a **tag category** (the keystone) and its **child tags** as a
single unit, for the **`vmware/vsphere`** provider (`~> 2.0`). The tags it produces are consumed
by every taggable sibling module through that module's `tags` list — this is the one place the
tag vocabulary is defined.

---

## Overview

> **Why it matters:** Tags are how vCenter inventory gets classified — environment, compliance
> (e.g. PII / PCI scope), owner, cost-center. This module is the single source of those tag
> identifiers: it creates the category once and its tags as `for_each` children keyed by name,
> then emits `tag_ids` (name → URN) for every taggable module to wire into its `tags` list.
> Adding or removing one tag never re-indexes the survivors. `cardinality` and
> `associable_types` are **required** — there is no silently-safe default — and the provider
> treats them as immutable / additive-only, so the category's contract is explicit and stable.
> This module creates the category and tags only; *attaching* a tag to an object is each
> taggable resource's own job.

---

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules actively maintained and continually improving. Thank you for being part of the community!

---

## Family DAG — where this fits

> Render the source below via the Mermaid Chart MCP (validated `flowchart`). This module is
> highlighted in `#607078`. `terraform-vsphere-tag` is a **foundation root** — it consumes no
> pre-existing MOIDs and sits at the base of the graph; `tag_ids` flows **out** to the `tags`
> list of every taggable sibling, and `category_id` flows **out** to tag-based storage-policy
> rule sets.

```mermaid
graph LR
 root(["foundation root — consumes<br/>no pre-existing MOIDs"])
 tag["terraform-vsphere-tag"]
 vm["terraform-vsphere-virtual-machine<br/>(tags = [tag_ids[...]])"]
 other["any taggable sibling:<br/>folder / datacenter / resource_pool /<br/>compute_cluster / datastore / dvs...<br/>(tags = [tag_ids[...]])"]
 sp["terraform-vsphere-vm-storage-policy<br/>(tag-based rule set references category_id)"]

 root --> tag
 tag -->|tag_ids| vm
 tag -->|tag_ids| other
 tag -->|category_id| sp

 style tag fill:#607078,color:#fff,stroke:#333,stroke-width:2px
```

---

## Resource shape — what this builds

> Keystone node in `#00A1E0`; the `for_each` child in `#607078`. The edge label shows that each
> tag references the category through `category_id = vsphere_tag_category.this.id`, which is also
> what orders the tags after the category (no `depends_on`).

```mermaid
graph TD
 this["vsphere_tag_category.this<br/>(keystone — one category)"]
 tag["vsphere_tag.this<br/>for_each var.tags<br/>(keyed by tag name)"]

 this -->|category_id| tag

 style this fill:#00A1E0,color:#fff,stroke:#333,stroke-width:2px
 style tag fill:#607078,color:#fff
```

---

## 🔑 Required vCenter Privileges

Minimum starting set for the integration account (validate via vCenter **Check Privileges**;
this is the floor, not necessarily complete). Do **not** use the built-in Administrator account.

| Privilege | Reason |
|---|---|
| `InventoryService.Tagging.CreateCategory` | Create the tag category (the keystone). |
| `InventoryService.Tagging.CreateTag` | Create the child tags (`for_each` over `var.tags`). |
| `InventoryService.Tagging.EditCategory` | Edit the category description and **add** associable types in place. |
| `InventoryService.Tagging.EditTag` | Edit a tag's description. |
| `InventoryService.Tagging.DeleteCategory` | Destroy the category — e.g. a `cardinality` change forces recreate, or `terraform destroy`. |
| `InventoryService.Tagging.DeleteTag` | Remove a tag (a key dropped from `var.tags`, or `terraform destroy`). |

> **Scope:** tags are **global** vCenter Inventory Service objects (not datacenter-scoped), so
> grant these at the **vCenter root**. `InventoryService.Tagging.AttachTag` (assign/unassign) is
> **not** required here — attaching a tag to an inventory object is the consuming module's
> privilege, not this module's.

---

## vSphere Prerequisites

- **vCenter Server 7.0 or later** (provider `~> 2.0`, validated against v2.16.1).
- **Tagging requires vCenter Server — it is *not* supported on direct ESXi host connections.**
 `VSPHERE_SERVER` must point at vCenter, not an ESXi host.
- **License:** any edition — tagging is a core vCenter capability with no special licensing
 requirement.
- **Uniqueness:** the category name must be unique within vCenter; each tag name must be unique
 within its category.

---

## Quick Start

> Auth comes from the **caller's** provider block — prefer the `VSPHERE_SERVER` / `VSPHERE_USER`
> / `VSPHERE_PASSWORD` environment variables. Never put credentials in a module.

```hcl
provider "vsphere" {
  # Credentials supplied out of band via VSPHERE_SERVER / VSPHERE_USER / VSPHERE_PASSWORD.
  allow_unverified_ssl = false # production: validate the vCenter certificate
}

module "environment_tags" {
  source = "git::https://github.com/microsoftexpert/terraform-vsphere-tag?ref=v1.0.0"

  category_name        = "environment"
  cardinality          = "SINGLE" # an object may hold at most one environment tag
  category_description = "Lifecycle environment classification — managed by Terraform."

  associable_types = [
    "VirtualMachine",
    "ResourcePool",
    "Folder",
  ]

  tags = {
    "production"  = { description = "Production, member-facing workloads." }
    "staging"     = { description = "Pre-production validation workloads." }
    "development" = { description = "Development and test workloads." } # description optional
  }
}
```

Downstream, a taggable sibling module wires `tag_ids` into its own `tags` list:

```hcl
module "app_vm" {
  source = "git::https://github.com/microsoftexpert/terraform-vsphere-virtual-machine?ref=v1.0.0"
  #...
  tags = [module.environment_tags.tag_ids["production"]]
}
```

> See `examples/main.tf` for a second (`MULTIPLE`-cardinality compliance) category and full
> output wiring.

---

## Inputs

### Required

| Name | Type | Description |
|---|---|---|
| `category_name` | `string` | Tag category display name. Must be unique within vCenter Server. Validated non-empty. |
| `cardinality` | `string` | `SINGLE` (an object may hold at most one tag from this category) or `MULTIPLE` (many). **Immutable** — changing it forces destroy/recreate of the category *and every tag in it*. Required: there is no universally safe value. |
| `associable_types` | `set(string)` | The vCenter object types this category may be applied to (≥ 1). **Additive-only** — you may add a type in place, but removing one is rejected by vCenter. Validated against the supported type list (see below). |

<details>
<summary>Valid <code>associable_types</code> values (vSphere 8 / provider 2.16.1)</summary>

```
Folder ClusterComputeResource Datacenter
Datastore StoragePod DistributedVirtualPortgroup
DistributedVirtualSwitch VmwareDistributedVirtualSwitch HostSystem
com.vmware.content.Library com.vmware.content.library.Item HostNetwork
Network OpaqueNetwork ResourcePool
VirtualApp VirtualMachine
```

To allow a tag to apply to **every** object type, list all of the above.
</details>

### Optional

| Name | Type | Default | Description |
|---|---|---|---|
| `category_description` | `string` | `null` | Free-text description for the category. |
| `tags` | `map(object({...}))` | `{}` | Child tags to create, keyed by display name. Rendered with `for_each`. See schema below. |

<details>
<summary>Full <code>tags</code> <code>object</code> schema</summary>

```hcl
tags = map(object({
 description = optional(string, null) # optional free-text tag description
}))
# map KEY = the tag's display name (vsphere_tag.name; unique within the category)
# default = {} (a category with no tags yet — tags can be added later)

# Example:
tags = {
 "production" = { description = "Production workloads" } # description optional
 "staging" = {} # no description
}
```
</details>

---

## Outputs

| Output | Type | Description |
|---|---|---|
| `id` | `string` (URN) | Tag category URN (e.g. `urn:vmomi:InventoryServiceCategory:...`). Keystone identifier — **first output**. |
| `name` | `string` | The tag category's display name. |
| `category_id` | `string` (URN) | Alias of `id`, exposed under the name sibling modules consume (e.g. a tag-based `vm_storage_policy` rule that references this category). |
| `tag_ids` | `map(string)` | Map of tag name → tag URN. Wire into the `tags` list of any taggable module, e.g. `tags = [module.tf_mod_vsphere_tag.tag_ids["production"]]`. Empty map when `var.tags = {}`. |

> No output is sensitive — this module emits no secrets.

---

## Design Principles

One row per deliberate default / safe choice and its explicit opt-out.

| Setting | Safe / default posture | Explicit opt-out |
|---|---|---|
| `cardinality` | **Required** — no silent default. `SINGLE` is the more restrictive choice (≤ 1 tag per object). | Set `MULTIPLE` to allow many tags per object. |
| `associable_types` | **Required**, ≥ 1 — scope the category to only the object types you name (least privilege); no silent "applies to everything". | List all 17 types to allow every object kind. |
| `tags` | `{}` — the empty call creates the category only; tags are added deliberately. | Populate the map to create child tags. |
| `category_description` | `null` — no description unless one is set. | Provide a description string. |
| Universal tail (`tags` / `custom_attributes`) | **Intentionally absent** — tag categories and tags are not themselves taggable objects in the provider schema. | — |

> The empty-ish call yields a narrowly-scoped, deliberately-chosen category. Broadening its
> object scope or relaxing its cardinality requires explicit input.

---

## Runbook

> **No `terraform apply` is performed by this module — plan-only.** A human reviews the plan and
> runs `apply` against vCenter after review.

```powershell
# In the module directory
terraform init -backend=false
terraform validate
terraform fmt -check

# Clean up before committing (never commit.terraform/ or the lock file)
Remove-Item -Recurse -Force.terraform
Remove-Item -Force.terraform.lock.hcl -ErrorAction SilentlyContinue
```

- Pin the module source by tag (`?ref=v1.0.0`) — **never a branch**.
- Auth comes from the caller's `provider "vsphere"` block / environment variables.

---

## Troubleshooting

| Symptom | Cause / resolution |
|---|---|
| **Tag calls fail with `401 Unauthorized` or "operation not supported"** | The provider is pointed at a direct ESXi host. Tagging is a vCenter Inventory Service feature — `VSPHERE_SERVER` must point at **vCenter Server**, not an ESXi host. |
| **Plan wants to destroy and recreate the category and every tag in it** | `cardinality` is immutable; the provider forces a new resource when it changes, and the child tags reference the category by id, so they recreate too. Revert the cardinality change, or accept the full recreate and re-tag affected objects afterward. |
| **Apply errors when you remove a value from `associable_types`** | vCenter is additive-only for associable types — adding a type is in place, removing one is rejected. Re-add the removed type, or plan a deliberate destroy/recreate if the narrower scope is genuinely required. |
| **`category_name` collision — create fails because the name exists** | Category names must be unique within vCenter. Choose a different `category_name`, or adopt the existing category with `terraform import vsphere_tag_category.this "<category-name>"` before planning. |
| **Renaming a key in `tags` deletes the old tag and creates a new one** | The map key *is* the tag name and the `for_each` identity, so a key change is a destroy + create. Any objects tagged with the old tag lose it. Treat tag renames as deliberate and re-tag objects against the new tag. |
| **Editor flags "Unexpected attribute" on a valid argument** | The Terraform language server lost the provider schema (common after deleting `.terraform/`). Run `terraform init -backend=false` and reload the language server; `terraform validate` confirms the code is correct. |

---

## Related Docs

- `SCOPE.md` — the design contract for this module.
- VMware vSphere provider docs: `vsphere_tag_category`, `vsphere_tag` (resources); `vsphere_tag`,
 `vsphere_tag_category`, `vsphere_dynamic` (data sources, for consumers).
- VMware vSphere Tags & Attributes:
 <https://techdocs.broadcom.com/us/en/vmware-cis/vsphere/vsphere/8-0/vsphere-tags-and-attributes.html>

---

> *A tag is only as useful as it is consistent — define the category once, here, and let every
> workload borrow the same vocabulary.*
