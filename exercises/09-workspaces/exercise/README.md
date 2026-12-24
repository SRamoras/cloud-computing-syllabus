# Exercise 09 — Two environments from the same code

| File | What it has |
|---|---|
| `main.tf` | The Terraform and provider versions, and the cluster. |
| `locals.tf` | The map `environments`, with one line for each workspace. |
| `variables.tf` | `nodes`, `cpus` and `memory_mb`, each with a description and a validation. |
| `outputs.tf` | `host`, and the certificates marked `sensitive`. |

The cluster name is `app-${terraform.workspace}`. The number of nodes comes from the map, and `-var nodes=<n>` replaces it. To add an environment, add one line to the map.

A workspace without an entry in the map fails, `default` included, so select one before `validate`, `plan` or `apply`. From the root of the repository:

```bash
cd exercises/09-workspaces/exercise
terraform init
terraform workspace select -or-create dev
terraform apply
```

## Task 1 — Validation

```
$ terraform plan -var nodes=5
...
Error: Invalid value for variable
...
nodes must be a whole number between 1 and 3.
```

## Task 3 — dev

```
$ terraform workspace select dev
$ terraform apply
...
Apply complete! Resources: 1 added, 0 changed, 0 destroyed.

$ terraform workspace list
  default
* dev
  staging

$ kubectl get nodes
NAME      STATUS   ROLES           AGE   VERSION
app-dev   Ready    control-plane   35s   v1.37.2

$ terraform destroy
...
Destroy complete! Resources: 1 destroyed.
```

## Task 3 — staging

```
$ terraform workspace select staging
$ terraform apply
...
Apply complete! Resources: 1 added, 0 changed, 0 destroyed.

$ terraform workspace list
  default
  dev
* staging

$ kubectl get nodes
NAME              STATUS   ROLES           AGE   VERSION
app-staging       Ready    control-plane   40s   v1.37.2
app-staging-m02   Ready    <none>          26s   v1.37.2

$ terraform destroy
...
Destroy complete! Resources: 1 destroyed.
```

In both clusters `local-path` was the only default StorageClass. The addon `default-storageclass` was reported as enabled in `app-dev` and disabled in `app-staging`, although the code does not enable it in either.

`destroy` left an empty Docker network called `app-staging`, removed with `docker network rm app-staging`.

## Task 4 — When a workspace per environment is not enough

Production. Workspaces only separate the state: the code, the backend and the credentials are the same. Whoever can change `dev` can also change production, and running `terraform destroy` in the wrong workspace is enough to delete it.

Instead, I would give production its own folder, with its own backend, account and credentials, and put the common code in a module that every environment uses. A mistake in `dev` then has no permission to reach production.

## AI usage

I used Claude Code (Anthropic).

- **What it did:** it wrote the Terraform files and this README, and created and destroyed both environments.
- **What I did:** I questioned how the files were organised, and we compared the options for the `locals`.
- **What I changed:** at my suggestion, the `locals` moved out of `main.tf`; they are now in `locals.tf`.
