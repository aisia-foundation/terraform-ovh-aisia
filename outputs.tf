###############################################################################
# terraform-ovh-aisia — outputs (contrat normalisé substrat K8s MKS OVH).
# Utiliser cluster_endpoint + kubeconfig pour configurer les providers
# kubernetes/helm dans le root module, puis appeler terraform-aisia-cluster.
###############################################################################

output "cluster_id" {
  description = "ID du cluster MKS OVH."
  value       = ovh_cloud_project_kube.aisia.id
}

output "cluster_name" {
  description = "Nom du cluster MKS OVH."
  value       = ovh_cloud_project_kube.aisia.name
}

output "cluster_status" {
  description = "Statut du cluster MKS (READY attendu après convergence)."
  value       = ovh_cloud_project_kube.aisia.status
}

output "cluster_endpoint" {
  description = "Endpoint du control plane MKS (API server)."
  value       = ovh_cloud_project_kube.aisia.kubeconfig_attributes[0].host
  sensitive   = true
}

output "client_certificate" {
  description = "Certificat client MKS (PEM)."
  value       = ovh_cloud_project_kube.aisia.kubeconfig_attributes[0].client_certificate
  sensitive   = true
}

output "client_key" {
  description = "Clé client MKS (PEM)."
  value       = ovh_cloud_project_kube.aisia.kubeconfig_attributes[0].client_key
  sensitive   = true
}

output "cluster_ca_certificate" {
  description = "CA certificate MKS (PEM)."
  value       = ovh_cloud_project_kube.aisia.kubeconfig_attributes[0].cluster_ca_certificate
  sensitive   = true
}

output "kubeconfig" {
  description = "Kubeconfig complet du cluster MKS (sensible — stocker dans un secret)."
  value       = ovh_cloud_project_kube.aisia.kubeconfig
  sensitive   = true
}

output "kubeconfig_command" {
  description = "Commande pour exporter le kubeconfig depuis l'output Terraform."
  value       = "terraform output -raw kubeconfig > kubeconfig-${var.org_id}.yaml && export KUBECONFIG=kubeconfig-${var.org_id}.yaml"
}

output "region" {
  description = "Région OVH MKS du déploiement."
  value       = var.region
}

output "node_count" {
  description = "Nombre de nœuds désirés sur le pool principal."
  value       = ovh_cloud_project_kube_nodepool.primary.desired_nodes
}

output "gpu_pool_enabled" {
  description = "Un node pool GPU a-t-il été provisionné ?"
  value       = var.gpu_enabled
}

###############################################################################
# GPU — profil matériel, liens de prix officiels (aucun montant dans ce module)
###############################################################################
output "aisia_hardware_profile" {
  description = "Profil matériel AISIA du pool principal (ex. h100-x8), vide sans pool GPU. Valeur de AISIA_HARDWARE_PROFILE."
  value       = local.aisia_hardware_profile
}

output "aisia_env" {
  description = "Variables d'environnement à passer à la stack AISIA (extra_env de terraform-aisia-cluster / terraform-aisia-swarm) : AISIA_HARDWARE_PROFILE. Vide sans pool GPU."
  value       = local.aisia_hardware_profile != "" ? { AISIA_HARDWARE_PROFILE = local.aisia_hardware_profile } : {}
}

output "gpu_pools" {
  description = "Pools GPU déclarés : profil, type d'instance fournisseur, GPUs par nœud, VRAM par GPU, nombre de nœuds et liens (documentation, prix officiel)."
  value = {
    for n, p in local.gpu_pools : n => {
      profile       = p.profile
      instance_type = p.instance_type
      gpu_count     = p.gpu_count
      vendor        = p.vendor
      vram_gb       = try(p.spec.vram_gb, null)
      node_count    = p.node_count
      doc_url       = try(p.spec.doc_url, null)
      pricing_url   = try(p.spec.pricing_url, null)
    }
  }
}

output "gpu_pricing_urls" {
  description = "Page de prix officielle du fournisseur par pool GPU. Aucun prix n'est stocké dans ce module : le tarif dépend de la région, du contrat et du moment."
  value       = { for n, p in local.gpu_pools : n => try(p.spec.pricing_url, null) }
}

output "gpu_model_store_path" {
  description = "Chemin des modèles sur les nœuds GPU (disque local, jamais NFS)."
  value       = "/var/lib/aisia/models"
}
