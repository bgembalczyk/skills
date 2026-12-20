#!/bin/bash
# Prunes unused docker images/containers/volumes/networks to keep the
# gitlab-runner docker executor host from filling up its root disk.
#
# All prune commands are filtered to "until=1h" (except volumes, which Docker
# only reports as prunable when they have zero container references, so no
# age filter is needed there). This avoids a race where a job is mid-startup
# -- GitLab Runner creates its network/container before attaching them -- and
# a prune run in that window deletes the not-yet-attached resource, which
# previously caused "network ... not found" / "Container ... not found or
# removed" job failures.
set -uo pipefail

LOG="/var/log/docker-cache-cleanup.log"
EMERGENCY_THRESHOLD=70
SAFE_AGE="1h"
CACHE_CONTAINER_MAX_AGE_DAYS=30

log() { echo "[$(date -Iseconds)] $*" >> "$LOG"; }
disk_usage_pct() { df --output=pcent / | tail -1 | tr -dc '0-9'; }

# GitLab Runner keeps one persistent "cache container" per
# registration-hash x job-config-hash combination, reused across jobs that
# share a cache key -- its volume is never dangling (still referenced by
# that container) so plain `docker volume prune` never touches it, even
# -- separately, `docker volume prune` without `-a` only removes ANONYMOUS
# volumes; named ones (all gitlab-runner cache volumes) need `-a` too.
# when the runner registration behind it is long gone. Left unchecked
# these accumulate for months and fill the disk. Sweep containers older
# than CACHE_CONTAINER_MAX_AGE_DAYS; removing the container frees its
# volume for the prune below to actually reclaim.
sweep_stale_cache_containers() {
  local now_epoch id created created_epoch age_days
  now_epoch=$(date +%s)
  docker ps -a --filter "name=runner-.*-cache-" --format '{{.ID}} {{.CreatedAt}}' | while read -r id created; do
    created_epoch=$(date -d "$created" +%s 2>/dev/null) || continue
    age_days=$(( (now_epoch - created_epoch) / 86400 ))
    if [ "$age_days" -ge "$CACHE_CONTAINER_MAX_AGE_DAYS" ]; then
      log "Removing stale gitlab-runner cache container $id (age ${age_days}d)"
      docker rm -f "$id" >> "$LOG" 2>&1
    fi
  done
}

log "Starting docker cache cleanup"
log "Disk before: $(df -h / | tail -1)"

docker container prune -f --filter "until=${SAFE_AGE}" >> "$LOG" 2>&1
docker network prune -f --filter "until=${SAFE_AGE}" >> "$LOG" 2>&1
docker image prune -a -f --filter "until=48h" >> "$LOG" 2>&1
sweep_stale_cache_containers
docker volume prune -af >> "$LOG" 2>&1

usage=$(disk_usage_pct)
if [ "$usage" -ge "$EMERGENCY_THRESHOLD" ]; then
  log "Disk at ${usage}% - running deeper prune (images/networks/containers older than ${SAFE_AGE})"
  docker container prune -f --filter "until=${SAFE_AGE}" >> "$LOG" 2>&1
  docker network prune -f --filter "until=${SAFE_AGE}" >> "$LOG" 2>&1
  docker image prune -a -f --filter "until=${SAFE_AGE}" >> "$LOG" 2>&1
  sweep_stale_cache_containers
  docker volume prune -af >> "$LOG" 2>&1
fi

log "Cleanup finished, disk usage: $(df -h / | tail -1)"

usage=$(disk_usage_pct)
if [ "$usage" -ge 85 ]; then
  log "WARNING: disk ${usage}% full despite cleanup - check manually!"
fi
