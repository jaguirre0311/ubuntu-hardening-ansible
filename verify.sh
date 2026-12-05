#!/usr/bin/env bash
set -euo pipefail

HOST="ubuntu@192.168.252.2"

echo "=== 1. SSH Effective Configuration ==="
ssh "$HOST" "sudo sshd -T | grep -E '^(permitrootlogin|passwordauthentication|pubkeyauthentication|maxauthtries|x11forwarding) '"

echo -e "\n=== 2. UFW Firewall Status ==="
ssh "$HOST" "sudo ufw status verbose"

echo -e "\n=== 3. Fail2Ban SSH Jail Status ==="
ssh "$HOST" "sudo fail2ban-client status sshd"

echo -e "\n=== 4. Auditd Active Rules ==="
ssh "$HOST" "sudo auditctl -l"

echo -e "\n=== 5. Unattended Upgrades Config ==="
ssh "$HOST" "cat /etc/apt/apt.conf.d/20auto-upgrades"
