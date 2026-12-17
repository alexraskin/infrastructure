#!/usr/bin/env bash
# Points the PVE host's chrony at TIME_SERVERS (space-separated) instead of the Debian pool.
set -euo pipefail

: "${PVE_HOST:?}" "${PVE_USER:?}" "${TIME_SERVERS:?}"

ssh_opts=(-o BatchMode=yes -o ConnectTimeout=15 -o StrictHostKeyChecking=accept-new)

ssh "${ssh_opts[@]}" "$PVE_USER@$PVE_HOST" "TIME_SERVERS='$TIME_SERVERS' bash -euo pipefail -s" <<'EOF'
sed -i -E 's/^(pool[[:space:]].*)/# \1/' /etc/chrony/chrony.conf
for s in $TIME_SERVERS; do echo "server $s iburst"; done > /etc/chrony/sources.d/terraform.sources
systemctl restart chrony
sleep 3
chronyc -n sources
EOF
