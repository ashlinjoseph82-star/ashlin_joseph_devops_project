#!/bin/bash
# healthcheck.sh - checks disk, memory, CPU and the app's /health endpoint.
# Logs every result with a timestamp and warns when a threshold is exceeded.
# Usage: ./scripts/healthcheck.sh
# Override defaults, e.g.: DISK_MAX=50 ./scripts/healthcheck.sh

DISK_MAX="${DISK_MAX:-80}"     # percent
MEM_MAX="${MEM_MAX:-80}"       # percent
CPU_MAX="${CPU_MAX:-80}"       # percent
APP_URL="${APP_URL:-http://localhost/health}"
LOG_FILE="${LOG_FILE:-$HOME/healthcheck.log}"

WARNINGS=0

log() {
    # $1 = level, $2 = message
    echo "$(date '+%Y-%m-%d %H:%M:%S') [$1] $2" | tee -a "$LOG_FILE"
}

# Make sure we can write the log file
if ! touch "$LOG_FILE" 2>/dev/null; then
    echo "ERROR: cannot write to $LOG_FILE" >&2
    exit 2
fi

# Make sure curl exists
if ! command -v curl >/dev/null 2>&1; then
    log ERROR "curl is not installed"
    exit 2
fi

# --- Disk usage of / ---
DISK=$(df / --output=pcent | tail -1 | tr -dc '0-9')
if [ "$DISK" -ge "$DISK_MAX" ]; then
    log WARNING "Disk usage ${DISK}% (threshold ${DISK_MAX}%)"
    WARNINGS=$((WARNINGS + 1))
else
    log INFO "Disk usage ${DISK}%"
fi

# --- Memory usage ---
MEM=$(free | awk '/^Mem:/ {printf "%d", $3/$2*100}')
if [ "$MEM" -ge "$MEM_MAX" ]; then
    log WARNING "Memory usage ${MEM}% (threshold ${MEM_MAX}%)"
    WARNINGS=$((WARNINGS + 1))
else
    log INFO "Memory usage ${MEM}%"
fi

# --- CPU usage (sampled over 1 second from /proc/stat) ---
read -r _ u1 n1 s1 i1 _ < /proc/stat
sleep 1
read -r _ u2 n2 s2 i2 _ < /proc/stat
BUSY=$(( (u2 + n2 + s2) - (u1 + n1 + s1) ))
TOTAL=$(( BUSY + (i2 - i1) ))
if [ "$TOTAL" -eq 0 ]; then CPU=0; else CPU=$(( 100 * BUSY / TOTAL )); fi
if [ "$CPU" -ge "$CPU_MAX" ]; then
    log WARNING "CPU usage ${CPU}% (threshold ${CPU_MAX}%)"
    WARNINGS=$((WARNINGS + 1))
else
    log INFO "CPU usage ${CPU}%"
fi

# --- App health endpoint ---
CODE=$(curl -s -o /dev/null -w "%{http_code}" --max-time 5 "$APP_URL")
if [ "$CODE" = "200" ]; then
    log INFO "App healthy: $APP_URL returned 200"
else
    log WARNING "App check failed: $APP_URL returned '${CODE}'"
    WARNINGS=$((WARNINGS + 1))
fi

# --- Summary ---
if [ "$WARNINGS" -gt 0 ]; then
    log WARNING "Finished with $WARNINGS warning(s)"
    exit 1
fi
log INFO "All checks passed"
exit 0
