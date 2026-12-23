################################################################################
# Cluster
################################################################################

variable "cluster_name" {
  description = "Name of the cluster."
  type        = string
  nullable    = false
}

variable "location" {
  description = "Azure region."
  type        = string
  nullable    = false
}

variable "resource_group_name" {
  description = "Resource group of the cluster."
  type        = string
  nullable    = false
}

variable "prefix" {
  description = "DNS prefix of the cluster."
  type        = string
  default     = ""
}

variable "node_resource_group" {
  description = "Name of the resource group AKS creates for the nodes. Null lets AKS name it `MC_<resource group>_<cluster>_<location>`. A later change, also from null, replaces the cluster."
  type        = string
  default     = null
}

variable "sku_tier" {
  description = "Free, Standard or Premium."
  type        = string
  default     = "Free"
}

variable "private_cluster_enabled" {
  description = "Gives the API server a private address only."
  type        = bool
  default     = false
  nullable    = false
}

variable "tags" {
  description = "Tags on the cluster and its default node pool."
  type        = map(string)
  default     = {}
}

################################################################################
# Kubernetes version and upgrades
################################################################################

variable "kubernetes_version" {
  description = "Control plane version. Its format depends on `automatic_channel_upgrade`; see the README."
  type        = string
  default     = null
}

variable "orchestrator_version" {
  description = "Default node pool version. Its format depends on `automatic_channel_upgrade`; see the README."
  type        = string
  default     = null
}

variable "automatic_channel_upgrade" {
  description = "Cluster upgrade channel: patch, stable, rapid, node-image, or null for none."
  type        = string
  default     = null

  validation {
    condition = var.automatic_channel_upgrade == null ? true : contains([
      "patch", "stable", "rapid", "node-image"
    ], var.automatic_channel_upgrade)
    error_message = "`automatic_channel_upgrade`'s possible values are `patch`, `stable`, `rapid` or `node-image`."
  }
  validation {
    condition = var.automatic_channel_upgrade == null ? true : (
      (var.automatic_channel_upgrade == "patch" && can(regex("^[0-9]+\\.[0-9]+$", var.kubernetes_version)) && (can(regex("^[0-9]+\\.[0-9]+$", var.orchestrator_version)) || var.orchestrator_version == null)) ||
      (contains(["rapid", "stable", "node-image"], var.automatic_channel_upgrade) && var.kubernetes_version == null && var.orchestrator_version == null)
    )
    error_message = "With `patch`, give `kubernetes_version` and `orchestrator_version` as major.minor only. With `stable`, `rapid` or `node-image`, leave both null."
  }
}

variable "node_os_channel_upgrade" {
  description = "How AKS updates the node OS: `NodeImage`, `SecurityPatch`, `Unmanaged` or `None`. Null sends `NodeImage`, the AKS default."
  type        = string
  default     = null

  validation {
    condition     = var.node_os_channel_upgrade == null ? true : contains(["NodeImage", "SecurityPatch", "Unmanaged", "None"], var.node_os_channel_upgrade)
    error_message = "`node_os_channel_upgrade` must be `NodeImage`, `SecurityPatch`, `Unmanaged` or `None`."
  }
}

variable "upgrade_override" {
  description = "Upgrade override settings. Azure keeps the block once it has been set."
  type = object({
    force_upgrade_enabled = bool
    effective_until       = optional(string)
  })
  default = null
}

variable "maintenance_window_auto_upgrade" {
  description = "Maintenance window for cluster auto-upgrades. Null removes it."
  type = object({
    day_of_month = optional(number)
    day_of_week  = optional(string)
    duration     = number
    frequency    = string
    interval     = number
    start_date   = optional(string)
    start_time   = string
    utc_offset   = optional(string)
    week_index   = optional(string)
    not_allowed = optional(set(object({
      end   = string
      start = string
    })))
  })
  default = null

  validation {
    condition     = var.maintenance_window_auto_upgrade == null ? true : contains(["Daily", "Weekly", "AbsoluteMonthly", "RelativeMonthly"], var.maintenance_window_auto_upgrade.frequency)
    error_message = "`frequency` must be `Daily`, `Weekly`, `AbsoluteMonthly` or `RelativeMonthly`."
  }
}

variable "maintenance_window_node_os" {
  description = "Maintenance window for node image upgrades. Null removes it."
  type = object({
    day_of_month = optional(number)
    day_of_week  = optional(string)
    duration     = number
    frequency    = string
    interval     = number
    start_date   = optional(string)
    start_time   = string
    utc_offset   = optional(string)
    week_index   = optional(string)
    not_allowed = optional(set(object({
      end   = string
      start = string
    })))
  })
  default = null

  validation {
    condition     = var.maintenance_window_node_os == null ? true : contains(["Daily", "Weekly", "AbsoluteMonthly", "RelativeMonthly"], var.maintenance_window_node_os.frequency)
    error_message = "`frequency` must be `Daily`, `Weekly`, `AbsoluteMonthly` or `RelativeMonthly`."
  }
}

################################################################################
# Default node pool
################################################################################

variable "agents_pool_name" {
  description = "Name of the default node pool."
  type        = string
  default     = "nodepool"
  nullable    = false
}

variable "agents_size" {
  description = "VM size of the default node pool."
  type        = string
  default     = "Standard_D2s_v3"
}

variable "agents_count" {
  description = "Node count of the default node pool."
  type        = number
  default     = 2
}

variable "agents_availability_zones" {
  description = "Availability zones of the default node pool."
  type        = list(string)
  default     = null
}

variable "agents_max_pods" {
  description = "Max pods per node in the default node pool. Null takes the AKS default."
  type        = number
  default     = null
}

variable "agents_pool_max_surge" {
  description = "Surge during upgrades of the default node pool, as a count or a percentage."
  type        = string
  default     = "10%"
}

variable "agents_type" {
  description = "Default node pool type: VirtualMachineScaleSets or AvailabilitySet."
  type        = string
  default     = "VirtualMachineScaleSets"
}

variable "only_critical_addons_enabled" {
  description = "Taints the default node pool with CriticalAddonsOnly=true:NoSchedule."
  type        = bool
  default     = null
}

variable "os_disk_size_gb" {
  description = "OS disk size of the default node pool, in GB."
  type        = number
  default     = 50
}

variable "os_sku" {
  description = "Node OS of the default node pool. Null takes the AKS default."
  type        = string
  default     = null
}

variable "node_public_ip_enabled" {
  description = "Gives each default pool node a public IP."
  type        = bool
  default     = false
}

variable "vnet_subnet" {
  description = "Subnet of the default node pool."
  type = object({
    id = string
  })
  default = null
}

variable "admin_username" {
  description = "Admin user on the nodes. Null creates no Linux profile and no SSH key."
  type        = string
  default     = null
}

################################################################################
# Network
################################################################################

variable "network_plugin" {
  description = "Network plugin: azure, kubenet or none."
  type        = string
  default     = "kubenet"
  nullable    = false
}

variable "network_plugin_mode" {
  description = "Network plugin mode; overlay is the only value AKS accepts."
  type        = string
  default     = null
}

variable "network_policy" {
  description = "Network policy engine: `azure`, `calico`, `cilium` or `none`. Null lets AKS choose."
  type        = string
  default     = null
}

variable "ebpf_data_plane" {
  description = "eBPF data plane; cilium is the only value AKS accepts."
  type        = string
  default     = null
}

variable "net_profile_dns_service_ip" {
  description = "Cluster DNS service IP, inside `net_profile_service_cidr`."
  type        = string
  default     = null
}

variable "net_profile_outbound_type" {
  description = "Egress type: loadBalancer, userDefinedRouting, managedNATGateway or userAssignedNATGateway."
  type        = string
  default     = "loadBalancer"
}

variable "net_profile_pod_cidr" {
  description = "Pod CIDR."
  type        = string
  default     = null
}

variable "net_profile_service_cidr" {
  description = "Service CIDR."
  type        = string
  default     = null
}

################################################################################
# Identity and access
################################################################################

variable "role_based_access_control_enabled" {
  description = "Turns on Kubernetes RBAC with Entra integration."
  type        = bool
  default     = false
  nullable    = false
}

variable "rbac_aad_azure_rbac_enabled" {
  description = "Turns on Azure RBAC for Kubernetes authorization."
  type        = bool
  default     = null
}

variable "rbac_aad_admin_group_object_ids" {
  description = "Entra groups with cluster admin."
  type        = list(string)
  default     = null
}

variable "oidc_issuer_enabled" {
  description = "Turns on the OIDC issuer that Workload Identity needs."
  type        = bool
  default     = false
}

variable "workload_identity_enabled" {
  description = "Turns on Workload Identity. Needs `oidc_issuer_enabled`."
  type        = bool
  default     = false

  validation {
    condition     = var.workload_identity_enabled != true || var.oidc_issuer_enabled == true
    error_message = "`workload_identity_enabled` needs `oidc_issuer_enabled = true`."
  }
}

################################################################################
# Add-ons
################################################################################

variable "log_analytics_workspace_enabled" {
  description = "Turns on the Container Insights agent (`oms_agent`)."
  type        = bool
  default     = false
  nullable    = false

  validation {
    condition     = !var.log_analytics_workspace_enabled || var.log_analytics_workspace != null
    error_message = "`log_analytics_workspace` must be set when `log_analytics_workspace_enabled` is true; this module does not create a workspace."
  }
}

variable "log_analytics_workspace" {
  description = "Existing workspace Container Insights writes to. Required when `log_analytics_workspace_enabled` is true."
  type = object({
    id   = string
    name = optional(string)
  })
  default = null
}

variable "workload_autoscaler_profile" {
  description = "Managed KEDA and VPA add-ons."
  type = object({
    keda_enabled                    = optional(bool, false)
    vertical_pod_autoscaler_enabled = optional(bool, false)
  })
  default = null
}

variable "node_provisioning_profile" {
  description = "Node auto-provisioning (managed Karpenter). Null leaves it off."
  type = object({
    mode               = optional(string)
    default_node_pools = optional(string)
  })
  default = null
}

################################################################################
# Role assignments
################################################################################

variable "attached_acr_id_map" {
  description = "Container registries the kubelet identity may pull from: any key to the registry's ID."
  type        = map(string)
  default     = {}
  nullable    = false
}

variable "network_contributor_role_assigned_subnet_ids" {
  description = "Subnets the cluster identity gets Network Contributor on: any key to the subnet's ID."
  type        = map(string)
  default     = {}
  nullable    = false
}
