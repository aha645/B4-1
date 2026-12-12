#!/usr/bin/env bash
#
# monitor.sh - 앱 상태 점검, 자원 수집, 로그 기록
#   종료 코드 0: 정상(경고 포함) / 1: 프로세스·포트 이상 또는 로그 기록 불가
#   cron(agent-admin)에서 매분 실행된다.
#
set -uo pipefail
export LC_ALL=C
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin   # cron 의 PATH 는 sbin 을 포함하지 않음

APP_NAME="${APP_NAME:-agent-app-linux-x86}"
PORT="${AGENT_PORT:-15034}"
LOG_DIR="${AGENT_LOG_DIR:-/var/log/agent-app}"
LOG_FILE="$LOG_DIR/monitor.log"

CPU_LIMIT="${CPU_LIMIT:-20}"
MEM_LIMIT="${MEM_LIMIT:-10}"
DISK_LIMIT="${DISK_LIMIT:-80}"

MAX_BYTES="${MAX_BYTES:-$((10 * 1024 * 1024))}"   # 파일당 최대 10MB
MAX_FILES="${MAX_FILES:-10}"                      # 현재 파일 포함 최대 10개

fail() {    # 실패 사유는 시각과 함께 stderr 로 남긴다
    echo "[$(date '+%F %T')] [ERROR] $*" >&2
    exit 1
}

# 커널의 프로세스 이름(comm)은 15자로 잘린다. comm 을 정확히 비교하면 명령줄에 앱 이름이
# 들어 있을 뿐인 프로세스(편집기, grep 등)를 오인하지 않는다. 앱은 부모(부트로더)와
# 자식(실제 서비스) 두 프로세스로 뜨므로 나중에 생긴 자식(-n)을 고른다.
find_app_pid() { pgrep -n -x -- "${APP_NAME:0:15}"; }

port_listening() { [[ -n "$(ss -H -ltn "sport = :$PORT" 2>/dev/null)" ]]; }

firewall_active() {
    # ufw 조회는 root 권한이 필요하다. sudoers 에 이 명령만 허용되어 있다.
    if command -v ufw >/dev/null; then
        sudo -n /usr/sbin/ufw status 2>/dev/null | grep -q '^Status: active'
    elif command -v firewall-cmd >/dev/null; then
        firewall-cmd --state &>/dev/null
    else
        return 1
    fi
}

# 부팅 이후 누적값인 /proc/stat 을 1초 간격으로 두 번 읽어 그 구간의 사용률을 구한다.
cpu_times() { awk '/^cpu /{ for (i = 2; i <= 9; i++) t += $i; print t, $5 + $6 }' /proc/stat; }
cpu_usage() {
    local t1 i1 t2 i2
    read -r t1 i1 < <(cpu_times)
    sleep 1
    read -r t2 i2 < <(cpu_times)
    awk -v t=$((t2 - t1)) -v i=$((i2 - i1)) 'BEGIN { printf "%.1f", (t > 0 ? (t - i) * 100 / t : 0) }'
}
mem_usage() {   # 회수 가능한 캐시는 사용량에서 제외(MemAvailable 기준)
    awk '/^MemTotal:/{t = $2} /^MemAvailable:/{a = $2} END { printf "%.1f", (t - a) * 100 / t }' /proc/meminfo
}
disk_usage() { df -P / | awk 'NR == 2 { sub(/%/, "", $5); print $5 }'; }

warn_if_over() {    # warn_if_over <이름> <값> <임계값>
    if awk -v v="$2" -v l="$3" 'BEGIN { exit !(v > l) }'; then
        echo "[WARNING] $1 threshold exceeded ($2% > $3%)"
    fi
}

# 새 줄을 더하면 한도를 넘는 경우 monitor.<시각>.log 로 넘기고, 오래된 파일부터 지운다.
# 확장자를 .log 로 유지해 보존 정책(log_retention.sh)의 *.log 대상에도 포함되게 한다.
rotate_if_needed() {    # rotate_if_needed <추가할 바이트>
    local size old
    size=$(stat -c %s "$LOG_FILE" 2>/dev/null || echo 0)
    (( size > 0 && size + $1 > MAX_BYTES )) || return 0
    mv -n -- "$LOG_FILE" "$LOG_DIR/monitor.$(date '+%Y%m%d-%H%M%S').log"
    old=("$LOG_DIR"/monitor.[0-9]*.log)               # 이름순 = 시간순
    while (( ${#old[@]} > MAX_FILES - 1 )); do
        rm -f -- "${old[0]}"
        old=("${old[@]:1}")
    done
}

append_log() {
    local line="$1"
    (
        flock -w 10 9 || exit 1                       # 수동 실행과 cron 실행이 겹칠 때를 대비
        rotate_if_needed $(( ${#line} + 1 ))
        echo "$line" >> "$LOG_FILE"
    ) 9< "$LOG_DIR"
}

echo "====== SYSTEM MONITOR RESULT ======"
echo
echo "[HEALTH CHECK]"
printf "Checking process '%s'... " "$APP_NAME"
pid=$(find_app_pid) || { echo "[FAIL]"; fail "process '$APP_NAME' is not running"; }
echo "[OK] (PID: $pid)"

printf "Checking port %s... " "$PORT"
port_listening || { echo "[FAIL]"; fail "TCP port $PORT is not listening"; }
echo "[OK]"

printf "Checking firewall... "
if firewall_active; then
    echo "[OK] (active)"
else
    echo "[WARNING] firewall is not active"
fi

cpu=$(cpu_usage)
mem=$(mem_usage)
disk=$(disk_usage)
[[ -n $cpu && -n $mem && -n $disk ]] || fail "failed to collect resource usage"

echo
echo "[RESOURCE MONITORING]"
echo "CPU Usage : $cpu%"
echo "MEM Usage : $mem%"
echo "DISK Used : $disk%"
echo
warn_if_over CPU  "$cpu"  "$CPU_LIMIT"
warn_if_over MEM  "$mem"  "$MEM_LIMIT"
warn_if_over DISK "$disk" "$DISK_LIMIT"

append_log "[$(date '+%F %T')] PID:$pid CPU:$cpu% MEM:$mem% DISK_USED:$disk%" \
    || fail "cannot write $LOG_FILE"

# 누적 통계는 report.sh(보너스 1)를 재사용한다. 없거나 실패해도 관제 결과에는 영향이 없다.
report="$(dirname "$0")/report.sh"
if [[ -x $report ]]; then
    echo
    "$report" -f "$LOG_FILE" 2>/dev/null
fi
echo
echo "[INFO] Log appended: $LOG_FILE"
