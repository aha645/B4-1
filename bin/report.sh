#!/usr/bin/env bash
#
# report.sh - monitor.log 요약(평균/최대/최소/샘플 수)
#   사용법: report.sh [-s 시작] [-e 종료] [-f 로그파일]
#   시각 형식: 'YYYY-MM-DD' 또는 'YYYY-MM-DD HH:MM[:SS]'
#   -f 가 없으면 회전된 monitor.<시각>.log 까지 함께 분석한다.
#
# (주의) 위의 3~6번째 줄은 -h 도움말로 그대로 출력되므로 줄 위치를 바꾸지 않는다.
#
# 실행 순서
#   [1] 옵션(-s, -e, -f) 해석과 시각 검증
#   [2] 분석할 로그 파일 결정
#   [3] awk 로 한 줄씩 읽어 통계 계산 후 출력
#
# 종료 코드 0: 정상 / 1: 잘못된 옵션이나 파일 / 2: 해당 구간에 샘플이 없음

# -u 정의하지 않은 변수 사용 시 중단 / pipefail 파이프 안의 실패도 감지
set -uo pipefail
# 언어 설정을 고정해 소수점 표기와 문자 비교 순서가 시스템마다 달라지지 않게 한다.
export LC_ALL=C

# 환경 변수가 있으면 그 값을, 없으면 :- 뒤의 기본값을 쓴다.
LOG_DIR="${AGENT_LOG_DIR:-/var/log/agent-app}"
start="" end="" file=""                 # 옵션 값을 담을 변수. 비어 있으면 "지정 안 함"

# 도움말: 이 파일($0)의 3~6번째 줄에서 앞의 '# ' 를 지우고 출력한다.
#   sed -n 은 지정한 줄만 출력, s/찾을것/바꿀것/ 은 치환, 끝의 p 는 치환한 줄 출력
usage() { sed -n '3,6s/^# \{0,1\}//p' "$0"; }
# 오류 메시지를 stderr(>&2)로 출력하고 종료한다. $* 는 넘긴 인자 전체다.
die()   { echo "[ERROR] $*" >&2; exit 1; }

# 시각을 검증하고 'YYYY-MM-DD HH:MM:SS' 로 맞춘다. 생략된 부분은 $2(시작/끝 시각)로 채운다.
#   사용법: normalize <입력한 시각> <채울 시각>
#   예) normalize '2026-12-12' 23:59:59        -> 2026-12-12 23:59:59
#       normalize '2026-12-12 15:50' 00:00:00  -> 2026-12-12 15:50:00
normalize() {
    local v="$1" fill="$2"
    # case 는 값의 모양에 따라 나눈다. ? 는 아무 글자 하나, '\ ' 는 공백 글자를 뜻한다.
    case "$v" in
        ????-??-??)            v="$v $fill" ;;              # 날짜만: 시각을 통째로 채운다
        ????-??-??\ ??:??)     v="$v:${fill:6:2}" ;;        # 초가 없음: fill 의 초(7번째 글자부터 2자)를 붙인다
        ????-??-??\ ??:??:??)  ;;                           # 완전한 형식: 그대로 쓴다
        *) return 1 ;;                                      # 그 밖의 모양은 실패
    esac
    # 실제로 있는 시각인지 확인한다. date 가 해석한 결과가 입력과 같아야 통과다.
    # 13월처럼 없는 날짜는 date 가 실패해 결과가 비므로 걸러진다.
    [[ "$(date -d "$v" '+%F %T' 2>/dev/null)" == "$v" ]] || return 1
    echo "$v"
}

# [1] 옵션 해석
# getopts 는 옵션을 하나씩 꺼내 opt 에 담는다. 글자 뒤의 : 는 값이 필요하다는 뜻이고(s: e: f:),
# 그 값은 OPTARG 에 들어온다. 맨 앞의 : 는 기본 오류 메시지를 끄고 직접 처리하겠다는 뜻이다.
while getopts ':s:e:f:h' opt; do
    case $opt in
        # 날짜만 쓰면 시작은 그날 0시, 종료는 그날 23:59:59 로 채운다.
        s) start=$(normalize "$OPTARG" 00:00:00) || die "잘못된 시작 시각: $OPTARG" ;;
        e) end=$(normalize "$OPTARG" 23:59:59)   || die "잘못된 종료 시각: $OPTARG" ;;
        f) file="$OPTARG" ;;
        h) usage; exit 0 ;;
        *) usage >&2; exit 1 ;;         # 모르는 옵션이거나 값이 빠진 경우
    esac
done
# 둘 다 지정했다면 시작이 종료보다 늦지 않은지 확인한다(-z 는 비어 있으면 참).
# 연-월-일 시:분:초 형식은 자릿수가 같아 문자열로 비교해도 시간 순서와 같다.
[[ -z $start || -z $end || ! $start > $end ]] || die "시작 시각이 종료 시각보다 늦습니다."

# [2] 분석할 파일 결정
if [[ -n $file ]]; then
    files=("$file")                     # -f 로 지정한 파일 하나만
else
    # nullglob: 일치하는 파일이 없으면 패턴 글자가 그대로 남지 않고 빈 목록이 된다.
    # 회전된 로그(이름순 = 시간순)를 먼저, 현재 로그를 마지막에 두어 시간 순서를 맞춘다.
    # monitor.lo[g] 는 monitor.log 와 같은 뜻이지만, 패턴이므로 파일이 없으면 목록에서 빠진다.
    shopt -s nullglob
    files=("$LOG_DIR"/monitor.[0-9]*.log "$LOG_DIR"/monitor.lo[g])
    shopt -u nullglob
fi
# ${#files[@]} 는 목록의 개수
(( ${#files[@]} > 0 )) || die "분석할 로그가 없습니다: $LOG_DIR/monitor.log"
# 모든 파일이 일반 파일(-f)이고 읽을 수 있는지(-r) 먼저 확인한다.
for f in "${files[@]}"; do
    [[ -f $f && -r $f ]] || die "로그를 읽을 수 없습니다: $f"
done

# [3] 통계 계산
# awk 는 파일을 한 줄씩 읽으며 "조건 { 동작 }"을 실행한다. 공백으로 나눈 칸은 $1, $2 ... 이다.
#   [2026-12-12 20:05:02] PID:271 CPU:1.9% MEM:4.7% DISK_USED:1%
#   $1          $2        $3      $4       $5       $6
# -v 는 셸의 값을 awk 변수로 넘긴다(s: 시작 시각, e: 종료 시각).
awk -v s="$start" -v e="$end" '
    # 값 하나를 통계에 반영한다. k 는 항목 이름(CPU 등), v 는 값.
    # sum, max, min 은 항목 이름을 열쇠로 쓰는 배열이고, maxat/minat 은 그때의 시각이다.
    # 첫 샘플(n == 1)은 비교할 값이 없으므로 그대로 최대이자 최소가 된다.
    function add(k, v) {
        sum[k] += v
        if (n == 1 || v > max[k]) { max[k] = v; maxat[k] = ts }
        if (n == 1 || v < min[k]) { min[k] = v; minat[k] = ts }
    }
    # 항목 하나의 결과를 출력한다. %.1f 는 소수 첫째 자리까지, %% 는 % 글자.
    function show(k) {
        printf "[%s]\n", k
        printf "Average : %.1f%%\n", sum[k] / n
        printf "Maximum : %.1f%% at %s\n", max[k], maxat[k]
        printf "Minimum : %.1f%% at %s\n", min[k], minat[k]
    }
    # 형식이 깨진 줄은 통계에서 제외한다.
    # /.../ 는 정규식, 앞의 ! 는 "일치하지 않으면". 개수만 세고 next 로 다음 줄로 넘어간다.
    !/^\[[0-9-]+ [0-9:]+\] PID:[0-9]+ CPU:[0-9.]+% MEM:[0-9.]+% DISK_USED:[0-9.]+%$/ { bad++; next }
    # 형식이 맞는 줄마다 실행된다.
    {
        ts = substr($0, 2, 19)          # 줄의 2번째 글자부터 19자 = 대괄호 안의 시각
        # 지정한 구간 밖이면 건너뛴다. 시작과 종료 시각 자체는 포함된다.
        if ((s != "" && ts < s) || (e != "" && ts > e)) next
        # "CPU:1.9%" 를 : 로 나누면 c[1]="CPU", c[2]="1.9%" 가 된다.
        split($4, c, ":"); split($5, m, ":"); split($6, d, ":")
        n++                             # 샘플 수
        if (n == 1) first = ts          # 첫 샘플의 시각
        last = ts                       # 마지막 샘플의 시각(계속 갱신)
        # + 0 은 "1.9%" 를 숫자 1.9 로 바꾼다(뒤의 % 는 무시된다).
        add("CPU", c[2] + 0); add("Memory", m[2] + 0); add("Disk", d[2] + 0)
    }
    # END 는 모든 줄을 읽은 뒤 한 번 실행된다.
    END {
        if (bad) printf "[WARNING] skipped %d malformed line(s)\n", bad > "/dev/stderr"
        # 샘플이 없으면 0 으로 나누게 되므로 경고만 하고 끝낸다.
        if (!n) { print "[WARNING] no samples in range" > "/dev/stderr"; exit 2 }
        print "====== STATISTICS REPORT ======"
        show("CPU"); show("Memory"); show("Disk")
        print "[Samples]"
        printf "Data Points: %d samples\n", n
        printf "Period     : %s ~ %s\n", first, last
    }
' "${files[@]}"
