# Infrastructure security audit

This review covers checked-in configuration for the homelab, public edge, and deployment workflows. All six fixes below are proposed. Live settings, access history, dependency vulnerabilities, and backup restoration were outside the review.

## 1. Remove Proxmox state access from Tailscale CI • High priority

The Tailscale deployment reads network addresses from a Terraform state object that also contains the cluster-admin kubeconfig and Talos machine secrets. The CI role can download the entire object. [Role grant](00-global/github.tf) · [State consumer](terraform/tailscale/policy.tf) · [Admin credential](terraform/proxmox/outputs.tf)

**Fix.** Read the VIP and node IPs from the [shared cluster configuration](terraform/proxmox/cluster.auto.tfvars.json) and derive the subnet from its gateway and prefix. Once the Tailscale plan produces the same policy, remove the Proxmox state key from the CI role’s read permissions.

**Verify.** Confirm the policy plan has no ACL changes, the CI role can still plan against its own state, and an IAM policy simulation denies it read access to the Proxmox state object.

## 2. Protect database backups from deletion • High priority

The database backup credential can delete objects in the recovery bucket. Versioning is disabled, so a deletion can remove the only copy in that bucket. [Backup identity](terraform/oracle/iam.tf) · [Bucket](terraform/oracle/objectstorage.tf) · [Database retention policy](apps/base/cnpg/cluster/cluster.yaml)

**Fix.** Keep a recovery copy under a separate identity or storage retention rule that the database workload cannot change. Preserve both base backups and the transaction logs needed to replay them. Align the protection window with the configured 30-day pruning policy.

**Verify.** Test on a disposable backup set. Confirm the workload credential cannot delete the protected copy during the recovery window, pruning succeeds after expiry, and an isolated database can restore to a chosen point in time.

## 3. Narrow NFS access and permissions • High priority

The NFS export accepts the entire cluster subnet, preserves client root privileges, and gives every user write access to the export directory. A compromised client could damage another workload’s files. [Export setup](scripts/nfs-provision.sh) · [Client range](terraform/proxmox/nfs.tf)

**Fix.** Limit exports to nodes that mount volumes. Set directory ownership for the provisioner and workloads, replace the world-writable mode, and enable `root_squash`. Stage these changes on a test export before migrating existing volumes.

**Verify.** Provision a disposable volume, write as the workload user, then remount and read the data. Confirm an unlisted client cannot mount the export and a squashed client root cannot modify a directory reserved for another workload.

## 4. Verify the Proxmox API certificate

Terraform skips certificate verification by default, exposing the management credential if the connection is intercepted. [Default](terraform/proxmox/variables.tf) · [Provider](terraform/proxmox/providers.tf)

**Fix.** Install the issuing CA in the Terraform runner’s trust store, use a hostname covered by the certificate, and default `pve_insecure` to `false`. Check existing variable overrides.

**Verify.** Run a read-only plan with verification enabled. Confirm a test connection using an untrusted certificate fails certificate validation.

## 5. Give the edge a write-only Loki endpoint

The edge needs to ship logs, but its tailnet service connects directly to Loki’s unauthenticated HTTP listener, which also serves log queries. [Tailnet grant](terraform/tailscale/policy.hujson) · [Service](apps/base/loki/service.yaml) · [Loki configuration](apps/base/loki/helmrelease.yaml)

**Fix.** Point the tailnet service at a proxy that allows only `POST /loki/api/v1/push` and denies every other path and method. Keep the existing internal query path for Grafana.

**Verify.** Send a marker log from the edge and find it in Grafana. Confirm a query through the edge-facing service is denied and the edge has no direct route to the internal Loki listener.

## 6. Limit the ADS-B receiver to its radio

The receiver container runs privileged and mounts the worker’s entire USB bus. A compromise of the receiver could affect other workloads on that worker. [Receiver deployment](apps/base/adsb/deployment.yaml)

**Fix.** Expose only the radio using device assignment supported by the Talos worker, remove the USB bus mount, and disable privileged mode for the receiver.

**Verify.** Confirm the pod runs without privileged mode or a host USB bus mount. Check that fresh aircraft messages still arrive after a pod restart and after the radio is reconnected.
