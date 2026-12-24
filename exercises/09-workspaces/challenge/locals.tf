locals {
  # One entry per workspace. Adding an environment means adding one line here.
  # Any other workspace, "default" included, fails: it has no entry.
  environments = {
    dev     = { nodes = 1 }
    staging = { nodes = 2 }
    prod    = { nodes = 2 }
  }

  env   = local.environments[terraform.workspace]
  nodes = coalesce(var.nodes, local.env.nodes)
}
