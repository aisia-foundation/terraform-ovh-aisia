###############################################################################
# AISIA Terraform OVH — outputs (sprint v6.14.1)
###############################################################################

# ── Contrat de sortie normalisé (commun substrat swarm) ────────────────────
output "region" {
  description = "Région OVH du déploiement."
  value       = var.region
}

output "node_count" {
  description = "Nombre de workers provisionnés (hors manager)."
  value       = var.node_count
}

output "manager_ip" {
  description = "IP publique du manager (Ext-Net OVH)"
  value       = openstack_compute_instance_v2.manager.access_ip_v4
}

output "worker_ips" {
  description = "Liste des IPs publiques des workers"
  value       = [for w in openstack_compute_instance_v2.worker : w.access_ip_v4]
}

output "private_network_id" {
  description = "ID du réseau privé OVH"
  value       = openstack_networking_network_v2.aisia.id
}

output "swarm_join_token_path" {
  description = <<-EOT
    Chemin du token worker dans le manager :
      ssh ubuntu@<manager_ip> 'sudo cat /tmp/worker-token'
    NOTE : v5.5.67 publiera ce token dans OVH Object Storage S3-compat.
  EOT
  value       = "/tmp/worker-token"
}

output "next_steps" {
  description = "Étapes manuelles à exécuter après terraform apply"
  value       = <<-EOT
    1. Récupérer le worker token :
       ssh ubuntu@${openstack_compute_instance_v2.manager.access_ip_v4} 'sudo cat /tmp/worker-token'

    2. Joindre chaque worker manuellement (auto-join arrive v5.5.67) :
       ssh ubuntu@<worker_ip> "docker swarm join --token <TOKEN> <manager-priv-ip>:2377"

    3. Déployer la stack AISIA :
       scp deploy/stack-aisia.yml ubuntu@${openstack_compute_instance_v2.manager.access_ip_v4}:/tmp/
       ssh ubuntu@${openstack_compute_instance_v2.manager.access_ip_v4} 'docker stack deploy -c /tmp/stack-aisia.yml aisia'
  EOT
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

output "gpu_worker_ips" {
  description = "IPv4 d'accès des workers GPU Swarm, par nœud (pool-indice)."
  value       = { for k, w in openstack_compute_instance_v2.gpu_worker : k => try(w.access_ip_v4, null) }
}

output "gpu_swarm_label_commands" {
  description = "À exécuter sur un manager Swarm APRÈS le join de chaque worker GPU : pose les étiquettes de nœud (node.labels.*) qui pilotent le placement des services Ollama et vLLM d'AISIA."
  value = {
    for k, n in local.gpu_nodes : k => join(" ", [
      "docker node update",
      "--label-add aisia.gpu=yes",
      "--label-add aisia.gpu_class=${n.gpu_class}",
      "--label-add aisia.gpu_count=${n.gpu_count}",
      "--label-add aisia.gpu_vendor=${n.vendor}",
      "--label-add aisia.hardware_profile=${n.profile}",
      "--label-add aisia.ollama_cloud=yes",
      "--label-add aisia.vllm=yes",
      n.hostname,
    ])
  }
}
