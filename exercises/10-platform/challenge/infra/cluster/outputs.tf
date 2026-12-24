output "host" {
  description = "Address of the cluster API server."
  value       = minikube_cluster.app.host
}

output "client_certificate" {
  description = "Client certificate used to authenticate to the cluster."
  value       = minikube_cluster.app.client_certificate
  sensitive   = true
}

output "client_key" {
  description = "Private key of the client certificate."
  value       = minikube_cluster.app.client_key
  sensitive   = true
}

output "cluster_ca_certificate" {
  description = "CA certificate that signs the certificate of the API server."
  value       = minikube_cluster.app.cluster_ca_certificate
  sensitive   = true
}
