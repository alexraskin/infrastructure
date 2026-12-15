# Disposable GPU worker

Run from the repo root with your usual AWS SSO profile. Check your us-east-1
On-Demand G and VT quota first. A g6.xlarge needs four vCPUs.

1. Run `mise run gpu:plan`. Review any replacement carefully. A new AWS Deep
   Learning AMI or bootstrap change can replace the worker and erase both disks.
2. Before each creation or replacement, generate a [Tailscale auth key](https://login.tailscale.com/admin/settings/keys)
   with **Reusable off**, **Ephemeral on**, and **tag:gpu-worker** only.
   Pre-approve it if device approval is enabled. Run `mise run gpu:enroll`
   and paste it into the hidden prompt. This overwrites the dedicated SSM
   SecureString outside Terraform. The worker can read only this parameter.
3. Run `mise run gpu:apply`. Allow a few minutes for cloud-init. From a
   tag:ssh-admin device, run `ssh ubuntu@gpu-worker`. Check readiness with
   `cloud-init status --wait && nvidia-smi && mountpoint /models`.
   Check EC2 system logs if enrollment fails. Destroy and recreate with a fresh key.
4. Copy out anything you need, then run **`mise run gpu:destroy`** and confirm.
   This deletes both disks including the 120 GiB /models volume, the instance,
   network and IAM resources. The code and S3 state remain. The consumed
   one-use key stays in SSM until overwritten or removed with
   `aws ssm delete-parameter --region us-east-1 --name /infrastructure/gpu-worker/auth-key`.

The public IPv4 address provides outbound connectivity without NAT. The security
group allows all IPv4 egress and no inbound connections. Tailscale can relay over
outbound HTTPS. Use SSH port forwarding for private model servers.

Budget roughly $20 per 24 hours before data transfer. Compute is about $0.805/h,
IPv4 $0.005/h and gp3 about $0.08/GiB-month for the model and AMI root disks.
There is no automatic shutdown or spending cap. Stopping EC2 leaves storage billed.

## AWS Session Manager

Run `mise run gpu:ssm` with the AWS CLI, the [Session Manager plugin](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-install-plugin.html),
read access to the Terraform state and IAM permission to start a session on
the worker. Alternatively, select the instance in EC2 and choose **Connect →
Session Manager**. Allow a few minutes after launch for registration.

This is a second administrative access path governed by AWS IAM, independent
of Tailscale ACLs. The agent starts before Tailscale enrollment and uses outbound
HTTPS. No inbound ports are open. If SSH fails, use the session to inspect
`sudo tail -100 /var/log/cloud-init-output.log` and `sudo tailscale status`.
