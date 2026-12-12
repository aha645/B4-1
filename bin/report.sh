#!/usr/bin/env bash
#
# report.sh - monitor.log 요약(평균/최대/최소/샘플 수)
#   사용법: report.sh [-s 시작] [-e 종료] [-f 로그파일]
#   시각 형식: 'YYYY-MM-DD' 또는 'YYYY-MM-DD HH:MM[:SS]'
#   -f 가 없으면 회전된 monitor.<시각>.log 까지 함께 분석한다.
#
set -uo pipefail
export LC_ALL=C

LOG_DIR="${AGENT_LOG_DIR:-/var/log/agent-app}"
start="" end="" file=""

usage() { sed -n '3,6s/^# \{0,1\}//p' "$0"; }
die()   { echo "[ERROR] $*" >&2; exit 1; }

# 시각을 검증하고 'YYYY-MM-DD HH:MM:SS' 로 맞춘다. 생략된 부분은 $2(시작/끝 시각)로 채운다.
normalize() {
    local v="$1" fill="$2"
    case "$v" in
        ????-??-??)            v="$v $fill" ;;
        ????-??-??\ ??:??)     v="$v:${fill:6:2}" ;;
        ????-??-??\ ??:??:??)  ;;
        *) return 1 ;;
    esac
    [[ "$(date -d "$v" '+%F %T' 2>/dev/null)" == "$v" ]] || return 1
    echo "$v"
}

while getopts ':s:e:f:h' opt; do
    case $opt in
        s) start=$(normalize "$OPTARG" 00:00:00) || die "잘못된 시작 시각: $OPTARG" ;;
        e) end=$(normalize "$OPTARG" 23:59:59)   || die "잘못된 종료 시각: $OPTARG" ;;
        f) file="$OPTARG" ;;
        h) usage; exit 0 ;;
        *) usage >&2; exit 1 ;;
    esac
done
[[ -z $start || -z $end || ! $start > $end ]] || die "시작 시각이 종료 시각보다 늦습니다."

if [[ -n $file ]]; then
    files=("$file")
else
    shopt -s nullglob
    files=("$LOG_DIR"/monitor.[0-9]*.log "$LOG_DIR"/monitor.lo[g])
    shopt -u nullglob
fi
(( ${#files[@]} > 0 )) || die "분석할 로그가 없습니다: $LOG_DIR/monitor.log"
for f in "${files[@]}"; do
    [[ -f $f && -r $f ]] || die "로그를 읽을 수 없습니다: $f"
done

awk -v s="$start" -v e="$end" '
    function add(k, v) {
        sum[k] += v
        if (n == 1 || v > max[k]) { max[k] = v; maxat[k] = ts }
        if (n == 1 || v < min[k]) { min[k] = v; minat[k] = ts }
    }
    function show(k) {
        printf "[%s]\n", k
        printf "Average : %.1f%%\n", sum[k] / n
        printf "Maximum : %.1f%% at %s\n", max[k], maxat[k]
        printf "Minimum : %.1f%% at %s\n", min[k], minat[k]
    }
    # 형식이 깨진 줄은 통계에서 제외한다.
    !/^\[[0-9-]+ [0-9:]+\] PID:[0-9]+ CPU:[0-9.]+% MEM:[0-9.]+% DISK_USED:[0-9.]+%$/ { bad++; next }
    {
        ts = substr($0, 2, 19)
        if ((s != "" && ts < s) || (e != "" && ts > e)) next
        split($4, c, ":"); split($5, m, ":"); split($6, d, ":")
        n++
        if (n == 1) first = ts
        last = ts
        add("CPU", c[2] + 0); add("Memory", m[2] + 0); add("Disk", d[2] + 0)
    }
    END {
        if (bad) printf "[WARNING] skipped %d malformed line(s)\n", bad > "/dev/stderr"
        if (!n) { print "[WARNING] no samples in range" > "/dev/stderr"; exit 2 }
        print "====== STATISTICS REPORT ======"
        show("CPU"); show("Memory"); show("Disk")
        print "[Samples]"
        printf "Data Points: %d samples\n", n
        printf "Period     : %s ~ %s\n", first, last
    }
' "${files[@]}"
