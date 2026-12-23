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
}
