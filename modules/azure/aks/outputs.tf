output "aks_id" {
  description = "The cluster's resource ID."
  value       = module.cluster.resource_id
}

output "generated_cluster_public_ssh_key" {
  description = "Public half of the SSH key generated for the nodes. Null when `admin_username` is null."
  value       = try(tls_private_key.ssh[0].public_key_openssh, null)
}

output "node_resource_group" {
  description = "The resource group AKS creates for the cluster's nodes."
  value       = data.azurerm_kubernetes_cluster.this.node_resource_group
}

output "oidc_issuer_url" {
  description = "The cluster's OIDC issuer URL."
  value       = data.azurerm_kubernetes_cluster.this.oidc_issuer_url
}
