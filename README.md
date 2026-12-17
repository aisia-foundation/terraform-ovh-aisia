<!-- GENERATED:09_publications:start -->
<!--
  GÉNÉRÉ — ne pas éditer à la main.
  Source: scripts/generate/09_publications.py
  Régénérer: python3 scripts/aisia.py regen
  Gate deploy: python3 scripts/release/deploy.py <ver> --mode docs
-->

# terraform-ovh-aisia

> **v6.14.52** — module registry — bootstrap OVH + substrat AISIA

## Cœur d'AISIA (identité produit)

**AISIA** signifie **Artificial Intelligence Smart Integration Architecture**.

AISIA est le **chef d'orchestre IA local-first** en **SaaS, BaaS et PaaS** : une requête entre, le meilleur modèle (local ou cloud) exécute, la réponse sort traçable et gouvernée. Déploiement Terraform sur AWS, Azure, Google Cloud, OVH ou Scaleway — ou instance opérée.

**Fonction première** : orchestrer chaque requête IA en **local-first** (Ollama sur cluster)
puis cloud si nécessaire — via `BanditRouter`, pas un simple reverse-proxy.

**Différenciation** : orchestration local-first — pas un proxy LLM stateless, et pas un proxy d'adresses IP. Le nombre de modèles du tableau est un catalogue daté, pas le nombre de modèles utilisables.

| vs proxy LLM | AISIA |
|--------------|-------|
| 1 provider fixe | **174** moteurs IA |
| Catalogue modèles | **7551** modèles en référence (sans doublon, cloud et local) |
| Modèles locaux configurés (`enabled: true`) | **26** / 103 catalogués |
| Stateless | Qdrant + audit AI Act + multi-tenant |
| SaaS opaque | Déployable Swarm/K8s |

Documentation : [aisia.fr/docs](https://aisia.fr/docs)

Pages publiques : [passerelle IA](https://aisia.fr/passerelle-ia) ·
[proxy LLM](https://aisia.fr/proxy-llm) ·
[comparatif des passerelles](https://aisia.fr/comparatifs/passerelles-llm) ·
[alternative à OpenRouter](https://aisia.fr/alternatives/openrouter) ·
[Claude Code, Cursor, VS Code](https://aisia.fr/integrations/claude-code-cursor-vscode) ·
[produit](https://aisia.fr/produit) ·
[tarifs](https://aisia.fr/pricing) ·
[API](https://aisia.fr/docs/api) ·
[MCP](https://aisia.fr/mcp)

AISIA n'a pas d'organisation sur Hugging Face. Le monolithe produit n'est pas un dépôt public.

```mermaid
flowchart LR
  App[Application] --> AISIA[AISIA orchestration]
  AISIA --> Local[Ollama local]
  AISIA --> Cloud[Providers cloud]
```


---
<!-- GENERATED:09_publications:end -->

## Architecture

```
Projet Public Cloud OVH (service_name)
  └─ MKS Cluster (update_policy=MINIMAL_DOWNTIME)
       ├─ Node pool "primary" (b2-7 × node_count, autoscale optionnel)
       └─ Node pool "gpu"    (t1-45, autoscale 0→4, optionnel — gpu_enabled=true)
```

## Usage

```hcl
provider "ovh" {
  endpoint = "ovh-eu"
  # Credentials via env vars OVH_APPLICATION_KEY / OVH_APPLICATION_SECRET / OVH_CONSUMER_KEY
}

provider "kubernetes" {
  host                   = module.aisia_ovh_k8s.cluster_endpoint
  client_certificate     = module.aisia_ovh_k8s.client_certificate
  client_key             = module.aisia_ovh_k8s.client_key
  cluster_ca_certificate = module.aisia_ovh_k8s.cluster_ca_certificate
}

# L1 — substrat MKS
module "aisia_ovh_k8s" {
  source  = "aisia-foundation/aisia/ovh"
  version = "6.14.52"

  org_id       = "acme"
  service_key  = "C1"
  service_name = "your-ovh-project-id"
  image_tag    = "v6.14.52"
  tier         = "saas"

  region       = "GRA11"
  node_count   = 2
}

# L2 — déploiement AISIA
module "aisia_app" {
  source  = "aisia-foundation/cluster/aisia"
  version = "6.14.52"

  image_tag = "v6.14.52"
  tier      = "saas"
  domain    = "acme.aisia.fr"
}
```

## Inputs

| Nom | Description | Type | Défaut | Requis |
|-----|-------------|------|--------|--------|
| `org_id` | Identifiant de l'organisation AISIA (tenant) | `string` | — | oui |
| `service_key` | Brique déployée (C1..C11) | `string` | — | oui |
| `service_name` | ID du projet OVH Public Cloud | `string` | — | oui |
| `runtime_kind` | edge \| compute \| compute-gpu \| data \| ops \| security | `string` | `"compute"` | non |
| `substrate` | Substrat cible (ce module = k8s) | `string` | `"k8s"` | non |
| `profile` | Profil de dimensionnement (S \| M \| L \| XL) | `string` | `"S"` | non |
| `node_count` | Nombre de nœuds du pool principal | `number` | `1` | non |
| `instance_flavor` | Flavor OVH MKS (b2-7 = 2 vCPU / 7 GB) | `string` | `"b2-7"` | non |
| `image_registry` | Registry des images AISIA | `string` | `"registry.aisia.fr"` | non |
| `image_tag` | Tag d'image AISIA à déployer | `string` | `"v6.14.52"` | non |
| `domain` | Domaine custom (vide = *.aisia.fr) | `string` | `""` | non |
| `tier` | Offre tarifaire (saas \| baas \| paas) | `string` | `"saas"` | non |
| `gpu_enabled` | Provisionner un node pool GPU | `bool` | `false` | non |
| `region` | Région OVH MKS (GRA11, SBG5, EU-WEST-PAR) | `string` | `"GRA11"` | non |
| `cluster_name` | Préfixe du cluster MKS | `string` | `"aisia-ovh"` | non |
| `kube_version` | Version Kubernetes MKS (vide = dernière OVH) | `string` | `""` | non |
| `node_pool_autoscale` | Activer l'autoscaling du pool principal | `bool` | `false` | non |
| `node_pool_min_nodes` | Min nœuds (autoscale actif) | `number` | `1` | non |
| `node_pool_max_nodes` | Max nœuds (autoscale actif) | `number` | `3` | non |
| `gpu_flavor` | Flavor GPU OVH (t1-45, t2-45, a10-45) | `string` | `"t1-45"` | non |
| `gpu_pools` | Pools de nœuds GPU optionnels pour les modèles à poids ouverts (voir § GPU) ; vide = aucun GPU | `map(object)` | `{}` | non |
| `primary_gpu_pool` | Pool dont le profil est exporté dans `AISIA_HARDWARE_PROFILE` (vide = premier par ordre alphabétique) | `string` | `""` | non |

## Outputs

| Nom | Description | Sensible |
|-----|-------------|----------|
| `cluster_id` | ID du cluster MKS OVH | non |
| `cluster_name` | Nom du cluster MKS | non |
| `cluster_status` | Statut du cluster (READY après convergence) | non |
| `cluster_endpoint` | Endpoint API server MKS | oui |
| `client_certificate` | Certificat client MKS (PEM) | oui |
| `client_key` | Clé client MKS (PEM) | oui |
| `cluster_ca_certificate` | CA certificate MKS (PEM) | oui |
| `kubeconfig` | Kubeconfig complet | oui |
| `kubeconfig_command` | Commande pour exporter le kubeconfig | non |
| `region` | Région OVH du déploiement | non |
| `node_count` | Nœuds désirés sur le pool principal | non |
| `gpu_pool_enabled` | Node pool GPU provisionné ? | non |
| `aisia_hardware_profile` | Profil matériel du pool principal (ex. `h100-x8`), valeur de `AISIA_HARDWARE_PROFILE` | non |
| `aisia_env` | Map d'environnement à passer en `extra_env` à la stack AISIA (`AISIA_HARDWARE_PROFILE`) | non |
| `gpu_pools` | Pools GPU déclarés : profil, type d'instance, GPUs, VRAM, nœuds, liens doc et prix | non |
| `gpu_pricing_urls` | Page de prix officielle du fournisseur par pool (aucun montant dans le module) | non |
| `gpu_model_store_path` | Chemin des modèles sur les nœuds GPU (disque local, jamais NFS) | non |

## GPU : modèles à poids ouverts en local (v6.14.50)

Le module sait provisionner des pools de nœuds GPU **optionnels** pour exécuter localement les modèles à poids ouverts d'AISIA (Ollama, vLLM), des plus petits aux plus grands (multi-GPU). `gpu_pools = {}` (défaut) ne crée **aucune** ressource GPU. Substrats couverts : MKS (racine) et `modules/swarm`. L'ancien couple `gpu_enabled` / `gpu_*` (pool unique) est conservé tel quel.

Catalogue des types d'instance, relu sur la documentation officielle du fournisseur le 2026-12-04. Une combinaison absente est **refusée au plan** avec la liste des profils offerts : aucun type non vérifié n'est proposé.

| GPU | GPUs par nœud | Profil AISIA | Type d'instance | Source |
|-----|---------------|--------------|-----------------|--------|
| NVIDIA L4 | 1 | `l4-x1` | `l4-90` | [doc](https://www.ovhcloud.com/en/public-cloud/gpu/) |
| NVIDIA L4 | 2 | `l4-x2` | `l4-180` | [doc](https://www.ovhcloud.com/en/public-cloud/gpu/) |
| NVIDIA L4 | 4 | `l4-x4` | `l4-360` | [doc](https://www.ovhcloud.com/en/public-cloud/gpu/) |
| NVIDIA L40S | 1 | `l40s-x1` | `l40s-90` | [doc](https://www.ovhcloud.com/en/public-cloud/gpu/) |
| NVIDIA L40S | 2 | `l40s-x2` | `l40s-180` | [doc](https://www.ovhcloud.com/en/public-cloud/gpu/) |
| NVIDIA L40S | 4 | `l40s-x4` | `l40s-360` | [doc](https://www.ovhcloud.com/en/public-cloud/gpu/) |
| NVIDIA A100 80 Go | 1 | `a100-80g-x1` | `a100-180` | [doc](https://www.ovhcloud.com/en/public-cloud/gpu/) |
| NVIDIA A100 80 Go | 2 | `a100-80g-x2` | `a100-360` | [doc](https://www.ovhcloud.com/en/public-cloud/gpu/) |
| NVIDIA A100 80 Go | 4 | `a100-80g-x4` | `a100-720` | [doc](https://www.ovhcloud.com/en/public-cloud/gpu/) |
| NVIDIA H100 | 1 | `h100-x1` | `h100-380` | [doc](https://www.ovhcloud.com/en/public-cloud/gpu/) |
| NVIDIA H100 | 2 | `h100-x2` | `h100-760` | [doc](https://www.ovhcloud.com/en/public-cloud/gpu/) |
| NVIDIA H100 | 4 | `h100-x4` | `h100-1520` | [doc](https://www.ovhcloud.com/en/public-cloud/gpu/) |
| NVIDIA H200 | 8 | `h200-x8` | `h200-1920` | [doc](https://www.ovhcloud.com/en/public-cloud/gpu/) |

**Classes absentes chez ce fournisseur :** A10G (OVHcloud vend des A10, autre GPU, non retenu), A100 40 Go et MI300X : aucune offre. H200 : 8 GPU seulement ; H100 : jusqu'à 4 GPU (pas de 8× H100).

### Variables

| Variable | Rôle |
|----------|------|
| `gpu_pools` | Map `nom => { gpu_class, gpu_count, node_count, … }`. `gpu_class` : `l4`, `a10g`, `l40s`, `a100-40g`, `a100-80g`, `h100`, `h200`, `mi300x` ; `gpu_count` : 1, 2, 4 ou 8 ; `node_count` : nombre de nœuds ; `min_nodes` / `max_nodes` (MKS uniquement, absents de `modules/swarm`) : bornes de l'autoscaling, `min_nodes = 0` = mise à l'échelle à zéro. Ce module n'accepte ni `model_disk_gb` (le disque local est imposé par le flavor OVHcloud) ni `spot` : les renseigner provoque une erreur de type. |
| `primary_gpu_pool` | Pool dont le profil est exporté dans `AISIA_HARDWARE_PROFILE` (défaut : premier pool par ordre alphabétique). |

Mise à l'échelle à zéro : MKS : `min_nodes = 0` (autoscale). Swarm : `node_count = 0` = pool sans nœud.

### Pilotes, toolkit et runtime

MKS : pilotes, toolkit et device plugin à installer dans le cluster (NVIDIA GPU Operator) : NON PROUVÉ par ce module. Swarm : image Ubuntu 24.04 + `ubuntu-drivers install --gpgpu` par cloud-init, puis NVIDIA Container Toolkit ; flavors multi-GPU NVLink (H100/H200) : `nvidia-fabricmanager` peut être requis, NON PROUVÉ.

### Placement et profil matériel

Le profil `<classe>-x<n>` (ex. `h100-x8`, `l4-x1`) est la valeur de **`AISIA_HARDWARE_PROFILE`**. La sortie `aisia_env` la fournit à la stack : `extra_env = module.<cluster>.aisia_env` sur `terraform-aisia-cluster` ou `terraform-aisia-swarm`.

Étiquettes posées sur les nœuds GPU (à cibler dans les contraintes de placement des services Ollama et vLLM) :

| Substrat | Étiquettes |
|----------|------------|
| Kubernetes | `aisia_pool=gpu`, `aisia_gpu=yes`, `aisia_gpu_class`, `aisia_gpu_count`, `aisia_gpu_vendor`, `aisia_hardware_profile`, `aisia_ollama_cloud=yes`, `aisia_vllm=yes` (clés avec soulignés) ; taint `nvidia.com/gpu=present:NoSchedule` (`amd.com/gpu` pour MI300X). |
| Swarm | Étiquettes **moteur** posées par cloud-init (`engine.labels.aisia.*`) ; étiquettes **de nœud** (`node.labels.aisia.gpu`, `aisia.gpu_class`, `aisia.gpu_count`, `aisia.gpu_vendor`, `aisia.hardware_profile`, `aisia.ollama_cloud=yes`, `aisia.vllm=yes`) à poser depuis un manager avec les commandes de la sortie `gpu_swarm_label_commands` après le join. |

### Stockage des modèles

Les modèles vivent sur le **disque local du nœud** (`/var/lib/aisia/models`, sortie `gpu_model_store_path`), jamais sur NFS/NAS : les datastores et les poids actifs restent sur disque local, conformément à la règle de localité du projet.

### Coût

Aucun prix n'est stocké dans ce module (il dépend de la région, du contrat et du moment). La sortie `gpu_pricing_urls` renvoie, par pool, la page de prix officielle : https://www.ovhcloud.com/en/public-cloud/prices/

### Exemples

- `examples/gpu-small` : 1× L4 ;
- `examples/gpu-large` : 4× H100 (OVHcloud n'offre pas 8× H100).

### Ce qu'un `validate` ne prouve pas

Quota GPU du compte, disponibilité du type dans la région/zone, pilote réellement chargé (`nvidia-smi -L` sur le nœud) et placement effectif des services. Quota Public Cloud par région et par flavor GPU, à demander au support OVHcloud ; disponibilité des flavors sur MKS par région à contrôler.

## Prérequis

- OpenTofu >= 1.5 ou Terraform >= 1.5
- Provider `ovh/ovh ~> 0.50`
- Credentials OVH via env vars `OVH_APPLICATION_KEY` / `OVH_APPLICATION_SECRET` / `OVH_CONSUMER_KEY`
- Projet OVH Public Cloud existant (`service_name`)
- Module `aisia-foundation/cluster/aisia`, à la même version que ce module (voir « Usage »), pour déployer l'application

## Licence

[Mozilla Public License 2.0](LICENSE) — Copyright (c) 2026 AISIA (Sébastien Lambert).

## Référence des variables & sorties (auto-générée)

<!-- BEGIN_TF_DOCS -->
### Inputs (parité `variables.tf`)

| Name | Type | Default | Description |
|------|------|---------|-------------|
| `org_id` | `string` | `—` | Identifiant de l'organisation AISIA (tenant). |
| `service_key` | `string` | `—` | Brique déployée (C1..C11). |
| `runtime_kind` | `string` | `"compute"` | edge | compute | compute-gpu | data | ops | security. |
| `substrate` | `string` | `"k8s"` | Substrat cible. Ce module provisionne le substrat 'k8s' (OVH MKS). |
| `profile` | `string` | `"S"` | Profil de dimensionnement (S | M | L | XL). |
| `node_count` | `number` | `1` | Nombre de nœuds workers (desired_nodes du node pool principal). |
| `instance_flavor` | `string` | `"b2-7"` | Flavor OVH des nœuds MKS (b2-7 = 2 vCPU / 7 GB RAM ; prod : b3-8, c3-8). |
| `image_registry` | `string` | `"registry.aisia.fr"` | Registry des images AISIA (utilisé pour le tagging ; app deployée via terraform-aisia-cluster). |
| `image_tag` | `string` | `"v6.14.52"` | Tag d'image AISIA à déployer (ex. v6.14.52). |
| `domain` | `string` | `""` | Domaine custom de l'org (vide = *.aisia.fr). |
| `tier` | `string` | `"saas"` | Offre tarifaire AISIA (saas | baas | paas). |
| `gpu_enabled` | `bool` | `false` | Provisionner un node pool GPU (flavor gpu_flavor par défaut). |
| `service_name` | `string` | `—` | ID du projet OVH Public Cloud (service_name MKS, requis). |
| `region` | `string` | `"GRA11"` | Région OVH MKS (EU-WEST-PAR pour 3AZ ; GRA11, SBG5 pour mono-AZ). |
| `cluster_name` | `string` | `"aisia-ovh"` | Nom logique du cluster MKS (préfixe des ressources). |
| `kube_version` | `string` | `""` | Version Kubernetes MKS (vide = dernière version supportée par OVH). |
| `node_pool_autoscale` | `bool` | `false` | Activer l'autoscaling du node pool principal. |
| `node_pool_min_nodes` | `number` | `1` | Borne min du node pool si autoscale activé. |
| `node_pool_max_nodes` | `number` | `3` | Borne max du node pool si autoscale activé. |
| `gpu_flavor` | `string` | `"t1-45"` | Flavor GPU OVH pour le pool d'inférence optionnel (t1-45, t2-45, a10-45). |
| `gpu_pools` | `map(object({` | `{}` | Pools de nœuds GPU optionnels pour exécuter localement les modèles à poids ouverts : map nom du pool vers définition (gpu_class, gpu_count, node_count, disque des modèles…). Vide = aucun GPU, aucun coût. Le profil <classe>-x<n> est exporté dans AISIA_HARDWARE_PROFILE. |
| `primary_gpu_pool` | `string` | `""` | Pool dont le profil matériel est exporté dans AISIA_HARDWARE_PROFILE (sortie `aisia_env`). Vide = premier pool par ordre alphabétique. |

### Outputs (parité `outputs.tf`)

| Name | Description |
|------|-------------|
| `cluster_id` | ID du cluster MKS OVH. |
| `cluster_name` | Nom du cluster MKS OVH. |
| `cluster_status` | Statut du cluster MKS (READY attendu après convergence). |
| `cluster_endpoint` | Endpoint du control plane MKS (API server). |
| `client_certificate` | Certificat client MKS (PEM). |
| `client_key` | Clé client MKS (PEM). |
| `cluster_ca_certificate` | CA certificate MKS (PEM). |
| `kubeconfig` | Kubeconfig complet du cluster MKS (sensible — stocker dans un secret). |
| `kubeconfig_command` | Commande pour exporter le kubeconfig depuis l'output Terraform. |
| `region` | Région OVH MKS du déploiement. |
| `node_count` | Nombre de nœuds désirés sur le pool principal. |
| `gpu_pool_enabled` | Un node pool GPU a-t-il été provisionné ? |
| `aisia_hardware_profile` | Profil matériel AISIA du pool principal (ex. h100-x8), vide sans pool GPU. Valeur de AISIA_HARDWARE_PROFILE. |
| `aisia_env` | Variables d'environnement à passer à la stack AISIA (extra_env de terraform-aisia-cluster / terraform-aisia-swarm) : AISIA_HARDWARE_PROFILE. Vide sans pool GPU. |
| `gpu_pools` | Pools GPU déclarés : profil, type d'instance fournisseur, GPUs par nœud, VRAM par GPU, nombre de nœuds et liens (documentation, prix officiel). |
| `gpu_pricing_urls` | Page de prix officielle du fournisseur par pool GPU. Aucun prix n'est stocké dans ce module : le tarif dépend de la région, du contrat et du moment. |
| `gpu_model_store_path` | Chemin des modèles sur les nœuds GPU (disque local, jamais NFS). |
<!-- END_TF_DOCS -->

<!-- TF-MODULE-DOCS:09_publications -->
## Documentation AISIA

- **Documentation produit** : [aisia.fr/docs](https://aisia.fr/docs)
- **Référence API** : [aisia.fr/docs/api](https://aisia.fr/docs/api)
- **Provider Terraform** : [aisia-foundation/aisia](https://registry.terraform.io/providers/aisia-foundation/aisia/latest/docs)
- **Guide d'implémentation** : [getting-started](https://registry.terraform.io/providers/aisia-foundation/aisia/latest/docs/guides/getting-started)
- **Version du module** : **v6.14.52**

<!-- TF-REGISTRY-STATUS -->
## Version et registre public

Cette page documente la version **v6.14.52**, commune au provider et aux modules. La page du registre indique la dernière version publiée.

| Artefact | Registre public |
|----------|-----------------|
| Provider `aisia-foundation/aisia` | [page du registre](https://registry.terraform.io/providers/aisia-foundation/aisia/latest/docs) |
| Module `terraform-aisia-cluster` (`aisia-foundation/cluster/aisia`) | [page du registre](https://registry.terraform.io/modules/aisia-foundation/cluster/aisia/latest) |
| Module `terraform-aisia-swarm` (`aisia-foundation/swarm/aisia`) | [page du registre](https://registry.terraform.io/modules/aisia-foundation/swarm/aisia/latest) |
| Module `terraform-aws-aisia` (`aisia-foundation/aisia/aws`) | [page du registre](https://registry.terraform.io/modules/aisia-foundation/aisia/aws/latest) |
| Module `terraform-azure-aisia` (`aisia-foundation/aisia/azure`) | [page du registre](https://registry.terraform.io/modules/aisia-foundation/aisia/azure/latest) |
| Module `terraform-google-aisia` (`aisia-foundation/aisia/google`) | [page du registre](https://registry.terraform.io/modules/aisia-foundation/aisia/google/latest) |
| Module `terraform-ovh-aisia` (`aisia-foundation/aisia/ovh`) | [page du registre](https://registry.terraform.io/modules/aisia-foundation/aisia/ovh/latest) |
| Module `terraform-scaleway-aisia` (`aisia-foundation/aisia/scaleway`) | [page du registre](https://registry.terraform.io/modules/aisia-foundation/aisia/scaleway/latest) |

Une version publiée ne dit pas que le produit est complet.

**Niveau de preuve** : seuls `terraform validate` et `terraform plan` sont visés par la preuve ; **aucun `apply` réel** n'a été exécuté sur un cloud (un `apply` sur AWS, Azure et Google est décidé depuis le 2026-11-30 et attend les comptes et le plafond de dépense du fondateur). Preuve reproductible : `scripts/ops/terraform_plan_proof.py --execute` (rapport daté par exemple de module ; un `plan` non rejoué ou qui exige des identifiants reste NON TESTÉ ou ÉCHOUÉ, jamais présenté comme réussi).

