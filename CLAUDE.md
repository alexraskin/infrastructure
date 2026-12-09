# CLAUDE.md

Guidance for Claude Code (claude.ai/code) working in this repository.

## What this is

An HA Kubernetes cluster on **Talos Linux**: 3 control plane nodes (embedded
etcd), 3 workers, 3 tainted database workers, as VMs on one Proxmox host
(`bunker`). Terraform creates the VMs *and* the cluster — Talos takes its whole
configuration through its own API, so there is no second configuration step.
Flux deploys everything in `apps/`.

## Where things live

| path | owns |
| --- | --- |
| `00-global/` | the AWS roles CI assumes over GitHub OIDC, one per GitHub environment, the organization's member accounts (`organization.tf`: one per app under the `workloads` OU, each with an SSO admin assignment and its own budget; removing one closes it), the SSM parameters every root reads its secrets from, IAM Identity Center (us-west-2), the account CloudTrail trail, and the `alexraskin.com` registration, its Route 53 zone and the zone-wide records (Fastmail, CAA), plus `raskin.de`'s records at Porkbun (`porkbun.tf`) |
| `modules/` | `github-oidc-role` — the role shape `00-global` stamps out per CI environment; `ssm-params` — one group of SecureStrings; `route53-records` — record sets in the zone, plus its DNSSEC signing for the root that owns it; `cloudtrail` — one free-tier management-events trail and its bucket; `porkbun-domain` — one Porkbun-registered domain's records, URL forwards and auto-renew; `acme-route53-user` — an IAM user that may only answer its own DNS-01 challenges (PVE, edge), called by `00-global`, `proxmox` (cluster names) and `edge` (edge names); the site and photography repos write their own |
| `terraform/proxmox/` | the nine VMs, the cluster, **and** the PVE host itself (ACME cert, storages, management bridge, nightly vzdump, the NFS LXC) |
| `terraform/oracle/` | the CNPG backup bucket (with the edge box, all that is left in OCI) |
| `terraform/tailscale/` | the tailnet policy file |
| `01-cloud-edge/` | the NixOS edge box — its own flake, mise config and Terraform root |
| `apps/base/` | one directory per workload, deployed by Flux |
| `apps/clusters/talos/` | the Flux Kustomizations that point at `apps/base/` |
| `talos/cilium-values.yaml` | CNI values, applied outside Flux |
| `scripts/` | `tf.sh` (every root's terraform), preflight, the NFS and nix helpers |
| `docs/` | runbooks (PVE 8→9, CNPG backups, the R2→OCI state move, the SOPS layout) |
| `secrets/` | gitignored — `talosconfig`, `age.key` (both identities), `kubeconfig` fodder |
| `02-dev-server/plex/` | a docker-compose stack, not deployed anywhere right now — Plex runs on the workstation, and Docker is deliberately off the PVE host |

## Commands

`mise` runs everything. Three configs: root (cluster), `apps/` (GitOps),
`01-cloud-edge/` (the edge). `mise trust` once per directory.

```bash
mise run preflight       # validate Proxmox token, node, datastores, VM IDs, IPs, capacity
mise run proxmox:plan|proxmox:apply   # terraform/proxmox — VMs, machine configs, bootstrap
mise run talosconfig     # write secrets/talosconfig from state
mise run kubeconfig      # write ./kubeconfig, pointed at the VIP
mise run cilium          # install/upgrade the CNI — REQUIRED within ~10min of bootstrap
mise run health|status   # talosctl health; kubectl get nodes + kube-system
mise run upgrade         # talosctl upgrade every node to the pinned talos_version
mise run upgrade-k8s     # kubernetes version, separately
mise run bootstrap       # proxmox:apply -> talosconfig -> kubeconfig -> cilium -> status
mise run tailscale:plan|tailscale:apply|tailscale:status   # tailnet policy (CI too)
mise run oracle:plan|oracle:apply|oracle:creds  # the CNPG backup bucket
mise run global:plan|global:apply     # 00-global — the CI roles
mise run global:roles    # the AWS_ROLE_ARN each GitHub environment wants
mise run nfs:status      # the NFS LXC
mise run proxmox:destroy # DESTRUCTIVE, and targeted on purpose — see the vault
mise run reset           # DESTRUCTIVE: talosctl reset every node
```

CI deploys the edge on a push to `main` under `01-cloud-edge/**`: a runner joins
the tailnet as `tag:ci` with a tailnet-lock-signed auth key and runs
`deploy.sh` over Tailscale SSH — no SSH key, no age key. See
`docs/edge-ci-deploy.md`.

From `01-cloud-edge/`: `edge:apply`, `install` (nixos-anywhere, one shot, erases
the box), `deploy`, `status`, `secrets:edit`.

There is no test suite. "Does it work" is `mise run preflight`, a `terraform
plan`, then `mise run health` and `mise run status`. `mise run tflint` and
`mise run tfdocs` cover every Terraform root at once, which is also what
`.github/workflows/terraform_checks.yml` runs on a PR; `scripts/tf.sh roots` is
the list both read.

**Every terraform command goes through `scripts/tf.sh`** — `tf.sh <root> plan`,
and the mise tasks are one-liners over it. It hands the tailscale
provider its secrets (from SSM) and initialises the backend the first time. The
roots are named there once: `global proxmox oracle tailscale edge`,
and `tf.sh roots` prints the directories CI and the lint tasks iterate.

## Source of truth

`terraform/proxmox/cluster.auto.tfvars.json` holds every node IP, VM ID, size,
the VIP, the install disk, and the Talos/Kubernetes versions. It is **JSON on
purpose**: `jq` reads it in shell scripts and Terraform auto-loads it as typed,
validated variables, so there is no second copy. A malformed node fails at
`plan`, not at apply.

Changing cores/memory/disk *or an IP* is a `tf:apply` — the address lives in the
machine config, not in cloud-init.

## How the pieces fit

**Cilium is bootstrap infrastructure, not a workload.** `helm template | kubectl
apply`, deliberately not a Flux HelmRelease: nothing reconciling from inside the
cluster can install the reason the cluster has a pod network. Three values are
load-bearing and Talos-specific — `k8sServiceHost: localhost` / `k8sServicePort:
7445` (KubePrism, the node-local apiserver LB), `cgroup.autoMount.enabled:
false`, and `SYS_MODULE` dropped from `ciliumAgent`.

**The VIP is Talos', not kube-vip's.** Layer-2, etcd-elected, on the control
plane interfaces only. It is the *Kubernetes* endpoint and never the *Talos*
endpoint — `talos_client_configuration.endpoints` is the three node addresses.
In-cluster traffic uses KubePrism on `localhost:7445` instead.

**kube-proxy is gone for good** (Cilium replaces it), and the service CIDR is
Talos' `10.96.0.0/12`, not k3s' `10.43.0.0/16`. CoreDNS is at `10.96.0.10`.

**Talos has no SSH.** Recovery is `talosctl` or the Proxmox console, and
`talosctl` needs `secrets/talosconfig`. Fetch it before you need it.

### Storage is static

Talos ships no provisioner. `apps/base/local-path/` hand-writes a
`no-provisioner` StorageClass plus one **`local`** PV per claim, pinned with
`nodeAffinity`. Three classes; only `nfs` (an LXC, *not* the NAS) provisions on
demand.

**Every PV path is a Talos user volume** declared in `terraform/proxmox/`, so
adding a claim is **two** changes: a PV in `apps/`, and a user volume there — and
the second is a `tf:apply`, not a Flux reconcile.

### Flux and secrets

Each directory under `apps/base/` gets a Kustomization in
`apps/clusters/talos/apps.yaml`. **A CRD and a CR using it need separate
Kustomizations** — which is why `cnpg` / `cnpg-cluster` and `tailscale-operator`
/ `tailscale-router` are split.

**Image tags are owned by image-automation-controller**, not by hand. Pin by
narrowing the ImagePolicy range.

**SOPS is the only way secrets reach the cluster.** One age key opens
everything, kept in 1Password (the password manager — there is no operator in
the cluster any more). `apps/` decrypts via the `sops-age` Secret; the edge
decrypts with sops-nix using the same key. `apps/.sops.yaml` sets
`encrypted_regex: ^(data|stringData)$`, so SOPS only works on Kubernetes
Secrets there. Use `mise run sops-encrypt <file>` and `sops-edit` from `apps/`,
and `mise run secrets:edit` from `01-cloud-edge/`.

Every app that needs a secret carries a `*.sops.yaml` next to its manifests, an
`*.example.yaml` beside it showing the shape, and a `decryption` block on its
Kustomization in `apps/clusters/talos/apps.yaml`.

### Terraform state

Five roots, all on the `s3` backend in the `alexraskin-tfstate` bucket
(us-east-1), one object per root at `infrastructure/<root>/terraform.tfstate`,
locked with S3's native lockfile (`use_lockfile`). The backend blocks are
complete — nothing secret in them — and authenticate as whatever AWS identity
the environment holds: `aws sso login` locally.

**CI never sees long-lived AWS credentials.** It assumes a role over GitHub
OIDC. `00-global/` creates one per GitHub environment (`tailscale`,
`edge`) with `modules/github-oidc-role`, trusted only for that
environment's subject, and allowed read/write/lock on its own state object and
read on the Proxmox one. Each environment carries its role in an `AWS_ROLE_ARN`
variable. A new CI root is an entry in `local.ci_roots`, then the variable.

Neither the bucket nor the OIDC provider is Terraform-managed here: the bucket
was made by hand and also holds the website's state, and the provider belongs
to the alexraskin.com project, since an account has one per URL.

**The cluster PKI is in that state.** `talos_machine_secrets` is a resource, so
machine secrets and the client CA live in the bucket. Treat it as a secret
store, and keep `secrets/talosconfig` as the copy that matters.

**`terraform/tailscale/` reads the Proxmox root's state** so the VIP, subnet and PVE host
address are declared once, through an `s3`
`terraform_remote_state` using the same ambient credentials.

### Terraform's own secrets

SSM Parameter Store, SecureString under the free `aws/ssm` key, at
`/infrastructure/<group>/<name>`: `oci`, `oracle`, `porkbun`, `proxmox`, `global`,
`tailscale`, `edge`. `00-global/secrets.tf` owns the names via
`modules/ssm-params`; the values are never in git or Terraform config — set or
rotate one with `aws ssm put-parameter --overwrite --type SecureString`. Roots
read them with `aws_ssm_parameter` data sources on the same SSO session as the
backend; tailscale takes its from the environment `tf.sh` sets.

CI reads only its own environment's group (`ssm_parameter_arns` on its role):
`edge` gets `edge/`, `tailscale` none (OIDC).
No age key is in CI any more.

## Conventions

**Explanations do not go in code comments, and they do not go here.** Inline
comments stay to a line or two — enough to flag the non-obvious at the call
site. This file covers layout and setup only.

**Everything learned the hard way lives in the Obsidian vault**, under
`Talos Homelab/` — one note per subsystem, plus `Talos Gotchas Index.md`
grouping every failure mode by what you were doing when it bit. Read it before
changing anything load-bearing, and write new findings back to it: the detail
into the subsystem note, a bullet into the index linking there.
