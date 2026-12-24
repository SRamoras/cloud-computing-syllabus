# Exercise 08 — The cluster as code

`main.tf` declares the cluster `app` of the voting app: docker driver, 2 nodes, Calico and the addon `storage-provisioner-rancher`. `.terraform.lock.hcl` is committed. The state is not, because it holds the cluster certificates in plain text.

## Task 1 — Create the cluster

From the root of the repository. All the commands below run in this folder:

```
$ cd exercises/08-terraform/exercise
$ terraform init
$ terraform fmt -check
$ terraform validate
$ terraform plan
$ terraform apply
...
Apply complete! Resources: 1 added, 0 changed, 0 destroyed.

$ kubectl get nodes
NAME      STATUS   ROLES           AGE     VERSION
app       Ready    control-plane   5m18s   v1.37.2
app-m02   Ready    <none>          32s     v1.37.2
```

`default-storageclass` is not enabled, and `local-path` is the only default StorageClass:

```
$ minikube addons list -p app | grep -E 'default-storageclass|rancher'
│ default-storageclass        │ app     │ disabled   │ Kubernetes                             │
│ storage-provisioner-rancher │ app     │ enabled ✅ │ 3rd party (Rancher)                    │

$ kubectl get storageclass
NAME                   PROVISIONER                RECLAIMPOLICY   VOLUMEBINDINGMODE      ALLOWVOLUMEEXPANSION   AGE
local-path (default)   rancher.io/local-path      Delete          WaitForFirstConsumer   false                  4m49s
standard               k8s.io/minikube-hostpath   Delete          Immediate              false                  4m49s
```

## Task 2 — Outputs

```
$ terraform output
client_certificate = <sensitive>
client_key = <sensitive>
cluster_ca_certificate = <sensitive>
host = "https://127.0.0.1:63223"
```

`sensitive` only hides the values on the screen. They are still in the state in plain text.

## Task 4 — Change the memory

`memory` changed from `"2048mb"` to `"3072mb"`:

```
$ terraform plan
...
  # minikube_cluster.app must be replaced
-/+ resource "minikube_cluster" "app" {
...
      ~ memory                     = "2048mb" -> "3072mb" # forces replacement
...
    }

Plan: 1 to add, 0 to change, 1 to destroy.
```

The change is made **by replacement**: `-/+` means that Terraform destroys the cluster and creates it again, and `# forces replacement` shows the argument that causes it. Everything in the cluster would be lost: the app, the Secrets and the votes. The plan was not applied. `cpus` and `nodes` were planned too, and both also force a replacement.

## Task 4 — Destroy

```
$ terraform destroy
...
Destroy complete! Resources: 1 destroyed.

$ minikube profile list
┌─────────┬────────┬────────────┬──────────────┬─────────┬────────┬───────┬────────────────┬────────────────────┐
│ PROFILE │ DRIVER │  RUNTIME   │      IP      │ VERSION │ STATUS │ NODES │ ACTIVE PROFILE │ ACTIVE KUBECONTEXT │
├─────────┼────────┼────────────┼──────────────┼─────────┼────────┼───────┼────────────────┼────────────────────┤
│ lab     │ docker │ containerd │ 192.168.49.2 │ v1.37.0 │ OK     │ 2     │                │                    │
└─────────┴────────┴────────────┴──────────────┴─────────┴────────┴───────┴────────────────┴────────────────────┘
```

The cluster `app` is gone. `lab` is the cluster of sessions 04 to 07, which was not created by Terraform, so `destroy` does not touch it.

`destroy` left an empty Docker network called `app`, removed with `docker network rm app`.

## AI usage

I used Claude Code (Anthropic).

- **What it did:** it wrote `main.tf`, `.gitignore` and this README, and ran `apply`, the plans and `destroy`.
- **What I did:** I asked for the work and read its explanation of the plan and of the replacement.
- **What I changed:** nothing in the files it wrote.
