output "namespace" {
  description = "Namespace of the voting app."
  value       = kubernetes_namespace_v1.app.metadata[0].name
}

output "service_account" {
  description = "Full name of the read-only ServiceAccount, for kubectl auth can-i --as."
  value       = "system:serviceaccount:${kubernetes_service_account_v1.pod_reader.metadata[0].namespace}:${kubernetes_service_account_v1.pod_reader.metadata[0].name}"
}
