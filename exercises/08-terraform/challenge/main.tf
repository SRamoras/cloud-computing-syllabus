# The cluster of the voting app: 2 nodes, Calico for the NetworkPolicies and
# local-path storage for PostgreSQL.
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

resource "minikube_cluster" "main" {
  cluster_name = "app"
  driver       = "docker"
  nodes        = 2
  cni          = "calico"
  cpus         = "2"
  memory       = "2048mb"

  # default-storageclass is left out on purpose: its volumes are not tied to a
  # node, so on 2 nodes a database could restart without its data.
  addons = [
    "storage-provisioner-rancher",
  ]

  # Terraform refuses any plan that would delete the cluster.
  lifecycle {
    prevent_destroy = true
  }
}

# The resource was called minikube_cluster.app. Without this block, Terraform
# would delete that one and create minikube_cluster.main.
moved {
  from = minikube_cluster.app
  to   = minikube_cluster.main
}

output "host" {
  description = "Address of the cluster API server."
  value       = minikube_cluster.main.host
}

output "client_certificate" {
  description = "Client certificate used to authenticate to the cluster."
  value       = minikube_cluster.main.client_certificate
  sensitive   = true
}

output "client_key" {
  description = "Private key of the client certificate."
  value       = minikube_cluster.main.client_key
  sensitive   = true
}

output "cluster_ca_certificate" {
  description = "CA certificate that signs the certificate of the API server."
  value       = minikube_cluster.main.cluster_ca_certificate
  sensitive   = true
}
