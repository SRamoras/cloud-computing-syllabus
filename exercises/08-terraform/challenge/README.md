# Challenge 08 — Change the code without destroying the cluster

`main.tf` is the one of exercise 08 in its final state: the resource is called `minikube_cluster.main`, it has `prevent_destroy`, and a `moved` block says what its old name was.

To repeat the steps from the beginning, start with the resource called `minikube_cluster.app` and without the `moved` block. From the root of the repository:

```bash
cd exercises/08-terraform/challenge
terraform init
terraform apply
```

## Task 1 — `prevent_destroy`

```
$ terraform destroy
...
Plan: 0 to add, 0 to change, 1 to destroy.
...
Error: Instance cannot be destroyed

  on main.tf line 18:
  18: resource "minikube_cluster" "app" {

Resource minikube_cluster.app has lifecycle.prevent_destroy set, but the plan
calls for this resource to be destroyed. To avoid this error and continue
with the plan, either disable lifecycle.prevent_destroy or reduce the scope
of the plan using the -target option.
```

Terraform stops before it asks for confirmation, and the cluster keeps running.

## Task 2 — Rename the resource

Only the name changes, `minikube_cluster.app` to `minikube_cluster.main`, also in the outputs:

```
$ terraform plan -out rename.tfplan
...
  # minikube_cluster.app will be destroyed
  # (because minikube_cluster.app is not in configuration)
...
  # minikube_cluster.main will be created
...
Plan: 1 to add, 0 to change, 1 to destroy.
```

For Terraform the name is the identity of the resource: one disappeared from the code and another one is new.

**`prevent_destroy` did not stop this plan.** The rule is written inside the resource block, and the block of `minikube_cluster.app` is no longer in the code, so the rule went with it. The same happens if someone deletes the whole block. It protects against `destroy` and against changes that force a replacement, not against removing the code.

With the `moved` block:

```hcl
moved {
  from = minikube_cluster.app
  to   = minikube_cluster.main
}
```

```
$ terraform plan -out moved.tfplan
minikube_cluster.main: Refreshing state... [id=app]

Terraform will perform the following actions:

  # minikube_cluster.app has moved to minikube_cluster.main
    resource "minikube_cluster" "main" {
        id                         = "app"
        # (94 unchanged attributes hidden)
    }

Plan: 0 to add, 0 to change, 0 to destroy.
```

Applying it only changes the name in the state:

```
$ terraform apply moved.tfplan
Apply complete! Resources: 0 added, 0 changed, 0 destroyed.

$ terraform state list
minikube_cluster.main

$ terraform plan
No changes. Your infrastructure matches the configuration.
```

## Task 3 — Read a saved plan with `jq`

The two plans saved in task 2. First the rename without `moved`:

```
$ terraform show -json rename.tfplan | jq -r '.resource_changes[] | select(.change.actions != ["no-op"]) | "\(.address)\t\(.change.actions | join(","))"'
minikube_cluster.app	delete
minikube_cluster.main	create
```

Then with `moved`, where the list of addresses is empty:

```
$ terraform show -json moved.tfplan | jq -c '[.resource_changes[] | select(.change.actions != ["no-op"]) | .address]'
[]

$ terraform show -json moved.tfplan | jq -c '.resource_changes[] | {address, previous_address, actions: .change.actions}'
{"address":"minikube_cluster.main","previous_address":"minikube_cluster.app","actions":["no-op"]}
```

The filter on `no-op` is needed because `resource_changes` also lists the resources that stay the same.

This is useful in a pipeline: it can refuse a plan when any action is `delete`, which also catches the rename that `prevent_destroy` missed. And `terraform apply <file>` runs exactly the plan that was checked. Saved plans are not committed (`*.tfplan` is in `.gitignore`), because they hold the cluster certificates.

## Clean up

`prevent_destroy` also blocks this, so change it to `false` first:

```bash
terraform destroy
docker network rm app     # destroy leaves this empty network behind
```

## AI usage

I used Claude Code (Anthropic). It did this challenge: it changed `main.tf`, created the cluster, ran the plans, destroyed the cluster and wrote this README. I have not changed what it wrote.
