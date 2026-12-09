###############################################################################
# Exemple GPU « large » — terraform-ovh-aisia (substrat OVH MKS)
#
# Prérequis : credentials OVH via env vars.
#   export OVH_ENDPOINT=ovh-eu
#   export OVH_APPLICATION_KEY=...
#   export OVH_APPLICATION_SECRET=...
#   export OVH_CONSUMER_KEY=...
###############################################################################

terraform {
  required_version = ">= 1.5"

  required_providers {
    ovh = {
      source  = "ovh/ovh"
      version = "~> 0.50"
    }
  }
}

provider "ovh" {
  endpoint = "ovh-eu"
  # application_key    = "..."  # ou OVH_APPLICATION_KEY
  # application_secret = "..."  # ou OVH_APPLICATION_SECRET
  # consumer_key       = "..."  # ou OVH_CONSUMER_KEY
}

###############################################################################
# L1 — substrat MKS (1 nœud b2-7, profil S)
###############################################################################
module "aisia_ovh_k8s" {
  # Registre HCP privé (nécessite credentials) :
  #   source  = "aisia-foundation/aisia/ovh"
  #   version = "6.14.50"
  source = "../../"

  org_id       = "acme"
  service_key  = "C1"
  service_name = "your-ovh-project-id"
  image_tag    = "v6.14.50"
  tier         = "saas"

  region          = "GRA11"
  cluster_name    = "aisia-acme"
  node_count      = 1
  instance_flavor = "b2-7"
  # GPU optionnel (AISIA v6.14.50) : 4× H100 (flavor h100-1520) — OVHcloud n'offre pas 8× H100 ; 8× H200 = h200-x8.
  # gpu_pools = {} (défaut) ne crée aucun GPU.
  gpu_pools = {
    local-models = {
      gpu_class  = "h100"
      gpu_count  = 4
      node_count = 1
      min_nodes  = 0 # mise à l'échelle à zéro quand aucun pod GPU n'est demandé
      max_nodes  = 2
    }
  }
}

###############################################################################
# L2 — déploiement AISIA (dans votre root module après cet example) :
#
# provider "kubernetes" {
#   host                   = module.aisia_ovh_k8s.cluster_endpoint
#   client_certificate     = module.aisia_ovh_k8s.client_certificate
#   client_key             = module.aisia_ovh_k8s.client_key
#   cluster_ca_certificate = module.aisia_ovh_k8s.cluster_ca_certificate
# }
#
# module "aisia_app" {
#   source  = "aisia-foundation/cluster/aisia"
#   version = "6.14.50"
#   image_tag = "v6.14.50"
#   tier      = "saas"
#   domain    = "acme.aisia.fr"
# }
###############################################################################

output "cluster_id" {
  value = module.aisia_ovh_k8s.cluster_id
}

output "cluster_name" {
  value = module.aisia_ovh_k8s.cluster_name
}

output "kubeconfig_command" {
  value = module.aisia_ovh_k8s.kubeconfig_command
}

###############################################################################
# L2 GPU (dans votre root module après cet exemple) : profil matériel et
# placement Ollama/vLLM. `aisia_env` transmet AISIA_HARDWARE_PROFILE par extra_env ;
# OLLAMA_CLOUD_HOST, VLLM_CLOUD_URL et VLLM_CLOUD_MODEL sont posés par le module
# d'application (sorties ollama_cloud_url / vllm_cloud_url) quand l'image est renseignée.
#
# module "aisia_app" {
#   source    = "aisia-foundation/cluster/aisia"
#   extra_env = module.aisia_ovh_k8s.aisia_env
#   ollama_cloud_image = "<image Ollama officielle, tag épinglé>"
#   vllm_cloud_image   = "<image vLLM officielle, tag épinglé>"
#   vllm_cloud_model   = "<modèle à poids ouverts>"
#   gpu_count_per_pod  = 4
# }
###############################################################################

output "aisia_env" {
  description = "À passer à la stack AISIA via extra_env : AISIA_HARDWARE_PROFILE."
  value       = module.aisia_ovh_k8s.aisia_env
}

output "gpu_pricing_urls" {
  description = "Pages de prix officielles du fournisseur (aucun montant dans le module)."
  value       = module.aisia_ovh_k8s.gpu_pricing_urls
}
