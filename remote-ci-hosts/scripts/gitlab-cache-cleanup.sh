#!/bin/bash
# Removes stale GitLab Runner cache/build dirs, keeping the "main" branch cache
# to avoid slow rebuilds on the default branch. Caps the number of per-branch
# protected caches kept (LRU by mtime) since this host's disk is too small to
# retain caches purely by age when many branches are active in parallel.
# Also runs an emergency purge of the oldest build dirs when disk usage stays
# above threshold.
#
# Use this instead of / in addition to docker-cache-cleanup.sh on hosts where
# the disk pressure comes from GitLab Runner's own builds/ and cache/ dirs
# rather than (or as well as) docker image/volume bloat -- typically the
# small-SD-card Raspberry Pi runners, not the cloud VMs.
set -uo pipefail

CACHE_ROOT="/home/gitlab-runner/cache"
BUILDS_ROOT="/home/gitlab-runner/builds"
MAX_AGE_DAYS=1
MAX_PROTECTED_CACHES=5
EMERGENCY_THRESHOLD=65
LOG="/var/log/gitlab-cache-cleanup.log"

log() { echo "[$(date -Iseconds)] $*" >> "$LOG"; }
disk_usage_pct() { df --output=pcent / | tail -1 | tr -dc '0-9'; }

log "Starting cache cleanup"
log "Disk before: $(df -h / | tail -1)"

# 1. Cap protected caches to the N most recently used (keep main always)
find "$CACHE_ROOT" -mindepth 3 -maxdepth 3 -type d -name '*-protected' \
  ! -name '*-main-protected' -printf '%T@ %p\n' 2>/dev/null | sort -rn | tail -n "+$((MAX_PROTECTED_CACHES + 1))" \
  | while read -r ts dir; do
      log "Removing excess protected cache (LRU cap): $dir"
      rm -rf "$dir"
  done

# 2. Remove orphaned .tmp build dirs
find "$BUILDS_ROOT" -maxdepth 5 -type d -name '*.tmp' -mtime +0 -print | while read -r dir; do
    log "Removing orphaned tmp: $dir"
    rm -rf "$dir"
done

# 3. Remove finished build project dirs / non-protected cache dirs older than MAX_AGE_DAYS
find "$BUILDS_ROOT" -mindepth 4 -maxdepth 4 -type d -mtime "+$MAX_AGE_DAYS" -print | while read -r dir; do
    log "Removing stale build dir: $dir"
    rm -rf "$dir"
done
find "$CACHE_ROOT" -mindepth 3 -maxdepth 3 -type d ! -name '*-protected' -mtime "+$MAX_AGE_DAYS" -print | while read -r dir; do
    log "Removing stale cache dir: $dir"
    rm -rf "$dir"
done

# 4. Emergency purge if still above threshold: remove oldest build dirs not touched in the last hour
# (mtime > 60 min avoids deleting the workspace of a job that's currently running)
usage=$(disk_usage_pct)
if [ "$usage" -ge "$EMERGENCY_THRESHOLD" ]; then
  log "Disk at ${usage}% - running emergency purge of oldest build dirs"
  find "$BUILDS_ROOT" -mindepth 4 -maxdepth 4 -type d -mmin +60 -printf '%T@ %p\n' 2>/dev/null \
    | sort -n | while read -r ts dir; do
        usage=$(disk_usage_pct)
        [ "$usage" -lt "$EMERGENCY_THRESHOLD" ] && break
        log "Emergency removing: $dir"
        rm -rf "$dir"
    done
fi

# 5. Still critical after everything else: start trimming oldest protected caches too
# (only if truly out of options - this will slow down the next build on that branch)
usage=$(disk_usage_pct)
if [ "$usage" -ge "$EMERGENCY_THRESHOLD" ]; then
  log "Disk still at ${usage}% - trimming oldest protected caches beyond safety cap"
  find "$CACHE_ROOT" -mindepth 3 -maxdepth 3 -type d -name '*-protected' \
    ! -name '*-main-protected' -printf '%T@ %p\n' 2>/dev/null | sort -n \
    | while read -r ts dir; do
        usage=$(disk_usage_pct)
        [ "$usage" -lt "$EMERGENCY_THRESHOLD" ] && break
        log "Emergency removing protected cache: $dir"
        rm -rf "$dir"
    done
fi

log "Cleanup finished, disk usage: $(df -h / | tail -1)"

usage=$(disk_usage_pct)
if [ "$usage" -ge 80 ]; then
  log "WARNING: disk ${usage}% full despite cleanup - check manually!"
fi
