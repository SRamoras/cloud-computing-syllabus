# The cluster of the voting app, one for each workspace: Calico for the
# NetworkPolicies and local-path storage for PostgreSQL.
terraform {
  required_version = "~> 1.17.0"

  required_providers {
    minikube = {
      source  = "scott-the-programmer/minikube"
      version = "~> 0.8.0"
    }
  }
}

provider "minikube" {
  kubernetes_version = "v1.37.2"
}

resource "minikube_cluster" "app" {
  cluster_name = "app-${terraform.workspace}"
  driver       = "docker"
  nodes        = local.nodes
  cni          = "calico"
  cpus         = tostring(var.cpus)
  memory       = "${var.memory_mb}mb"

  # default-storageclass is left out on purpose: its volumes are not tied to a
  # node, so on 2 nodes a database could restart without its data.
  addons = [
    "storage-provisioner-rancher",
  ]

  lifecycle {
    # Checked on every plan. If it is false, the plan stops with an error.
    precondition {
      condition     = terraform.workspace != "prod" || local.nodes >= 2
      error_message = "prod needs at least 2 nodes, and this plan has ${local.nodes}: with a single node, one failure stops the whole app."
    }
  }
}

# Only a warning: prod works with less memory, but it is worth a look.
check "prod_memory" {
  assert {
    condition     = terraform.workspace != "prod" || var.memory_mb >= 4096
    error_message = "prod should have at least 4096 MB of memory per node, and this plan has ${var.memory_mb}."
  }
}
