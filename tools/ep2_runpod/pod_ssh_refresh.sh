#!/usr/bin/env bash
# pod_ssh_refresh.sh <public-ip> <ssh-port> - point the `gm-pod` Host entry in ~/.ssh/config at a (re)started pod and test the login.
# A pod's direct SSH port changes on every start (skill ep2-runpod-rate-limit-off). Read both values from inside the pod with the Runpod
# MCP exec-pod: cat /proc/1/environ | tr '\0' '\n' | grep -E '^RUNPOD_(PUBLIC_IP|TCP_PORT_22)='
set -euo pipefail
ip="${1:?public ip}"; port="${2:?ssh port}"
cfg="$HOME/.ssh/config"
cp "$cfg" "$cfg.bak-gmpod"
if grep -q '^Host gm-pod$' "$cfg"; then
	sed -i "/^Host gm-pod\$/,/^Host /{s/^  HostName .*/  HostName $ip/;s/^  Port .*/  Port $port/}" "$cfg"
else
	printf '\nHost gm-pod\n  HostName %s\n  Port %s\n  User root\n  IdentityFile ~/.ssh/gm_pod_ed25519\n  IdentitiesOnly yes\n  StrictHostKeyChecking accept-new\n' "$ip" "$port" >> "$cfg"
fi
ssh -o BatchMode=yes -o ConnectTimeout=20 gm-pod 'echo "gm-pod reachable: $(nproc) cpus"' 2>&1 | grep -v -E 'post-quantum|store now|server may need'
