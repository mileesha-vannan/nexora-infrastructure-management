#!/usr/bin/env bash

# ==========================================
# NEXORA TECHNOLOGIES
# SERVER MONITORING SCRIPT
# ==========================================

set -uo pipefail

# Monitoring configuration
LOG_FILE="${LOG_FILE:-/var/log/nexora/monitor.log}"
HEALTH_URL="${HEALTH_URL:-http://127.0.0.1/health}"

CPU_THRESHOLD="${CPU_THRESHOLD:-80}"
MEMORY_THRESHOLD="${MEMORY_THRESHOLD:-80}"
DISK_THRESHOLD="${DISK_THRESHOLD:-80}"

TIMESTAMP="$(date '+%Y-%m-%d %H:%M:%S %Z')"
WARNINGS=0


# ==========================================
# VALIDATE THRESHOLDS
# ==========================================

for threshold in \
    "$CPU_THRESHOLD" \
    "$MEMORY_THRESHOLD" \
    "$DISK_THRESHOLD"
do
    if ! [[ "$threshold" =~ ^[0-9]+([.][0-9]+)?$ ]]; then
        echo "ERROR: Invalid monitoring threshold."
        exit 2
    fi
done


# ==========================================
# PREPARE LOG FILE
# ==========================================

mkdir -p "$(dirname "$LOG_FILE")" 2>/dev/null || {
    echo "ERROR: Cannot create monitoring log directory."
    exit 2
}

touch "$LOG_FILE" 2>/dev/null || {
    echo "ERROR: Cannot write to monitoring log."
    exit 2
}


# ==========================================
# LOGGING FUNCTION
# ==========================================

log_message() {

    local level="$1"
    shift

    printf '[%s] [%s] %s\n' \
        "$TIMESTAMP" "$level" "$*" |
        tee -a "$LOG_FILE"

}


# ==========================================
# CPU MONITORING
# ==========================================

CPU_USAGE="$(
    vmstat 1 2 |
    awk 'END {
        if (NF >= 15 && $15 ~ /^[0-9.]+$/)
            printf "%.1f", 100 - $15
        else
            exit 1
    }'
)" || {
    log_message ERROR "Unable to retrieve CPU usage."
    exit 2
}


# ==========================================
# MEMORY MONITORING
# ==========================================

MEMORY_USAGE="$(
    free -b |
    awk '/^Mem:/ {
        if ($2 > 0)
            printf "%.1f", (($2 - $7) / $2) * 100
        else
            exit 1
        found=1
    }
    END {
        if (!found)
            exit 1
    }'
)" || {
    log_message ERROR "Unable to retrieve memory usage."
    exit 2
}


# ==========================================
# DISK MONITORING
# ==========================================

DISK_USAGE="$(
    df -P / |
    awk 'NR == 2 {
        gsub("%", "", $5)
        print $5
        found=1
    }
    END {
        if (!found)
            exit 1
    }'
)" || {
    log_message ERROR "Unable to retrieve disk usage."
    exit 2
}


# ==========================================
# RECORD RESOURCE INFORMATION
# ==========================================

log_message INFO "CPU Usage: ${CPU_USAGE}%"

log_message INFO "Memory Usage: ${MEMORY_USAGE}%"

log_message INFO "Disk Usage: ${DISK_USAGE}%"


# ==========================================
# THRESHOLD WARNINGS
# ==========================================

check_threshold() {

    local name="$1"
    local value="$2"
    local threshold="$3"

    if awk -v value="$value" -v limit="$threshold" \
        'BEGIN { exit !(value >= limit) }'
    then

        log_message WARN \
            "$name usage has exceeded its threshold (${threshold}%)."

        WARNINGS=1

    else

        log_message INFO \
            "$name usage is within the configured threshold."

    fi

}


check_threshold "CPU" "$CPU_USAGE" "$CPU_THRESHOLD"

check_threshold "Memory" "$MEMORY_USAGE" "$MEMORY_THRESHOLD"

check_threshold "Disk" "$DISK_USAGE" "$DISK_THRESHOLD"


# ==========================================
# APPLICATION HEALTH CHECK
# ==========================================

if curl -fsS --max-time 5 "$HEALTH_URL" >/dev/null 2>&1; then

    log_message INFO "Application health check successful."

else

    log_message WARN "Application health check failed."

    WARNINGS=1

fi


# ==========================================
# FINAL MONITORING STATUS
# ==========================================

if (( WARNINGS == 0 )); then

    log_message INFO "All monitoring checks passed."

else

    log_message WARN "One or more monitoring warnings were detected."

fi


exit "$WARNINGS"
