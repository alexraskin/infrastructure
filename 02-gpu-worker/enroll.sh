#!/usr/bin/env bash
set -euo pipefail
read -rsp 'Fresh one-use Tailscale key for tag:gpu-worker: ' key
echo
[[ $key == tskey-auth-* ]] || { echo "Expected a Tailscale auth key" >&2; exit 1; }
printf '%s' "$key" | aws ssm put-parameter --region us-east-1 \
  --name /infrastructure/gpu-worker/auth-key --type SecureString \
  --value file:///dev/stdin --overwrite
