# Terraform >= 1.7. Fournisseurs simulés, sans identifiant ni ressource réelle.
mock_provider "ovh" {
  mock_resource "ovh_cloud_project_kube" {
    defaults = {
      kubeconfig_attributes = [{}]
    }
  }
}
mock_provider "random" {}

variables {
  org_id       = "acme"
  service_key  = "C1"
  node_count   = 2
  service_name = "test-project"
}

run "capacity_without_gpu" {
  command = plan
  assert {
    condition     = ovh_cloud_project_kube_nodepool.primary.desired_nodes == 2 && length(ovh_cloud_project_kube_nodepool.gpu_pool) == 0
    error_message = "Le plan doit respecter la capacité demandée et ne créer aucun pool GPU par défaut."
  }
}

# État éphémère de terraform test, fournisseurs simulés exclusivement.
run "simulate_provisioning" {
  command = apply
  assert {
    condition     = ovh_cloud_project_kube_nodepool.primary.desired_nodes == 2 && length(ovh_cloud_project_kube_nodepool.gpu_pool) == 0
    error_message = "Le plan doit respecter la capacité demandée et ne créer aucun pool GPU par défaut."
  }
}

run "resize" {
  command = plan
  variables { node_count = 3 }
  assert {
    condition     = ovh_cloud_project_kube_nodepool.primary.desired_nodes == 3
    error_message = "Le redimensionnement doit suivre node_count."
  }
}

run "reject_fractional_capacity" {
  command = plan
  variables { node_count = 1.5 }
  expect_failures = [var.node_count]
}

run "reject_negative_capacity" {
  command = plan
  variables { node_count = -1 }
  expect_failures = [var.node_count]
}

run "reject_fractional_gpu_nodes" {
  command = plan
  variables {
    gpu_pools = { test = { gpu_class = "l4", node_count = 1.5 } }
  }
  expect_failures = [var.gpu_pools]
}

run "reject_fractional_gpu_minimum" {
  command = plan
  variables {
    gpu_pools = { test = { gpu_class = "l4", min_nodes = 0.5 } }
  }
  expect_failures = [var.gpu_pools]
}

run "reject_fractional_gpu_maximum" {
  command = plan
  variables {
    gpu_pools = { test = { gpu_class = "l4", max_nodes = 1.5 } }
  }
  expect_failures = [var.gpu_pools]
}

run "reject_inconsistent_scaling_bounds" {
  command = plan
  variables {
    node_pool_autoscale = true
    node_pool_min_nodes = 3
    node_pool_max_nodes = 5
    node_count          = 2
  }
  expect_failures = [ovh_cloud_project_kube_nodepool.primary]
}

run "reject_fractional_scaling_limits" {
  command = plan
  variables {
    node_pool_autoscale = true
    node_pool_max_nodes = 2.5
  }
  expect_failures = [var.node_pool_max_nodes]
}
