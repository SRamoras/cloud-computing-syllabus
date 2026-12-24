# An identity that can only read Pods, and only in the namespace of the app.
resource "kubernetes_service_account_v1" "pod_reader" {
  metadata {
    name      = "pod-reader"
    namespace = kubernetes_namespace_v1.app.metadata[0].name
  }
}

resource "kubernetes_role_v1" "pod_reader" {
  metadata {
    name      = "pod-reader"
    namespace = kubernetes_namespace_v1.app.metadata[0].name
  }

  rule {
    api_groups = [""]
    resources  = ["pods"]
    verbs      = ["get", "list", "watch"]
  }
}

resource "kubernetes_role_binding_v1" "pod_reader" {
  metadata {
    name      = "pod-reader"
    namespace = kubernetes_namespace_v1.app.metadata[0].name
  }

  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "Role"
    name      = kubernetes_role_v1.pod_reader.metadata[0].name
  }

  subject {
    kind      = "ServiceAccount"
    name      = kubernetes_service_account_v1.pod_reader.metadata[0].name
    namespace = kubernetes_namespace_v1.app.metadata[0].name
  }
}
