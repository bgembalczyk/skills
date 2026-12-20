---
name: remote-ci-hosts
description: SSH into self-hosted GitLab Runner machines (cloud VMs, Raspberry Pis, home or remote networks) to diagnose CI failures, clean up disk/docker cache, restart runners, and run jobs (tests, builds) on a remote machine instead of locally. Use this whenever the user names a specific host from their inventory ("sprawdź rpi-5", "wyczyść cache na azure", "check the aws runner"), asks to diagnose a flaky or hanging CI job on a self-hosted runner, asks about a machine's hardware (RAM/CPU/disk), or wants tests/builds run in the background on another machine to keep the local one free. Reads the host inventory from references/hosts.md (private, user-maintained; see references/hosts.example.md for the format).
---

# remote-ci-hosts

## Host inventory

**Before connecting to any host, read `references/hosts.md`.** It holds the verified address, key path, login, hardware
and quirks for each machine, so you don't re-discover them by grepping shell history or guessing keys.

That file is private (IPs, logins, key paths) and not committed. If it's missing, copy `references/hosts.example.md` to
`references/hosts.md` and ask the user to fill it in, or ask them for the host details directly. Don't invent hosts, and
never store key contents or passwords in it, only paths.

## Safety rules — read before acting

These are working CI runners, not sandboxes:

- **Check for active jobs before any destructive operation.** `docker system prune -a --volumes`, restarting
  `gitlab-runner`, or `rm -rf` on builds/cache dirs can kill someone's pipeline. Run `sudo docker ps` first and/or check
  GitLab for jobs on that runner. If something is running and the operation isn't explicitly safe for active jobs, ask
  the user instead of guessing.
- **Respect what the inventory says about access.** If a host needs a VPN/tunnel the user manages, don't try to start or
  inspect it; tell the user the connection failed and ask them to check the tunnel. If a host is marked "not available
  to the agent" (e.g. password-only SSH), don't try to connect.
- **Spot/preemptible VMs may be stopped by the provider.** An SSH `connection timed out` usually means the VM was
  deallocated, not a network or key problem. Say so and let the user restart it.
- **SD-card hosts (Raspberry Pi) are weak on random I/O and often short on space.** Watch free space on the small ones.
- **Don't set up sudo yourself.** If `sudo -n true` fails, ask the user.
- Always add `2>&1` and a sensible `tail -N` to remote commands so noisy output (`apt-get`, `docker build`) doesn't
  flood your context.

## Diagnostics (read-only, safe)

Quick host overview:

```bash
ssh <host> "hostname; uptime; echo ---disk---; df -h /; echo ---docker---; sudo docker system df; echo ---runner---; sudo systemctl is-active gitlab-runner"
```

Current hardware (when the inventory looks stale):

```bash
ssh <host> "nproc; free -h | grep Mem; df -h / | tail -1"
```

Is anything building right now (before any destructive operation):

```bash
ssh <host> "sudo docker ps; echo ---; sudo systemctl status gitlab-runner --no-pager | head -15"
```

What's filling the disk:

```bash
ssh <host> "sudo du -xh -d 2 /var/lib/docker 2>/dev/null | sort -rh | head -20; echo ---builds---; sudo du -sh /home/gitlab-runner/builds/* 2>/dev/null"
```

## Maintenance (may be destructive — confirm if jobs are active)

Quick manual prune:

```bash
ssh <host> "sudo docker system prune -af"                      # no volumes, safer
ssh <host> "sudo docker system prune -a --volumes -f"          # with volumes — confirm no active jobs
```

**For a lasting fix (host keeps filling up), use the scripts in `scripts/`** instead of writing a prune loop from
scratch. They already handle race conditions (e.g. removing a network/container GitLab Runner hasn't attached to a job
yet) and have an emergency threshold when a normal prune isn't enough:

- `scripts/docker-cache-cleanup.sh` — prunes docker images/containers/volumes/networks. Default choice for cloud VMs.
- `scripts/gitlab-cache-cleanup.sh` — cleans `/home/gitlab-runner/{builds,cache}` with an LRU cap on protected
  per-branch caches. Use where the pressure comes from the runner's own build/cache dirs rather than docker layers,
  typically small-SD-card hosts. Both can run on the same host.

Both scripts have tunable variables at the top (thresholds, ages, paths); adjust them to the host's disk size. Deploy:

```bash
scp scripts/docker-cache-cleanup.sh <host>:/tmp/
ssh <host> "sudo mv /tmp/docker-cache-cleanup.sh /usr/local/sbin/ && sudo chmod 755 /usr/local/sbin/docker-cache-cleanup.sh"
ssh <host> "(sudo crontab -l 2>/dev/null; echo '*/15 * * * * /usr/local/sbin/docker-cache-cleanup.sh') | sudo crontab -"
```

Same for `gitlab-cache-cleanup.sh` (different filename, separate crontab line). Check the log afterwards (
`/var/log/docker-cache-cleanup.log` or `/var/log/gitlab-cache-cleanup.log`) before calling it done.

Restart the runner after a config change (e.g. `concurrent` in `/etc/gitlab-runner/config.toml`):

```bash
ssh <host> "sudo systemctl restart gitlab-runner && sleep 2 && sudo systemctl is-active gitlab-runner"
```

## Running remote jobs without blocking the local machine

Goal: have a remote machine pull a branch and run tests/builds while you do something else locally. Match the host to
the job — a big build belongs on a many-core VM, not a 1GB Pi.

**Default — run the SSH command with `run_in_background: true`.** SSH waits for the remote command anyway; backgrounding
it frees you and you get notified on completion:

```bash
ssh <host> "cd ~/scratch && rm -rf work && git clone --depth 1 -b <branch> <remote-url> work && cd work && <test or build command>" 2>&1
```

Then check the result like any background task (don't poll with sleeps).

**When the job must survive an SSH disconnect** (long builds on an unstable link) — start it remotely with
`nohup ... & disown` and poll the log:

```bash
ssh <host> "cd ~/scratch/work && nohup <long command> > /tmp/job_<id>.log 2>&1 & disown; echo STARTED_PID=\$!"
# later, separately:
ssh <host> "tail -50 /tmp/job_<id>.log; echo ---; ps -p <pid> >/dev/null && echo RUNNING || echo DONE"
```

Don't mix both patterns in one task. Use the first for short/medium jobs, the second only when the link to the host is a
known problem (see the host's notes in `references/hosts.md`).
