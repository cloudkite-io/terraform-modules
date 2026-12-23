# Azure Kubernetes Service (AKS)

<!-- markdownlint-disable MD013 MD033 MD034 MD051 -->

Terraform module that creates an AKS cluster. It is a thin wrapper around Microsoft's
[AVM managed cluster module](https://registry.terraform.io/modules/Azure/avm-res-containerservice-managedcluster/azurerm),
pinned to one release, with a smaller set of inputs.

Besides the cluster it creates:

- an SSH key for the nodes, when `admin_username` is set;
- `AcrPull` on each registry in `attached_acr_id_map`;
- `Network Contributor` on each subnet in `network_contributor_role_assigned_subnet_ids`.

## Usage

```hcl
module "aks" {
  source = "git::https://github.com/cloudkite-io/terraform-modules.git//modules/azure/aks?ref=v0.6.0"

  cluster_name        = "example"
  location            = "eastus"
  resource_group_name = "example-rg"
  prefix              = "example"

  agents_pool_name          = "system"
  agents_size               = "Standard_D4as_v5"
  agents_count              = 3
  agents_availability_zones = ["1", "2", "3"]
  vnet_subnet               = { id = azurerm_subnet.aks.id }

  network_plugin             = "azure"
  network_plugin_mode        = "overlay"
  ebpf_data_plane            = "cilium"
  net_profile_pod_cidr       = "10.244.0.0/16"
  net_profile_service_cidr   = "10.0.0.0/16"
  net_profile_dns_service_ip = "10.0.0.10"

  oidc_issuer_enabled               = true
  workload_identity_enabled         = true
  role_based_access_control_enabled = true
  rbac_aad_azure_rbac_enabled       = true
  rbac_aad_admin_group_object_ids   = [var.admins_group_object_id]

  automatic_channel_upgrade = "patch"
  kubernetes_version        = "1.36"
  orchestrator_version      = "1.36"

  attached_acr_id_map = {
    registry = azurerm_container_registry.this.id
  }
  network_contributor_role_assigned_subnet_ids = {
    aks = azurerm_subnet.aks.id
  }
}
```

### More node pools

The module manages the default node pool only. Add others next to it:

```hcl
resource "azurerm_kubernetes_cluster_node_pool" "apps" {
  name                  = "apps"
  kubernetes_cluster_id = module.aks.aks_id
  vm_size               = "Standard_D4as_v5"
  node_count            = 2
  vnet_subnet_id        = azurerm_subnet.aks.id
}
```

## The AVM module underneath

- **It is pinned to a commit**, v0.11.0. AVM is below 1.0 and changes its inputs between
  releases; the wrapper takes those changes in one place.
- **The cluster is an `azapi_resource`.** The caller needs the `Azure/azapi` (2.12 or later
  2.x) and `hashicorp/random` providers, and Terraform 1.11 or later.
- **It reads the user and admin kubeconfig into state.**
- **Its telemetry is off.**
- **Input names follow `Azure/aks/azurerm`**, the module AVM replaced (MIT, see
  `UPSTREAM_LICENSE`).

## Fixed settings

The wrapper has no input for these:

- a system-assigned identity;
- a default node pool of fixed size, on managed disks, with no autoscaling;
- the run command and local accounts left on;
- a standard load balancer;
- managed identity authentication for Container Insights;
- no image cleaner, Defender, Azure Policy, Key Vault secrets provider or application gateway
  ingress.

## Kubernetes version

AVM leaves the version out of the cluster's own changes and sends `kubernetes_version` with a
separate update, so an upgrade AKS makes on its own is not undone by the next plan.

Take a cluster on the `patch` channel with `kubernetes_version = "1.36"`. AKS moves it through
the 1.36 patch releases and plans stay empty. Sending `1.36` to a cluster on 1.36.6
[does not start an upgrade](https://learn.microsoft.com/azure/templates/microsoft.containerservice/managedclusters#property-values).
Setting `"1.37"` plans a change on that update and on the default pool's.

What `kubernetes_version` and `orchestrator_version` may hold depends on
`automatic_channel_upgrade`, and a validation on that input enforces it:

| Channel | Versions |
| ------- | -------- |
| none | any version |
| `patch` | major.minor only, such as `1.36` |
| `stable`, `rapid`, `node-image` | null |

## Good to know

- **`node_resource_group` is set once.** AVM replaces the cluster when it changes, also from
  null to a name. Choose a name when the cluster is created, or leave it null for good.
- **The default node pool is updated in place.** AKS does not change a pool's VM size, zones,
  OS disk size or pod limit in place, so a new `agents_size` plans as an update and fails at
  apply.
- **`node_os_channel_upgrade` left null sends `NodeImage`**, the AKS default.
- **`oidc_issuer_url`, `node_resource_group` and the two identities are read with a data
  source**, because AVM's outputs are unknown whenever the cluster has a pending change. The
  data source is read before the apply, so `oidc_issuer_url` stays empty until the apply after
  the one that turns `oidc_issuer_enabled` on.

## Releases

The module is released with the repository's tags. This table lists the tags that changed it.

| Tag | Change |
| --- | ------ |
| v0.6.0 | First release: wraps AVM v0.11.0. |

<!-- BEGINNING OF PRE-COMMIT-TERRAFORM DOCS HOOK -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >=1.11.0 |
| <a name="requirement_azurerm"></a> [azurerm](#requirement\_azurerm) | >= 4.48.0 |
| <a name="requirement_tls"></a> [tls](#requirement\_tls) | >= 3.1 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_azurerm"></a> [azurerm](#provider\_azurerm) | >= 4.48.0 |
| <a name="provider_tls"></a> [tls](#provider\_tls) | >= 3.1 |

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| <a name="module_cluster"></a> [cluster](#module\_cluster) | git::https://github.com/Azure/terraform-azurerm-avm-res-containerservice-managedcluster.git | 8b969e9ed72f58b7855ee86c5a695532b8c07c0d |

## Resources

| Name | Type |
| ---- | ---- |
| [azurerm_role_assignment.acr](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |
| [azurerm_role_assignment.network_contributor_on_subnet](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |
| [tls_private_key.ssh](https://registry.terraform.io/providers/hashicorp/tls/latest/docs/resources/private_key) | resource |
| [azurerm_client_config.current](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/client_config) | data source |
| [azurerm_kubernetes_cluster.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/kubernetes_cluster) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_admin_username"></a> [admin\_username](#input\_admin\_username) | Admin user on the nodes. Null creates no Linux profile and no SSH key. | `string` | `null` | no |
| <a name="input_agents_availability_zones"></a> [agents\_availability\_zones](#input\_agents\_availability\_zones) | Availability zones of the default node pool. | `list(string)` | `null` | no |
| <a name="input_agents_count"></a> [agents\_count](#input\_agents\_count) | Node count of the default node pool. | `number` | `2` | no |
| <a name="input_agents_max_pods"></a> [agents\_max\_pods](#input\_agents\_max\_pods) | Max pods per node in the default node pool. Null takes the AKS default. | `number` | `null` | no |
| <a name="input_agents_pool_max_surge"></a> [agents\_pool\_max\_surge](#input\_agents\_pool\_max\_surge) | Surge during upgrades of the default node pool, as a count or a percentage. | `string` | `"10%"` | no |
| <a name="input_agents_pool_name"></a> [agents\_pool\_name](#input\_agents\_pool\_name) | Name of the default node pool. | `string` | `"nodepool"` | no |
| <a name="input_agents_size"></a> [agents\_size](#input\_agents\_size) | VM size of the default node pool. | `string` | `"Standard_D2s_v3"` | no |
| <a name="input_agents_type"></a> [agents\_type](#input\_agents\_type) | Default node pool type: VirtualMachineScaleSets or AvailabilitySet. | `string` | `"VirtualMachineScaleSets"` | no |
| <a name="input_attached_acr_id_map"></a> [attached\_acr\_id\_map](#input\_attached\_acr\_id\_map) | Container registries the kubelet identity may pull from: any key to the registry's ID. | `map(string)` | `{}` | no |
| <a name="input_automatic_channel_upgrade"></a> [automatic\_channel\_upgrade](#input\_automatic\_channel\_upgrade) | Cluster upgrade channel: patch, stable, rapid, node-image, or null for none. | `string` | `null` | no |
| <a name="input_cluster_name"></a> [cluster\_name](#input\_cluster\_name) | Name of the cluster. | `string` | n/a | yes |
| <a name="input_ebpf_data_plane"></a> [ebpf\_data\_plane](#input\_ebpf\_data\_plane) | eBPF data plane; cilium is the only value AKS accepts. | `string` | `null` | no |
| <a name="input_kubernetes_version"></a> [kubernetes\_version](#input\_kubernetes\_version) | Control plane version. Its format depends on `automatic_channel_upgrade`; see the README. | `string` | `null` | no |
| <a name="input_location"></a> [location](#input\_location) | Azure region. | `string` | n/a | yes |
| <a name="input_log_analytics_workspace"></a> [log\_analytics\_workspace](#input\_log\_analytics\_workspace) | Existing workspace Container Insights writes to. Required when `log_analytics_workspace_enabled` is true. | <pre>object({<br/>    id   = string<br/>    name = optional(string)<br/>  })</pre> | `null` | no |
| <a name="input_log_analytics_workspace_enabled"></a> [log\_analytics\_workspace\_enabled](#input\_log\_analytics\_workspace\_enabled) | Turns on the Container Insights agent (`oms_agent`). | `bool` | `false` | no |
| <a name="input_maintenance_window_auto_upgrade"></a> [maintenance\_window\_auto\_upgrade](#input\_maintenance\_window\_auto\_upgrade) | Maintenance window for cluster auto-upgrades. Null removes it. | <pre>object({<br/>    day_of_month = optional(number)<br/>    day_of_week  = optional(string)<br/>    duration     = number<br/>    frequency    = string<br/>    interval     = number<br/>    start_date   = optional(string)<br/>    start_time   = string<br/>    utc_offset   = optional(string)<br/>    week_index   = optional(string)<br/>    not_allowed = optional(set(object({<br/>      end   = string<br/>      start = string<br/>    })))<br/>  })</pre> | `null` | no |
| <a name="input_maintenance_window_node_os"></a> [maintenance\_window\_node\_os](#input\_maintenance\_window\_node\_os) | Maintenance window for node image upgrades. Null removes it. | <pre>object({<br/>    day_of_month = optional(number)<br/>    day_of_week  = optional(string)<br/>    duration     = number<br/>    frequency    = string<br/>    interval     = number<br/>    start_date   = optional(string)<br/>    start_time   = string<br/>    utc_offset   = optional(string)<br/>    week_index   = optional(string)<br/>    not_allowed = optional(set(object({<br/>      end   = string<br/>      start = string<br/>    })))<br/>  })</pre> | `null` | no |
| <a name="input_net_profile_dns_service_ip"></a> [net\_profile\_dns\_service\_ip](#input\_net\_profile\_dns\_service\_ip) | Cluster DNS service IP, inside `net_profile_service_cidr`. | `string` | `null` | no |
| <a name="input_net_profile_outbound_type"></a> [net\_profile\_outbound\_type](#input\_net\_profile\_outbound\_type) | Egress type: loadBalancer, userDefinedRouting, managedNATGateway or userAssignedNATGateway. | `string` | `"loadBalancer"` | no |
| <a name="input_net_profile_pod_cidr"></a> [net\_profile\_pod\_cidr](#input\_net\_profile\_pod\_cidr) | Pod CIDR. | `string` | `null` | no |
| <a name="input_net_profile_service_cidr"></a> [net\_profile\_service\_cidr](#input\_net\_profile\_service\_cidr) | Service CIDR. | `string` | `null` | no |
| <a name="input_network_contributor_role_assigned_subnet_ids"></a> [network\_contributor\_role\_assigned\_subnet\_ids](#input\_network\_contributor\_role\_assigned\_subnet\_ids) | Subnets the cluster identity gets Network Contributor on: any key to the subnet's ID. | `map(string)` | `{}` | no |
| <a name="input_network_plugin"></a> [network\_plugin](#input\_network\_plugin) | Network plugin: azure, kubenet or none. | `string` | `"kubenet"` | no |
| <a name="input_network_plugin_mode"></a> [network\_plugin\_mode](#input\_network\_plugin\_mode) | Network plugin mode; overlay is the only value AKS accepts. | `string` | `null` | no |
| <a name="input_network_policy"></a> [network\_policy](#input\_network\_policy) | Network policy engine: `azure`, `calico`, `cilium` or `none`. Null lets AKS choose. | `string` | `null` | no |
| <a name="input_node_os_channel_upgrade"></a> [node\_os\_channel\_upgrade](#input\_node\_os\_channel\_upgrade) | How AKS updates the node OS: `NodeImage`, `SecurityPatch`, `Unmanaged` or `None`. Null sends `NodeImage`, the AKS default. | `string` | `null` | no |
| <a name="input_node_provisioning_profile"></a> [node\_provisioning\_profile](#input\_node\_provisioning\_profile) | Node auto-provisioning (managed Karpenter). Null leaves it off. | <pre>object({<br/>    mode               = optional(string)<br/>    default_node_pools = optional(string)<br/>  })</pre> | `null` | no |
| <a name="input_node_public_ip_enabled"></a> [node\_public\_ip\_enabled](#input\_node\_public\_ip\_enabled) | Gives each default pool node a public IP. | `bool` | `false` | no |
| <a name="input_node_resource_group"></a> [node\_resource\_group](#input\_node\_resource\_group) | Name of the resource group AKS creates for the nodes. Null lets AKS name it `MC_<resource group>_<cluster>_<location>`. A later change, also from null, replaces the cluster. | `string` | `null` | no |
| <a name="input_oidc_issuer_enabled"></a> [oidc\_issuer\_enabled](#input\_oidc\_issuer\_enabled) | Turns on the OIDC issuer that Workload Identity needs. | `bool` | `false` | no |
| <a name="input_only_critical_addons_enabled"></a> [only\_critical\_addons\_enabled](#input\_only\_critical\_addons\_enabled) | Taints the default node pool with CriticalAddonsOnly=true:NoSchedule. | `bool` | `null` | no |
| <a name="input_orchestrator_version"></a> [orchestrator\_version](#input\_orchestrator\_version) | Default node pool version. Its format depends on `automatic_channel_upgrade`; see the README. | `string` | `null` | no |
| <a name="input_os_disk_size_gb"></a> [os\_disk\_size\_gb](#input\_os\_disk\_size\_gb) | OS disk size of the default node pool, in GB. | `number` | `50` | no |
| <a name="input_os_sku"></a> [os\_sku](#input\_os\_sku) | Node OS of the default node pool. Null takes the AKS default. | `string` | `null` | no |
| <a name="input_prefix"></a> [prefix](#input\_prefix) | DNS prefix of the cluster. | `string` | `""` | no |
| <a name="input_private_cluster_enabled"></a> [private\_cluster\_enabled](#input\_private\_cluster\_enabled) | Gives the API server a private address only. | `bool` | `false` | no |
| <a name="input_rbac_aad_admin_group_object_ids"></a> [rbac\_aad\_admin\_group\_object\_ids](#input\_rbac\_aad\_admin\_group\_object\_ids) | Entra groups with cluster admin. | `list(string)` | `null` | no |
| <a name="input_rbac_aad_azure_rbac_enabled"></a> [rbac\_aad\_azure\_rbac\_enabled](#input\_rbac\_aad\_azure\_rbac\_enabled) | Turns on Azure RBAC for Kubernetes authorization. | `bool` | `null` | no |
| <a name="input_resource_group_name"></a> [resource\_group\_name](#input\_resource\_group\_name) | Resource group of the cluster. | `string` | n/a | yes |
| <a name="input_role_based_access_control_enabled"></a> [role\_based\_access\_control\_enabled](#input\_role\_based\_access\_control\_enabled) | Turns on Kubernetes RBAC with Entra integration. | `bool` | `false` | no |
| <a name="input_sku_tier"></a> [sku\_tier](#input\_sku\_tier) | Free, Standard or Premium. | `string` | `"Free"` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags on the cluster and its default node pool. | `map(string)` | `{}` | no |
| <a name="input_upgrade_override"></a> [upgrade\_override](#input\_upgrade\_override) | Upgrade override settings. Azure keeps the block once it has been set. | <pre>object({<br/>    force_upgrade_enabled = bool<br/>    effective_until       = optional(string)<br/>  })</pre> | `null` | no |
| <a name="input_vnet_subnet"></a> [vnet\_subnet](#input\_vnet\_subnet) | Subnet of the default node pool. | <pre>object({<br/>    id = string<br/>  })</pre> | `null` | no |
| <a name="input_workload_autoscaler_profile"></a> [workload\_autoscaler\_profile](#input\_workload\_autoscaler\_profile) | Managed KEDA and VPA add-ons. | <pre>object({<br/>    keda_enabled                    = optional(bool, false)<br/>    vertical_pod_autoscaler_enabled = optional(bool, false)<br/>  })</pre> | `null` | no |
| <a name="input_workload_identity_enabled"></a> [workload\_identity\_enabled](#input\_workload\_identity\_enabled) | Turns on Workload Identity. Needs `oidc_issuer_enabled`. | `bool` | `false` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_aks_id"></a> [aks\_id](#output\_aks\_id) | The cluster's resource ID. |
| <a name="output_generated_cluster_public_ssh_key"></a> [generated\_cluster\_public\_ssh\_key](#output\_generated\_cluster\_public\_ssh\_key) | Public half of the SSH key generated for the nodes. Null when `admin_username` is null. |
| <a name="output_node_resource_group"></a> [node\_resource\_group](#output\_node\_resource\_group) | The resource group AKS creates for the cluster's nodes. |
| <a name="output_oidc_issuer_url"></a> [oidc\_issuer\_url](#output\_oidc\_issuer\_url) | The cluster's OIDC issuer URL. |
<!-- END OF PRE-COMMIT-TERRAFORM DOCS HOOK -->
