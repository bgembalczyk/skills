# Host inventory — TEMPLATE

Copy this file to `hosts.md` (same folder) and fill it in. `hosts.md` is **private**: it holds IPs, logins and key
paths, so keep it out of version control (it is listed in `.gitignore`). Never put key *contents*, passwords or tokens
in it, only paths and usernames.

All hosts below run a self-hosted `gitlab-runner`. Connect with the command from the "Connect" column; don't guess key
paths or search shell history.

## Cloud VMs

Note here whether passwordless sudo is configured (e.g. "all have passwordless sudo").

| Alias | Connect                                                         | Provider   | CPU     | RAM  | Disk `/` | Notes                                                                                                              |
|-------|-----------------------------------------------------------------|------------|---------|------|----------|--------------------------------------------------------------------------------------------------------------------|
| vm-1  | `ssh -i ~/.ssh/vm-1.pem user@203.0.113.10`                      | <provider> | 2 vCPU  | 8GB  | 40GB     | e.g. `docker`-tagged runner; Spot/preemptible VM that the provider may stop on its own (timeout ≠ network problem) |
| vm-2  | `gcloud compute ssh <instance> --zone <zone> --command "<cmd>"` | <provider> | 16 vCPU | 16GB | 100GB    | connects via the provider CLI, needs an active login                                                               |

Measured live on <date> (`nproc; free -h; df -h /`). This is a snapshot, not a guarantee; re-run those commands for
fresh numbers.

Add `-o ConnectTimeout=10 -o StrictHostKeyChecking=accept-new` on the first connection of a session to avoid hanging
prompts.

## Local-network hosts (e.g. Raspberry Pi; you must be on the same network, mDNS `.local`)

| Alias | Connect               | Model        | CPU               | RAM | Disk `/` | Notes                                                            |
|-------|-----------------------|--------------|-------------------|-----|----------|------------------------------------------------------------------|
| pi-1  | `ssh user@pi-1.local` | Pi 4 Model B | 4 (arm64)         | 8GB | 28GB SD  | passwordless sudo: verify before use                             |
| pi-2  | `ssh user@pi-2.local` | Pi 2 Model B | 4 (armv7, 32-bit) | 1GB | 7GB SD   | very small card, watch free space; 32-bit, some builds fail here |

Record login conventions here if they differ per host. If `sudo -n true` fails on a host without passwordless sudo, ask
the user before trying to set it up; it's their infrastructure.

## Remote hosts (behind a tunnel/VPN)

| Alias    | Connect             | Model | CPU       | RAM  | Disk `/` | Notes                                                                                                                                                      |
|----------|---------------------|-------|-----------|------|----------|------------------------------------------------------------------------------------------------------------------------------------------------------------|
| remote-1 | `ssh user@10.0.0.5` | Pi 5  | 4 (arm64) | 16GB | 57GB SD  | needs the VPN/tunnel up. State who manages it (usually the user, manually) and any network quirks (slow link, DNS resolvers for nested docker, IPv4-only). |

## Not available to the agent

| Alias  | Reason                                                                                        |
|--------|-----------------------------------------------------------------------------------------------|
| host-x | e.g. password-only SSH (no key) — do **not** try to connect; point the user to do it manually |
