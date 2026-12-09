###############################################################################
# terraform-ovh-aisia — node pools GPU (MKS).
#
# Pools de nœuds GPU optionnels pour exécuter localement les modèles à poids
# ouverts (Ollama, vLLM) — AISIA v6.14.50. Désactivé par défaut : `gpu_pools = {}`
# ne crée aucune ressource.
#
# Catalogue : types d'instance officiels, vérifiés sur la documentation du
# fournisseur le 2026-12-04. Une classe absente chez ce fournisseur est listée dans
# le README ; aucun type non vérifié n'est proposé. Aucun prix n'est stocké ici :
# la sortie `gpu_pricing_urls` renvoie vers la page de prix officielle.
###############################################################################

locals {
  # Source : grille « Public Cloud » OVHcloud (liste des flavors GPU, GPUs par flavor),
  # relue le 2026-12-04 : https://www.ovhcloud.com/en/public-cloud/prices/
  #   L4        l4-90 (1×) · l4-180 (2×) · l4-360 (4×)
  #   L40S      l40s-90 (1×) · l40s-180 (2×) · l40s-360 (4×)
  #   A100 80Go a100-180 (1×) · a100-360 (2×) · a100-720 (4×)
  #   H100      h100-380 (1×) · h100-760 (2×) · h100-1520 (4×)
  #   H200      h200-1920 (8×) ; h200-1920-eph = variante à NVMe éphémère, non retenue
  # Absent chez OVHcloud : A10G (flavors a10-* = NVIDIA A10, autre GPU, non retenu), A100 40 Go, MI300X.
  gpu_catalog = {
    "l4-x1" = {
      instance_type = "l4-90"
      gpu_count     = 1
      vendor        = "nvidia"
      vram_gb       = 24
      requires_spot = false
      doc_url       = "https://www.ovhcloud.com/en/public-cloud/gpu/"
      pricing_url   = "https://www.ovhcloud.com/en/public-cloud/prices/"
    }
    "l4-x2" = {
      instance_type = "l4-180"
      gpu_count     = 2
      vendor        = "nvidia"
      vram_gb       = 24
      requires_spot = false
      doc_url       = "https://www.ovhcloud.com/en/public-cloud/gpu/"
      pricing_url   = "https://www.ovhcloud.com/en/public-cloud/prices/"
    }
    "l4-x4" = {
      instance_type = "l4-360"
      gpu_count     = 4
      vendor        = "nvidia"
      vram_gb       = 24
      requires_spot = false
      doc_url       = "https://www.ovhcloud.com/en/public-cloud/gpu/"
      pricing_url   = "https://www.ovhcloud.com/en/public-cloud/prices/"
    }
    "l40s-x1" = {
      instance_type = "l40s-90"
      gpu_count     = 1
      vendor        = "nvidia"
      vram_gb       = 48
      requires_spot = false
      doc_url       = "https://www.ovhcloud.com/en/public-cloud/gpu/"
      pricing_url   = "https://www.ovhcloud.com/en/public-cloud/prices/"
    }
    "l40s-x2" = {
      instance_type = "l40s-180"
      gpu_count     = 2
      vendor        = "nvidia"
      vram_gb       = 48
      requires_spot = false
      doc_url       = "https://www.ovhcloud.com/en/public-cloud/gpu/"
      pricing_url   = "https://www.ovhcloud.com/en/public-cloud/prices/"
    }
    "l40s-x4" = {
      instance_type = "l40s-360"
      gpu_count     = 4
      vendor        = "nvidia"
      vram_gb       = 48
      requires_spot = false
      doc_url       = "https://www.ovhcloud.com/en/public-cloud/gpu/"
      pricing_url   = "https://www.ovhcloud.com/en/public-cloud/prices/"
    }
    "a100-80g-x1" = {
      instance_type = "a100-180"
      gpu_count     = 1
      vendor        = "nvidia"
      vram_gb       = 80
      requires_spot = false
      doc_url       = "https://www.ovhcloud.com/en/public-cloud/gpu/"
      pricing_url   = "https://www.ovhcloud.com/en/public-cloud/prices/"
    }
    "a100-80g-x2" = {
      instance_type = "a100-360"
      gpu_count     = 2
      vendor        = "nvidia"
      vram_gb       = 80
      requires_spot = false
      doc_url       = "https://www.ovhcloud.com/en/public-cloud/gpu/"
      pricing_url   = "https://www.ovhcloud.com/en/public-cloud/prices/"
    }
    "a100-80g-x4" = {
      instance_type = "a100-720"
      gpu_count     = 4
      vendor        = "nvidia"
      vram_gb       = 80
      requires_spot = false
      doc_url       = "https://www.ovhcloud.com/en/public-cloud/gpu/"
      pricing_url   = "https://www.ovhcloud.com/en/public-cloud/prices/"
    }
    "h100-x1" = {
      instance_type = "h100-380"
      gpu_count     = 1
      vendor        = "nvidia"
      vram_gb       = 80
      requires_spot = false
      doc_url       = "https://www.ovhcloud.com/en/public-cloud/gpu/"
      pricing_url   = "https://www.ovhcloud.com/en/public-cloud/prices/"
    }
    "h100-x2" = {
      instance_type = "h100-760"
      gpu_count     = 2
      vendor        = "nvidia"
      vram_gb       = 80
      requires_spot = false
      doc_url       = "https://www.ovhcloud.com/en/public-cloud/gpu/"
      pricing_url   = "https://www.ovhcloud.com/en/public-cloud/prices/"
    }
    "h100-x4" = {
      instance_type = "h100-1520"
      gpu_count     = 4
      vendor        = "nvidia"
      vram_gb       = 80
      requires_spot = false
      doc_url       = "https://www.ovhcloud.com/en/public-cloud/gpu/"
      pricing_url   = "https://www.ovhcloud.com/en/public-cloud/prices/"
    }
    "h200-x8" = {
      instance_type = "h200-1920"
      gpu_count     = 8
      vendor        = "nvidia"
      vram_gb       = 141
      requires_spot = false
      doc_url       = "https://www.ovhcloud.com/en/public-cloud/gpu/"
      pricing_url   = "https://www.ovhcloud.com/en/public-cloud/prices/"
    }
  }
}

locals {
  gpu_pools = {
    for name, p in var.gpu_pools : name => merge(p, {
      profile       = "${p.gpu_class}-x${p.gpu_count}"
      spec          = lookup(local.gpu_catalog, "${p.gpu_class}-x${p.gpu_count}", null)
      instance_type = try(local.gpu_catalog["${p.gpu_class}-x${p.gpu_count}"].instance_type, "unsupported-${p.gpu_class}-x${p.gpu_count}")
      vendor        = try(local.gpu_catalog["${p.gpu_class}-x${p.gpu_count}"].vendor, "nvidia")
      max_nodes     = coalesce(p.max_nodes, max(p.node_count, 1))
    })
  }

  # Pool dont le profil est exporté (AISIA_HARDWARE_PROFILE).
  gpu_primary_pool = var.primary_gpu_pool != "" ? var.primary_gpu_pool : (length(local.gpu_pools) > 0 ? sort(keys(local.gpu_pools))[0] : "")

  aisia_hardware_profile = local.gpu_primary_pool != "" ? try(local.gpu_pools[local.gpu_primary_pool].profile, "") : ""

  # Profils offerts par ce fournisseur (message d'erreur lisible).
  gpu_profiles_available = join(", ", sort(keys(local.gpu_catalog)))
}

locals {
  # Labels de nœud : le placement des services Ollama et vLLM d'AISIA cible
  # `aisia_ollama_cloud` / `aisia_vllm` ; le profil est lisible par `aisia_hardware_profile`.
  gpu_node_labels = {
    for name, p in local.gpu_pools : name => {
      aisia_pool             = "gpu"
      aisia_gpu              = "yes"
      aisia_gpu_class        = p.gpu_class
      aisia_gpu_count        = tostring(p.gpu_count)
      aisia_gpu_vendor       = p.vendor
      aisia_hardware_profile = p.profile
      aisia_ollama_cloud     = "yes"
      aisia_vllm             = "yes"
    }
  }
}

# Garde : refuse au plan une classe/combinaison absente du catalogue du fournisseur,
# plutôt que de laisser le fournisseur échouer à l'apply.
resource "terraform_data" "gpu_pool_guard" {
  for_each = local.gpu_pools
  input    = each.value.profile

  lifecycle {
    precondition {
      condition     = each.value.spec != null
      error_message = "Pool ${each.key} : le profil ${each.value.profile} n'existe pas chez ce fournisseur. Profils offerts : ${local.gpu_profiles_available}."
    }
  }
}

resource "terraform_data" "gpu_primary_guard" {
  count = var.primary_gpu_pool != "" ? 1 : 0
  input = var.primary_gpu_pool

  lifecycle {
    precondition {
      condition     = contains(keys(var.gpu_pools), var.primary_gpu_pool)
      error_message = "primary_gpu_pool = ${var.primary_gpu_pool} n'est pas un pool déclaré dans gpu_pools."
    }
  }
}

resource "ovh_cloud_project_kube_nodepool" "gpu_pool" {
  for_each = local.gpu_pools

  service_name  = var.service_name
  kube_id       = ovh_cloud_project_kube.aisia.id
  name          = "${var.cluster_name}-gpu-${each.key}"
  flavor_name   = each.value.instance_type
  desired_nodes = each.value.node_count
  autoscale     = true
  min_nodes     = each.value.min_nodes
  max_nodes     = each.value.max_nodes

  template {
    metadata {
      annotations = {}
      finalizers  = []
      labels      = merge(local.labels, local.gpu_node_labels[each.key])
    }
    spec {
      unschedulable = false
      taints = [
        {
          key    = "nvidia.com/gpu"
          value  = "present"
          effect = "NoSchedule"
        }
      ]
    }
  }

  depends_on = [terraform_data.gpu_pool_guard, terraform_data.gpu_primary_guard]
}
