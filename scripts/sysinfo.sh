#!/usr/bin/env bash
set -euo pipefail

echo "===== SYSTEM INFORMATION ====="

echo "Current user: $(whoami)"
echo "Effective UID: $EUID"

HOSTNAME_VALUE="$(hostname 2>/dev/null || cat /proc/sys/kernel/hostname)"

echo "Hostname: $HOSTNAME_VALUE"
echo "Kernel release: $(uname -r)"
echo "Date: $(date --iso-8601=seconds)"

echo
echo "===== DISK USAGE ====="
df -h /

echo
echo "===== MEMORY USAGE ====="
awk '
/MemTotal/ { total = $2 }
/MemAvailable/ { available = $2 }
END {
    used = total - available
    printf "Total: %.2f GiB\n", total / 1048576
    printf "Used: %.2f GiB\n", used / 1048576
    printf "Available: %.2f GiB\n", available / 1048576
}' /proc/meminfo

echo
echo "===== DOCKER DAEMON ====="
if systemctl is-active --quiet docker; then
    echo "Docker daemon: active"
else
    echo "Docker daemon: inactive"
fi
