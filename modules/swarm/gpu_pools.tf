###############################################################################
# terraform-ovh-aisia/modules/swarm — workers GPU Swarm (OpenStack OVH).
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
    })
  }

  # Pool dont le profil est exporté (AISIA_HARDWARE_PROFILE).
  gpu_primary_pool = var.primary_gpu_pool != "" ? var.primary_gpu_pool : (length(local.gpu_pools) > 0 ? sort(keys(local.gpu_pools))[0] : "")

  aisia_hardware_profile = local.gpu_primary_pool != "" ? try(local.gpu_pools[local.gpu_primary_pool].profile, "") : ""

  # Profils offerts par ce fournisseur (message d'erreur lisible).
  gpu_profiles_available = join(", ", sort(keys(local.gpu_catalog)))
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


locals {
  # Un worker par (pool, indice) : hostname stable utilisé par cloud-init et par
  # la commande `docker node update`.
  gpu_nodes = merge([
    for pn, p in local.gpu_pools : {
      for i in range(p.node_count) : "${pn}-${i + 1}" => {
        pool          = pn
        hostname      = "${var.cluster_name}-gpu-${pn}-${i + 1}"
        profile       = p.profile
        gpu_class     = p.gpu_class
        gpu_count     = p.gpu_count
        vendor        = p.vendor
        spec          = p.spec
        instance_type = p.instance_type
        disk_gb       = 0
        spot          = false
      }
    }
  ]...)
}

locals {
  gpu_bootstrap = {
    for k, n in local.gpu_nodes : k => templatefile("${path.module}/templates/gpu-bootstrap.sh.tftpl", {
      admin_user = "ubuntu"
      gpu_class  = n.gpu_class
      gpu_count  = n.gpu_count
      profile    = n.profile
      model_dir  = "/var/lib/aisia/models"
      # Pilote : paquet Ubuntu « ubuntu-drivers » (pilote serveur recommandé pour le GPU détecté).
      # NON PROUVÉ sur flavors multi-GPU NVLink/NVSwitch (h100-*, h200-*) : nvidia-fabricmanager
      # peut être requis, à valider sur un déploiement réel.
      driver_step = <<-DRV
        apt-get install -y ubuntu-drivers-common
        ubuntu-drivers install --gpgpu
      DRV
    })
  }
}

data "openstack_compute_flavor_v2" "gpu_worker" {
  for_each = local.gpu_nodes
  name     = each.value.instance_type
}

resource "openstack_compute_instance_v2" "gpu_worker" {
  for_each  = local.gpu_nodes
  name      = each.value.hostname
  image_id  = data.openstack_images_image_v2.ubuntu.id
  flavor_id = data.openstack_compute_flavor_v2.gpu_worker[each.key].id
  key_pair  = openstack_compute_keypair_v2.aisia.name

  user_data = <<-EOT
    #cloud-config
    hostname: ${each.value.hostname}
    manage_etc_hosts: true
    write_files:
      - path: /usr/local/bin/aisia-gpu-bootstrap.sh
        permissions: "0755"
        encoding: b64
        content: ${base64encode(local.gpu_bootstrap[each.key])}
    runcmd:
      - [ /usr/local/bin/aisia-gpu-bootstrap.sh ]
  EOT

  security_groups = [openstack_networking_secgroup_v2.swarm.name]

  network {
    uuid = openstack_networking_network_v2.aisia.id
  }

  network {
    name = "Ext-Net"
  }

  metadata = {
    aisia_role             = "gpu-worker"
    aisia_hardware_profile = each.value.profile
  }

  depends_on = [openstack_compute_instance_v2.manager, terraform_data.gpu_pool_guard, terraform_data.gpu_primary_guard]
}
