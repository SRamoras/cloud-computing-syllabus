# Challenge 09 — Refuse an unsafe production

The configuration of exercise 09, with two files changed:

| File | What changed |
|---|---|
| `locals.tf` | New environment `prod`, with 2 nodes. |
| `main.tf` | A `precondition` in the cluster: `prod` needs at least 2 nodes. A `check` that warns when `prod` has less than 4096 MB per node. |

The task asks for one of the two. I used the `precondition` for the rule that must stop the plan, and added the `check` to compare them.

## Run it

From the root of the repository. Only `plan` is needed, so no cluster is created:

```bash
cd exercises/09-workspaces/challenge
terraform init
terraform workspace select -or-create dev
terraform workspace select -or-create prod
```

## Results

| Workspace | Command | Nodes | Result |
|---|---|---|---|
| `dev` | `terraform plan` | 1 | passes |
| `prod` | `terraform plan` | 2 | passes, with the warning about memory |
| `prod` | `terraform plan -var memory_mb=4096` | 2 | passes, no warning |
| `prod` | `terraform plan -var nodes=1` | 1 | **fails** (`precondition`) |
| `prod` | `terraform plan -var nodes=5` | 5 | **fails** (`validation`) |

`dev`, with 1 node:

```
$ terraform workspace select dev
$ terraform plan
...
Plan: 1 to add, 0 to change, 0 to destroy.
```

`prod`, with 1 node. The exit code is 1:

```
$ terraform workspace select prod
$ terraform plan -var nodes=1
Planning failed. Terraform encountered an error while generating this plan.
...
Error: Resource precondition failed

  on main.tf line 35, in resource "minikube_cluster" "app":
  35:       condition     = terraform.workspace != "prod" || local.nodes >= 2
    ├────────────────
    │ local.nodes is 1
    │ terraform.workspace is "prod"

prod needs at least 2 nodes, and this plan has 1: with a single node, one
failure stops the whole app.
```

`prod`, with the values of the map. The `check` complains, but there is a plan and the exit code is 0:

```
$ terraform plan
...
Plan: 1 to add, 0 to change, 0 to destroy.
...
Warning: Check block assertion failed

  on main.tf line 44, in check "prod_memory":
  44:     condition     = terraform.workspace != "prod" || var.memory_mb >= 4096
    ├────────────────
    │ terraform.workspace is "prod"
    │ var.memory_mb is 2048

prod should have at least 4096 MB of memory per node, and this plan has 2048.
```

`prod`, with 5 nodes. This error is from the variable:

```
$ terraform plan -var nodes=5
...
Error: Invalid value for variable
...
nodes must be a whole number between 1 and 3.

This was checked by the validation rule at variables.tf:6,3-13.
```

## `validation`, `precondition` and `check`

| | `validation` | `precondition` | `check` |
|---|---|---|---|
| Where it is written | in a `variable` | in the `lifecycle` of a resource or data source, or in an `output` | in its own block |
| Question it answers | Is this value acceptable? | Is it safe to create or change this resource? | Is everything as it should be? |
| When it runs | at the start of the plan, before the resources | before the plan of that resource, and again on `apply` if a value was not known yet | at the end of `plan` and of `apply` |
| If it is false | **stops** the run | **stops** the run | **only warns** |

- **`validation`** is for values that are always wrong, in any environment: 5 nodes, or half a CPU.
- **`precondition`** is for a rule that depends on more than one input. `nodes = 1` is a good value in `dev` and a bad one in `prod`. It also sees the final value: here the number of nodes can come from the variable or from the map in `locals.tf`, and a validation of `var.nodes` would miss a wrong number in the map.
- **`check`** is for what is worth knowing but should not block the work, such as a recommendation or a test that the app answers after `apply`.

That is why a `check` was not enough for task 2: `plan` would show a warning and `apply` would create the unsafe cluster anyway.

The rule only protects against mistakes. Whoever can edit the code can remove it.

## AI usage

I used Claude Code (Anthropic). It did this challenge: it changed `locals.tf` and `main.tf`, ran the plans and wrote this README. I have not changed what it wrote.
