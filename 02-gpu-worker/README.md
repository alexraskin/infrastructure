# Disposable GPU worker

Terraform provisions an on-demand EC2 `g6.xlarge` with an NVIDIA L4 GPU and
a 120 GiB encrypted model volume mounted at `/models`.

The worker runs in a dedicated VPC without a NAT gateway. Its security group
allows outbound HTTP and HTTPS only. Administrative access uses Tailscale SSH
or AWS Systems Manager Session Manager.

**Destroying or replacing the worker deletes both disks, including all models.**

[Terraform reference](terraform/README.md)
