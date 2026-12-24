# The voting app, from the local chart, and the two passwords it needs.

# The passwords are also in the state, in plain text: it must not be committed.
resource "random_password" "app" {
  for_each = toset(["db", "redis"])

  length  = 24
  special = false
}

resource "kubernetes_secret_v1" "app" {
  for_each = random_password.app

  metadata {
    name      = each.key
    namespace = kubernetes_namespace_v1.app.metadata[0].name
  }

  data = {
    password = each.value.result
  }
}

resource "helm_release" "voting" {
  name      = "voting"
  chart     = "${path.module}/../../chart/voting"
  namespace = kubernetes_namespace_v1.app.metadata[0].name

  # apply only ends when every Pod is ready, and fails after 5 minutes.
  wait    = true
  timeout = 300

  values = [yamlencode({
    images = {
      vote = var.vote_version
    }
    vote = {
      replicas = var.vote_replicas
    }
    secrets = {
      for name, secret in kubernetes_secret_v1.app : name => secret.metadata[0].name
    }
    gatewayNamespace = kubernetes_namespace_v1.gateway.metadata[0].name
  })]

  # The chart has a Gateway and HTTPRoutes, and Envoy Gateway installs those
  # types. On destroy the order is reversed: the app goes first.
  depends_on = [helm_release.envoy_gateway]
}
