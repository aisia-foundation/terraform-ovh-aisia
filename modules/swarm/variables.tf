###############################################################################
# AISIA Terraform OVH — variables
#
# Contrat NORMALISÉ v6.14.1 : les 13 variables communes ci-dessous sont
# identiques (noms + types + defaults cloud-agnostiques) à tous les clouds ×
# substrats (référence : infra/terraform/gcp/{k8s,swarm}). Les defaults
# spécifiques au cloud (region, instance_flavor, substrate) sont adaptés à OVH.
###############################################################################

# ── Contrat normalisé (commun à tous les clouds) ───────────────────────────
variable "org_id" {
  description = "Identifiant de l'organisation AISIA (tenant)."
  type        = string
}

variable "service_key" {
  description = "Brique déployée (C1..C11, cf. aisia_deployable_services)."
  type        = string
}

variable "runtime_kind" {
  description = "edge|compute|compute-gpu|data|ops|security."
  type        = string
  default     = "compute"
}

variable "substrate" {
  description = "Substrat cible (k8s|swarm). Ici : swarm."
  type        = string
  default     = "swarm"
}

variable "profile" {
  description = "Profil de dimensionnement (S|M|L|XL)."
  type        = string
  default     = "S"
}

variable "region" {
  description = "Région OVH Public Cloud (GRA11=Gravelines, SBG5=Strasbourg, RBX-A=Roubaix)."
  type        = string
  default     = "GRA11"
}

variable "node_count" {
  description = "Nombre de nœuds workers (le manager est en plus)."
  type        = number
  default     = 1
}

variable "instance_flavor" {
  description = "Flavor OVH des nœuds (b2-7 = 2 vCPU / 7 GB RAM)."
  type        = string
  default     = "b2-7"
}

variable "image_registry" {
  description = "Registry des images AISIA."
  type        = string
  default     = "registry.aisia.fr"
}

variable "image_tag" {
  description = "Tag d'image AISIA à déployer."
  type        = string
  default     = "v6.14.50"
}

variable "domain" {
  description = "Domaine custom de l'org (vide = *.aisia.fr)."
  type        = string
  default     = ""
}

variable "tier" {
  description = "Offre (saas|baas|paas)."
  type        = string
  default     = "saas"
}

variable "gpu_enabled" {
  description = "Provisionner un pool GPU (runtime compute-gpu / inférence C4)."
  type        = bool
  default     = false
}

# ── Spécifiques OVH ────────────────────────────────────────────────────────
variable "ovh_endpoint" {
  description = "Endpoint API OVH (ovh-eu, ovh-ca, ovh-us)."
  type        = string
  default     = "ovh-eu"
}

variable "project_id" {
  description = "ID du projet OVH Public Cloud."
  type        = string
}

variable "openstack_auth_url" {
  description = "URL Keystone OpenStack OVH (ex. https://auth.cloud.ovh.net/v3)."
  type        = string
  default     = "https://auth.cloud.ovh.net/v3"
}

variable "openstack_user" {
  description = "User OpenStack OVH (créé via API /cloud/project/{id}/user)."
  type        = string
}

variable "openstack_password" {
  description = "Password OpenStack OVH (sensible)."
  type        = string
  sensitive   = true
}

variable "subnet_cidr" {
  description = "CIDR du réseau privé (par défaut 10.44.0.0/24)."
  type        = string
  default     = "10.44.0.0/24"
}

variable "cluster_name" {
  description = "Nom logique du cluster (préfixe des ressources)."
  type        = string
  default     = "aisia-ovh"
}

variable "ssh_public_key" {
  description = "Clé publique SSH (contenu OpenSSH du fichier id_rsa.pub)."
  type        = string
}

variable "ssh_allowed_cidr" {
  description = "CIDR optionnel autorisé pour SSH. Null désactive l'exposition SSH."
  type        = string
  default     = null
  nullable    = true
  validation {
    condition = var.ssh_allowed_cidr == null || (
      trimspace(var.ssh_allowed_cidr) != "" &&
      var.ssh_allowed_cidr != "0.0.0.0/0" &&
      can(cidrhost(var.ssh_allowed_cidr, 0))
    )
    error_message = "ssh_allowed_cidr doit être un CIDR valide et ne peut jamais être 0.0.0.0/0. Omettez-le pour désactiver SSH."
  }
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
#     node_count    Nombre de workers GPU (défaut 1). 0 = pool déclaré mais sans nœud
#                   (mise à l'échelle à zéro manuelle : Swarm n'a pas d'autoscaling d'instances).
#     (pas de model_disk_gb : le disque local NVMe est imposé par le type d'instance du fournisseur ;
#                   les modèles y vivent sur /var/lib/aisia/models, jamais sur NFS/NAS.)
#
# Le profil matériel résultant est « <gpu_class>-x<gpu_count> » (ex. h100-x8) : c'est la valeur
# exportée dans AISIA_HARDWARE_PROFILE (sortie aisia_env).
# OVHcloud : A10G, A100 40 Go et MI300X absents ; H200 en 8 GPU seulement. Le pilote est installé par cloud-init (ubuntu-drivers) et doit être confirmé par nvidia-smi après déploiement.
variable "gpu_pools" {
  description = "Pools de nœuds GPU optionnels pour exécuter localement les modèles à poids ouverts : map nom du pool vers définition (gpu_class, gpu_count, node_count, disque des modèles…). Vide = aucun GPU, aucun coût. Le profil <classe>-x<n> est exporté dans AISIA_HARDWARE_PROFILE."
  type = map(object({
    gpu_class  = string
    gpu_count  = optional(number, 1)
    node_count = optional(number, 1)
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
    condition     = alltrue([for p in values(var.gpu_pools) : p.node_count >= 0])
    error_message = "gpu_pools[*] : node_count >= 0."
  }
}

variable "primary_gpu_pool" {
  description = "Pool dont le profil matériel est exporté dans AISIA_HARDWARE_PROFILE (sortie `aisia_env`). Vide = premier pool par ordre alphabétique."
  type        = string
  default     = ""
  nullable    = false
}
