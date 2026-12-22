#!/usr/bin/env bash
# Checks the live hardening controls on a server and reports PASS or FAIL.
# Exits 0 if every check passes, 1 if any fails, 2 if the server is unreachable.
#
# Usage: ./verify.sh user@host
#        SSH_KEY=~/.ssh/my_key ./verify.sh user@host
set -uo pipefail

if [[ $# -ne 1 ]]; then
  echo "Usage: [SSH_KEY=path] $0 user@host" >&2
  exit 2
fi

HOST="$1"
SSH=(ssh -o BatchMode=yes -o ConnectTimeout=10 -o StrictHostKeyChecking=accept-new)
[[ -n "${SSH_KEY:-}" ]] && SSH+=(-i "$SSH_KEY")

passed=0
failed=0

remote() { "${SSH[@]}" "$HOST" "$1" 2>&1; }

# check "description" "command output" "pattern that must match a line"
check() {
  if grep -qE -- "$3" <<<"$2"; then
    echo "PASS  $1"
    passed=$((passed + 1))
  else
    echo "FAIL  $1"
    failed=$((failed + 1))
  fi
}

if ! out=$(remote "sudo -n true"); then
  echo "Cannot connect to $HOST or use sudo without a password:" >&2
  echo "$out" >&2
  exit 2
fi

echo "=== 1. SSH effective configuration ==="
sshd=$(remote "sudo -n sshd -T")
check "Root login disabled" "$sshd" '^permitrootlogin no$'
check "Password login disabled" "$sshd" '^passwordauthentication no$'
check "Key login enabled" "$sshd" '^pubkeyauthentication yes$'
check "Empty passwords disabled" "$sshd" '^permitemptypasswords no$'
check "At most 3 login attempts" "$sshd" '^maxauthtries 3$'
check "X11 forwarding disabled" "$sshd" '^x11forwarding no$'
check "Agent forwarding disabled" "$sshd" '^allowagentforwarding no$'
check "TCP forwarding disabled" "$sshd" '^allowtcpforwarding no$'

echo -e "\n=== 2. UFW firewall ==="
ufw=$(remote "sudo -n ufw status verbose")
check "Firewall active" "$ufw" '^Status: active'
check "Incoming denied, outgoing allowed by default" "$ufw" '^Default: deny \(incoming\), allow \(outgoing\)'
check "SSH port 22/tcp allowed" "$ufw" '^22/tcp +ALLOW IN'

echo -e "\n=== 3. Fail2Ban SSH jail ==="
check "sshd jail running" "$(remote "sudo -n fail2ban-client status sshd")" 'Status for the jail: sshd'
check "Bans after 3 failures" "$(remote "sudo -n fail2ban-client get sshd maxretry")" '^3$'
check "Ban lasts 1 hour" "$(remote "sudo -n fail2ban-client get sshd bantime")" '^3600$'

echo -e "\n=== 4. Auditd watch rules ==="
audit=$(remote "sudo -n auditctl -l")
for path in /etc/passwd /etc/shadow /etc/group /etc/sudoers /etc/ssh/sshd_config /etc/ssh/sshd_config.d; do
  check "Watching $path" "$audit" "${path//./\\.}/?( |\$)"
done

echo -e "\n=== 5. Automatic updates ==="
apt=$(remote "apt-config dump")
check "Package lists refresh daily" "$apt" '^APT::Periodic::Update-Package-Lists "1";'
check "Unattended upgrades enabled" "$apt" '^APT::Periodic::Unattended-Upgrade "1";'

echo -e "\n$passed passed, $failed failed"
[[ $failed -eq 0 ]]
