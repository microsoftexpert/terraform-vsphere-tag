# Example — tf_mod_vsphere_tag
#
# Plan-only workflow. NEVER run `terraform apply` from a module example — a human
# reviews the plan and applies against vCenter:
# terraform init -backend=false
# terraform validate
# terraform fmt -check
#
# Tagging requires vCenter Server (it is not supported on direct ESXi connections).

terraform {
 required_version = ">= 1.12.0"

 required_providers {
 vsphere = {
 source = "vmware/vsphere"
 version = "~> 2.0"
 }
 }
}

# The provider is configured by the CALLER (never inside the module).
# Credentials are supplied out of band via environment variables:
# VSPHERE_SERVER, VSPHERE_USER, VSPHERE_PASSWORD
# allow_unverified_ssl is a provider-level trust decision — acceptable for a lab with
# self-signed certificates (VSPHERE_ALLOW_UNVERIFIED_SSL=true) but it MUST be false in
# production. No credentials are ever hardcoded in examples.
provider "vsphere" {}

# Example 1 — SINGLE-cardinality "environment" category.
# An object may hold at most one environment tag at a time.
module "environment_tags" {
 source = "git::https://github.com/microsoftexpert/terraform-vsphere-tag?ref=v1.0.0"

 category_name = "environment"
 cardinality = "SINGLE"
 category_description = "Lifecycle environment classification — managed by Terraform."
 associable_types = [
 "VirtualMachine",
 "ResourcePool",
 "Folder",
 ]

 tags = {
 "production" = { description = "Production, member-facing workloads." }
 "staging" = { description = "Pre-production validation workloads." }
 "development" = { description = "Development and test workloads." }
 }
}

# Example 2 — MULTIPLE-cardinality "compliance" category.
# An object may carry several compliance tags simultaneously.
module "compliance_tags" {
 source = "git::https://github.com/microsoftexpert/terraform-vsphere-tag?ref=v1.0.0"

 category_name = "compliance"
 cardinality = "MULTIPLE"
 associable_types = [
 "VirtualMachine",
 "Datastore",
 ]

 tags = {
 "npi" = { description = "Stores or processes nonpublic personal information." }
 "pci" = { description = "In scope for PCI-DSS controls." }
 "internal" = {} # description is optional
 }
}

# Consuming the outputs. A taggable sibling module wires tag_ids into its `tags` list:
# module "app_vm" {
# source = "git::https://github.com/microsoftexpert/terraform-vsphere-virtual-machine?ref=v1.0.0"
# tags = [
# module.environment_tags.tag_ids["production"],
# module.compliance_tags.tag_ids["npi"],
# ]
# }

output "environment_category_id" {
 description = "URN of the environment tag category."
 value = module.environment_tags.category_id
}

output "environment_tag_ids" {
 description = "Map of environment tag name => URN."
 value = module.environment_tags.tag_ids
}
