#!/usr/bin/env bash
set -euo pipefail

ROLE="${1:-unknown}"   # ex: jump-host | gitlab
TS="$(date -u +%Y%m%dT%H%M%SZ)"
HOST="$(hostname -f 2>/dev/null || hostname)"
OUT="server-info_${ROLE}_${HOST}_${TS}.txt"

# Helper: run command if present, don’t fail the whole script
run() {
  local label="$1"; shift
  {
    echo
    echo "================================================================================"
    echo "${label}"
    echo "--------------------------------------------------------------------------------"
    echo "+ $*"
    echo "--------------------------------------------------------------------------------"
    bash -lc "$*" 2>&1 || true
  } >> "$OUT"
}

echo "AppWorld 2026 - Server Inventory Snapshot" > "$OUT"
echo "Role: ${ROLE}" >> "$OUT"
echo "Host: ${HOST}" >> "$OUT"
echo "UTC Time: ${TS}" >> "$OUT"
echo "User: $(id -un) (uid=$(id -u))" >> "$OUT"

run "OS / Kernel" "lsb_release -a; echo; uname -a"

run "CPU / Memory" "lscpu; echo; free -h"

run "Disk / Mounts" "df -h; echo; lsblk; echo; mount | head -n 50"

run "Network - Interfaces / Routes" "ip -br addr; echo; ip route; echo; resolvectl status 2>/dev/null || true"

run "Listening Ports" "ss -tulpn"

run "Base Tooling - apt" "which apt && apt --version || true"

run "Build Tooling - gcc/make" "which gcc || echo 'gcc not installed'; which make || echo 'make not installed'"

run "Python" "which python || true; which python3 || true; python3 --version 2>/dev/null || true; pip3 --version 2>/dev/null || echo 'pip3 not installed'; python3 -m venv --help >/dev/null 2>&1 && echo 'python venv available' || echo 'python venv missing'; echo; dpkg -l | grep -E 'python3-|pip|venv' | awk '{print \$2}' || true"

run "Node / npm / npx" "which node || echo 'node not installed'; node --version 2>/dev/null || true; which npm || echo 'npm not installed'; npm --version 2>/dev/null || true; which npx || echo 'npx not installed'"

run "Docker" "which docker && docker --version || echo 'docker not installed'; echo; docker info 2>/dev/null | grep -E 'Server Version|Storage Driver' || true; echo; docker-compose version 2>/dev/null || docker compose version 2>/dev/null || true"

run "Containers" "docker ps --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}' 2>/dev/null || true"

run "Web Servers (nginx/apache/caddy)" "which nginx || echo 'nginx not installed'; which apache2 || echo 'apache not installed'; which caddy || echo 'caddy not installed'"

# AppWorld-specific quick hints (safe if paths exist)
run "AppWorld - code-server paths" "ls -ld /home/ubuntu/code-server 2>/dev/null || true; ls -ld /home/ubuntu/code-server/projects 2>/dev/null || true; ls -ld /home/ubuntu/code-server/workspace 2>/dev/null || true"

run "Systemd - key services" "systemctl --no-pager --full list-units --type=service | egrep -i 'docker|containerd|code-server|gitlab|firefox|xrdp|sshd' || true"

echo
echo "Wrote: ${OUT}"
echo "Tip: run:  bash collect_server_info.sh jump-host   OR   bash collect_server_info.sh gitlab"
