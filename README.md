# Ubuntu 24.04 Server Security Hardening Baseline (Ansible)

Idempotent Ansible playbook and compliance verification script that automates CIS-aligned security hardening on Ubuntu 24.04 LTS servers.

## Security Controls Automated
* **System Patching & Auto-Updates:** Applies safe package upgrades and enables `unattended-upgrades` via `/etc/apt/apt.conf.d/20auto-upgrades`.
* **SSH Hardening:** Deploys `/etc/ssh/sshd_config.d/00-hardening.conf` (disables root login, password auth, empty passwords, and forwarding; enforces key-only auth and `MaxAuthTries 3`) with `sshd -t` syntax validation prior to reload. The `00-` prefix matters: `sshd` keeps the first value it reads, so the file must load before `50-cloud-init.conf`, which can turn password logins back on.
* **Host Firewall (UFW):** Explicitly allows `22/tcp`, enforces default `deny` incoming / `allow` outgoing, and enables UFW.
* **Intrusion Prevention (Fail2Ban):** Configures an `sshd` jail using the `systemd` backend (`maxretry = 3`, `bantime = 1h`).
* **File Integrity Auditing (`auditd`):** Loads watch rules for `/etc/passwd`, `/etc/shadow`, `/etc/group`, `/etc/sudoers`, and SSH configuration files.

## Quick Start
1. Copy the example inventory and add your target host IP:

    `cp inventory.ini.example inventory.ini`

2. Test connectivity:

    `ansible all -m ping`

3. Run the hardening playbook:

    `ansible-playbook hardening.yml`

4. Verify idempotency (re-run and confirm `changed=0`).

5. Check the live controls. The script prints `PASS` or `FAIL` for each one and exits with an error if any fail:

    `./verify.sh ubuntu@<TARGET_IP>`

    If your key is not in the default location, put `SSH_KEY=<path to key>` in front of the command.
