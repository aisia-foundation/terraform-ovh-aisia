###############################################################################
# terraform-ovh-aisia — variables d'entrée.
# Substrat OVHcloud Managed Kubernetes Service (MKS). Contrat normalisé v6.9.61.
#
# Auth OVH : le consumer configure `provider "ovh" { endpoint = "ovh-eu" ... }`
# dans son root module. Les clés API (application_key / application_secret /
# consumer_key) sont passées via OVH_* env vars ou le provider block du root module.
# Elles ne transitent PAS par les variables de ce module.
###############################################################################

# ── Contrat normalisé (commun à tous les clouds × substrats) ───────────────
variable "org_id" {
  description = "Identifiant de l'organisation AISIA (tenant)."
  type        = string
}

variable "service_key" {
  description = "Brique déployée (C1..C11)."
  type        = string
}

variable "runtime_kind" {
  description = "edge | compute | compute-gpu | data | ops | security."
  type        = string
  default     = "compute"
}

variable "substrate" {
  description = "Substrat cible. Ce module provisionne le substrat 'k8s' (OVH MKS)."
  type        = string
  default     = "k8s"
}

variable "profile" {
  description = "Profil de dimensionnement (S | M | L | XL)."
  type        = string
  default     = "S"
}

variable "node_count" {
  description = "Nombre de nœuds workers (desired_nodes du node pool principal)."
  type        = number
  default     = 1

  validation {
    condition     = var.node_count >= 0 && floor(var.node_count) == var.node_count
    error_message = "node_count doit être un entier positif ou nul."
  }
}

variable "instance_flavor" {
  description = "Flavor OVH des nœuds MKS (b2-7 = 2 vCPU / 7 GB RAM ; prod : b3-8, c3-8)."
  type        = string
  default     = "b2-7"
}

variable "image_registry" {
  description = "Registry des images AISIA (utilisé pour le tagging ; app deployée via terraform-aisia-cluster)."
  type        = string
  default     = "registry.aisia.fr"
}

variable "image_tag" {
  description = "Tag d'image AISIA à déployer (ex. v6.14.52)."
  type        = string
  default     = "v6.14.52"
}

variable "domain" {
  description = "Domaine custom de l'org (vide = *.aisia.fr)."
  type        = string
  default     = ""
}

variable "tier" {
  description = "Offre tarifaire AISIA (saas | baas | paas)."
  type        = string
  default     = "saas"
  validation {
    condition     = contains(["saas", "baas", "paas"], var.tier)
    error_message = "tier doit etre 'saas', 'baas' ou 'paas'."
  }
}

variable "gpu_enabled" {
  description = "Provisionner un node pool GPU (flavor gpu_flavor par défaut)."
  type        = bool
  default     = false
}

# ── Spécifiques OVH MKS ──────────────────────────────────────────────────
variable "service_name" {
  description = "ID du projet OVH Public Cloud (service_name MKS, requis)."
  type        = string
}

variable "region" {
  description = "Région OVH MKS (EU-WEST-PAR pour 3AZ ; GRA11, SBG5 pour mono-AZ)."
  type        = string
  default     = "GRA11"
}

variable "cluster_name" {
  description = "Nom logique du cluster MKS (préfixe des ressources)."
  type        = string
  default     = "aisia-ovh"
}

variable "kube_version" {
  description = "Version Kubernetes MKS (vide = dernière version supportée par OVH)."
  type        = string
  default     = ""
}

variable "node_pool_autoscale" {
  description = "Activer l'autoscaling du node pool principal."
  type        = bool
  default     = false
}

variable "node_pool_min_nodes" {
  description = "Borne min du node pool si autoscale activé."
  type        = number
  default     = 1
  nullable    = false

  validation {
    condition     = var.node_pool_min_nodes >= 0 && var.node_pool_min_nodes == floor(var.node_pool_min_nodes)
    error_message = "node_pool_min_nodes doit être un entier positif ou nul."
  }
}

variable "node_pool_max_nodes" {
  description = "Borne max du node pool si autoscale activé."
  type        = number
  default     = 3
  nullable    = false

  validation {
    condition     = var.node_pool_max_nodes >= 0 && var.node_pool_max_nodes == floor(var.node_pool_max_nodes)
    error_message = "node_pool_max_nodes doit être un entier positif ou nul."
  }
}

variable "gpu_flavor" {
  description = "Flavor GPU OVH pour le pool d'inférence optionnel (t1-45, t2-45, a10-45)."
  type        = string
  default     = "t1-45"
}

###############################################################################
# GPU — pools de nœuds pour les modèles à poids ouverts (v6.14.50)
###############################################################################
# Pools de nœuds GPU dédiés aux modèles à poids ouverts (AISIA v6.14.50).
# Map « nom du pool => définition » ; vide par défaut = aucun GPU, aucun coût.
# Nom du pool : minuscules/chiffres/tirets, 12 caractères maximum, commence par une lettre.
#
# Champs :
# gpu_class     Classe de GPU : l4, a10g, l40s, a100-40g, a100-80g, h100, h200, mi300x.
# gpu_count     GPUs par nœud : 1, 2, 4 ou 8 (selon le catalogue du fournisseur ;
#               une combinaison absente est refusée au plan, avec la liste des profils offerts).
#     node_count    Nombre de nœuds au démarrage (défaut 1).
#     min_nodes     Borne basse de l'autoscaling (défaut 0 = mise à l'échelle à zéro).
#     max_nodes     Borne haute de l'autoscaling (défaut = max(node_count, 1)).
#     (pas de model_disk_gb : le disque local NVMe est imposé par le type d'instance du fournisseur ;
#                   les modèles y vivent sur /var/lib/aisia/models, jamais sur NFS/NAS.)
#
# Le profil matériel résultant est « <gpu_class>-x<gpu_count> » (ex. h100-x8) : c'est la valeur
# exportée dans AISIA_HARDWARE_PROFILE (sortie aisia_env).
# OVHcloud : A10G, A100 40 Go et MI300X absents ; H200 en 8 GPU seulement. Pilotes et device plugin : à installer dans le cluster (NVIDIA GPU Operator, voir README). La disponibilité d'un flavor sur MKS dans la région doit être contrôlée avant l'apply.
variable "gpu_pools" {
  description = "Pools de nœuds GPU optionnels pour exécuter localement les modèles à poids ouverts : map nom du pool vers définition (gpu_class, gpu_count, node_count, disque des modèles…). Vide = aucun GPU, aucun coût. Le profil <classe>-x<n> est exporté dans AISIA_HARDWARE_PROFILE."
  type = map(object({
    gpu_class  = string
    gpu_count  = optional(number, 1)
    node_count = optional(number, 1)
    min_nodes  = optional(number, 0)
    max_nodes  = optional(number)
  }))
  default  = {}
  nullable = false

  validation {
    condition     = alltrue([for k, _ in var.gpu_pools : can(regex("^[a-z][a-z0-9-]{0,11}$", k))])
    error_message = "gpu_pools : nom de pool en minuscules/chiffres/tirets, 12 caractères maximum, commençant par une lettre."
  }

  validation {
    condition     = alltrue([for p in values(var.gpu_pools) : contains(["l4", "a10g", "l40s", "a100-40g", "a100-80g", "h100", "h200", "mi300x"], p.gpu_class)])
    error_message = "gpu_pools[*].gpu_class doit valoir : l4, a10g, l40s, a100-40g, a100-80g, h100, h200, mi300x."
  }

  validation {
    condition     = alltrue([for p in values(var.gpu_pools) : contains([1, 2, 4, 8], p.gpu_count)])
    error_message = "gpu_pools[*].gpu_count doit valoir 1, 2, 4 ou 8."
  }

  validation {
    condition     = alltrue([for p in values(var.gpu_pools) : p.node_count >= 0 && floor(p.node_count) == p.node_count])
    error_message = "gpu_pools[*] : node_count doit être un entier >= 0."
  }

  validation {
    condition = alltrue([
      for p in values(var.gpu_pools) :
      p.min_nodes >= 0 && floor(p.min_nodes) == p.min_nodes &&
      (p.max_nodes == null ? true : floor(p.max_nodes) == p.max_nodes) &&
      p.min_nodes <= p.node_count && p.node_count <= coalesce(p.max_nodes, max(p.node_count, 1))
    ])
    error_message = "gpu_pools[*] : les bornes doivent être entières et respecter min_nodes <= node_count <= max_nodes."
  }
}

variable "primary_gpu_pool" {
  description = "Pool dont le profil matériel est exporté dans AISIA_HARDWARE_PROFILE (sortie `aisia_env`). Vide = premier pool par ordre alphabétique."
  type        = string
  default     = ""
  nullable    = false
}
