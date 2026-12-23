################################################################################
# Cluster
################################################################################

data "azurerm_client_config" "current" {}

locals {
  maintenance_windows = {
    for name, window in {
      aksManagedAutoUpgradeSchedule   = var.maintenance_window_auto_upgrade
      aksManagedNodeOSUpgradeSchedule = var.maintenance_window_node_os
      } : name => {
      name = name
      maintenance_window = {
        duration_hours = window.duration
        # The API takes dates, so a timestamp is cut to its date. Sorted, so the list has one order.
        not_allowed_dates = window.not_allowed == null ? null : [
          for span in sort([for d in window.not_allowed : "${substr(d.start, 0, 10)}/${substr(d.end, 0, 10)}"]) :
          { start = split("/", span)[0], end = split("/", span)[1] }
        ]
        schedule = {
          absolute_monthly = window.frequency != "AbsoluteMonthly" ? null : {
            day_of_month    = window.day_of_month
            interval_months = window.interval
          }
          daily = window.frequency != "Daily" ? null : {
            interval_days = window.interval
          }
          relative_monthly = window.frequency != "RelativeMonthly" ? null : {
            day_of_week     = window.day_of_week
            interval_months = window.interval
            week_index      = window.week_index
          }
          weekly = window.frequency != "Weekly" ? null : {
            day_of_week    = window.day_of_week
            interval_weeks = window.interval
          }
        }
        start_date = window.start_date == null ? null : substr(window.start_date, 0, 10)
        start_time = window.start_time
        utc_offset = window.utc_offset
      }
    } if window != null
  }
  parent_id = "/subscriptions/${data.azurerm_client_config.current.subscription_id}/resourceGroups/${var.resource_group_name}"
}

resource "tls_private_key" "ssh" {
  count = var.admin_username == null ? 0 : 1

  algorithm = "RSA"
  rsa_bits  = 2048
}

module "cluster" {
  # v0.11.0
  source = "git::https://github.com/Azure/terraform-azurerm-avm-res-containerservice-managedcluster.git?ref=8b969e9ed72f58b7855ee86c5a695532b8c07c0d"

  name             = var.cluster_name
  location         = var.location
  parent_id        = local.parent_id
  enable_telemetry = false
  tags             = var.tags

  # The module's default for agent pools is a preview API version.
  resource_types = {
    containerservice_managed_clusters_agent_pools = "Microsoft.ContainerService/managedClusters/agentPools@2026-07-01"
  }

  dns_prefix          = var.prefix == "" ? null : var.prefix
  kubernetes_version  = var.kubernetes_version
  node_resource_group = var.node_resource_group
  support_plan        = "KubernetesOfficial"
  sku = {
    name = "Base"
    tier = var.sku_tier
  }

  enable_rbac = var.role_based_access_control_enabled
  aad_profile = !var.role_based_access_control_enabled ? null : {
    admin_group_object_ids = var.rbac_aad_admin_group_object_ids
    enable_azure_rbac      = var.rbac_aad_azure_rbac_enabled
    managed                = true
  }
  api_server_access_profile = {
    disable_run_command                = false
    enable_private_cluster             = var.private_cluster_enabled
    enable_private_cluster_public_fqdn = false
    private_dns_zone                   = var.private_cluster_enabled ? "system" : null
  }
  auto_upgrade_profile = {
    node_os_upgrade_channel = var.node_os_channel_upgrade
    upgrade_channel         = var.automatic_channel_upgrade == null ? "none" : var.automatic_channel_upgrade
  }
  linux_profile = var.admin_username == null ? null : {
    admin_username = var.admin_username
    ssh = {
      public_keys = [{ key_data = replace(tls_private_key.ssh[0].public_key_openssh, "\n", "") }]
    }
  }
  oidc_issuer_profile = {
    enabled = var.oidc_issuer_enabled
  }
  security_profile = {
    image_cleaner = {
      enabled        = false
      interval_hours = 48
    }
    workload_identity = {
      enabled = var.workload_identity_enabled
    }
  }
  upgrade_settings = var.upgrade_override == null ? null : {
    override_settings = {
      force_upgrade = var.upgrade_override.force_upgrade_enabled
      until         = var.upgrade_override.effective_until
    }
  }
  workload_auto_scaler_profile = var.workload_autoscaler_profile == null ? null : {
    keda = {
      enabled = var.workload_autoscaler_profile.keda_enabled
    }
    vertical_pod_autoscaler = {
      enabled = var.workload_autoscaler_profile.vertical_pod_autoscaler_enabled
    }
  }
  node_provisioning_profile  = var.node_provisioning_profile
  addon_profile_azure_policy = null
  addon_profile_oms_agent = !var.log_analytics_workspace_enabled ? null : {
    enabled = true
    config = {
      log_analytics_workspace_resource_id = var.log_analytics_workspace.id
      use_aad_auth                        = true
    }
  }

  network_profile = {
    dns_service_ip      = var.net_profile_dns_service_ip
    load_balancer_sku   = "standard"
    network_dataplane   = var.ebpf_data_plane
    network_plugin      = var.network_plugin
    network_plugin_mode = var.network_plugin_mode
    network_policy      = var.network_policy
    outbound_type       = var.net_profile_outbound_type
    pod_cidr            = var.net_profile_pod_cidr
    pod_cidrs           = var.net_profile_pod_cidr != null ? [var.net_profile_pod_cidr] : null
    service_cidr        = var.net_profile_service_cidr
    service_cidrs       = var.net_profile_service_cidr != null ? [var.net_profile_service_cidr] : null
  }

  default_agent_pool = {
    name                      = var.agents_pool_name
    vm_size                   = var.agents_size
    count_of                  = var.agents_count
    availability_zones        = var.agents_availability_zones
    enable_auto_scaling       = false
    enable_encryption_at_host = false
    enable_node_public_ip     = var.node_public_ip_enabled
    enable_ultra_ssd          = false
    max_pods                  = var.agents_max_pods
    # An empty list, not null, when false: the pool is updated by merge, and a missing key keeps the taint.
    node_taints          = var.only_critical_addons_enabled == null ? null : (var.only_critical_addons_enabled ? ["CriticalAddonsOnly=true:NoSchedule"] : [])
    orchestrator_version = var.orchestrator_version
    os_disk_size_gb      = var.os_disk_size_gb
    os_disk_type         = "Managed"
    os_sku               = var.os_sku
    scale_down_mode      = "Delete"
    type                 = var.agents_type
    vnet_subnet_id       = try(var.vnet_subnet.id, null)
    upgrade_settings = var.agents_pool_max_surge == null ? null : {
      max_surge                     = var.agents_pool_max_surge
      node_soak_duration_in_minutes = 0
    }
  }

  maintenanceconfiguration = local.maintenance_windows
}

################################################################################
# Role assignments
################################################################################

# Read by ID so it waits for a new cluster, and is known at plan time for an existing one;
# the AVM module's own outputs are unknown whenever the cluster has a pending change.
data "azurerm_kubernetes_cluster" "this" {
  name                = split("/", module.cluster.resource_id)[8]
  resource_group_name = split("/", module.cluster.resource_id)[4]
}

resource "azurerm_role_assignment" "acr" {
  for_each = var.attached_acr_id_map

  principal_id                     = data.azurerm_kubernetes_cluster.this.kubelet_identity[0].object_id
  scope                            = each.value
  role_definition_name             = "AcrPull"
  skip_service_principal_aad_check = true
}

resource "azurerm_role_assignment" "network_contributor_on_subnet" {
  for_each = var.network_contributor_role_assigned_subnet_ids

  principal_id         = data.azurerm_kubernetes_cluster.this.identity[0].principal_id
  scope                = each.value
  role_definition_name = "Network Contributor"
}
