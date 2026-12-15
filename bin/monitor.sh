#!/usr/bin/env bash
# ↑ 셔뱅(shebang): 이 파일을 bash 로 실행하라는 뜻. env 가 PATH 에서 bash 를 찾는다.
#
# monitor.sh - 앱 상태 점검, 자원 수집, 로그 기록
#   종료 코드 0: 정상(경고 포함) / 1: 프로세스·포트 이상 또는 로그 기록 불가
#   cron(agent-admin)에서 매분 실행된다.
#   로그 용량(10MB, 10개)은 logrotate 가 관리한다(server/logrotate-agent-app.conf).
#
# 실행 순서
#   [1] 프로세스 점검  -> 이상하면 exit 1
#   [2] 포트 점검      -> 이상하면 exit 1
#   [3] 방화벽 점검    -> 꺼져 있으면 경고만
#   [4] CPU/메모리/디스크 수집, 임계값 초과 시 경고만
#   [5] monitor.log 에 한 줄 기록
#   [6] 누적 통계 출력
#
# 자주 나오는 문법
#   $(명령)        명령의 출력 결과를 값으로 사용
#   ${변수:-값}    변수가 비어 있거나 없으면 '값'을 사용
#   A && B         A 가 성공하면 B 실행
#   A || B         A 가 실패하면 B 실행
#   2>/dev/null    오류 메시지(stderr, 2번)를 버림
#   >&2            출력을 stderr 로 보냄
#
# $1, $2, $3 의 뜻은 쓰인 곳에 따라 다르다
#   awk '...' 안    : 읽은 줄의 칸 번호. awk 는 한 줄을 공백으로 나눠 번호를 붙인다.
#                       MemTotal:   16449640   kB
#                       $1          $2         $3        ($0 은 줄 전체)
#   셸 함수 안      : 함수를 부를 때 넘긴 값의 순서.
#                       warn_if_over CPU 25.3 20   ->  $1=CPU  $2=25.3  $3=20
#   awk 부분을 작은따옴표로 감싸는 이유: 셸이 $2 를 자기 변수로 바꾸지 않고 awk 에 그대로 넘기게 한다.
#
# awk 의 기본 구조:  awk '조건 { 할 일 }' 파일
#   파일을 한 줄씩 읽어 조건에 맞는 줄에서만 할 일을 실행한다.
#     /^글자/     그 글자로 시작하는 줄          NR == 2    두 번째 줄(NR 은 줄 번호)
#     BEGIN { }   파일을 읽기 전에 한 번 실행    END { }    다 읽은 뒤 한 번 실행
#   -v 이름=값    셸의 값을 awk 변수로 넘긴다
#
# 아래 주석의 "출력 예"는 시험용 컨테이너에서 실제로 얻은 값이다.

# ---------------------------------------------------------------------------
# 실행 환경
# ---------------------------------------------------------------------------

# -u          : 정의하지 않은 변수를 쓰면 오류로 중단(오타 방지)
# -o pipefail : 파이프(A | B)에서 하나라도 실패하면 전체를 실패로 처리
# -e 는 쓰지 않는다. 명령이 실패할 때 경고만 할지 종료할지를 직접 정하기 위해서다.
set -uo pipefail

# 언어 설정을 고정한다. 시스템 언어에 따라 명령의 출력 문구나 소수점 표기가 달라지는 것을 막는다.
export LC_ALL=C

# 명령을 찾을 폴더 목록. cron 의 기본 PATH 는 짧아서 ss, ufw 등이 있는 sbin 이 빠져 있다.
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

# ---------------------------------------------------------------------------
# 설정값: 환경 변수가 있으면 그 값을, 없으면 :- 뒤의 기본값을 쓴다.
#   예) CPU_LIMIT=50 ./monitor.sh  -> 이번 실행만 CPU 임계값 50%
#
# 다른 서비스(예: nginx 웹 서버)를 관제할 때 바꿀 것 - 코드는 고치지 않는다(README 5.2)
#   APP_NAME=nginx  AGENT_PORT=80(또는 443)  AGENT_LOG_DIR=관제 로그 폴더
#   CPU_LIMIT, MEM_LIMIT, DISK_LIMIT = 그 서비스의 평소 사용량에 맞춘 값
#   이 밖에 방화벽 허용 포트와 crontab 의 변수도 함께 바꾼다.
# ---------------------------------------------------------------------------

APP_NAME="${APP_NAME:-agent-app-linux-x86}"         # 점검할 프로세스 이름
PORT="${AGENT_PORT:-15034}"                         # 점검할 TCP 포트
LOG_DIR="${AGENT_LOG_DIR:-/var/log/agent-app}"      # 로그 폴더
LOG_FILE="$LOG_DIR/monitor.log"                     # 기록할 로그 파일

CPU_LIMIT="${CPU_LIMIT:-20}"                        # CPU 경고 기준(%)
MEM_LIMIT="${MEM_LIMIT:-10}"                        # 메모리 경고 기준(%)
DISK_LIMIT="${DISK_LIMIT:-80}"                      # 디스크 경고 기준(%)

# ---------------------------------------------------------------------------
# 함수: 여기서는 정의만 하고, 실제 실행은 아래 "실행 시작"부터다.
# ---------------------------------------------------------------------------

# 실패 사유를 시각과 함께 남기고 스크립트를 종료한다.
fail() {
    # $*  : 함수에 넘긴 인자 전체(메시지)
    # %F  : 2026-12-12 형식의 날짜, %T : 15:55:02 형식의 시각
    # >&2 : stderr 로 출력. cron 에서는 stderr 만 monitor_error.log 에 저장된다.
    echo "[$(date '+%F %T')] [ERROR] $*" >&2
    exit 1                                          # 0 이 아닌 종료 코드 = 실패
}

# 앱의 프로세스 번호(PID)를 출력한다. 찾지 못하면 실패(1)를 돌려준다.
#   pgrep : 이름으로 프로세스를 찾는 명령
#           ps 는 목록을 보여 주는 명령이라 'ps -ef | grep 앱이름'으로 걸러야 하는데,
#           grep 자신도 목록에 나와 앱이 죽어도 살아 있다고 오인할 수 있다. pgrep 은 자신을
#           제외하고, 없으면 실패(1)를 돌려주어 스크립트에서 판단하기 쉽다.
#
#   출력 예: 앱은 부모(실행 준비용)와 자식(실제 서비스) 두 개로 뜬다.
#     $ pgrep -x -- agent-app-linux          $ pgrep -n -x -- agent-app-linux
#     286   (부모)                            288   (자식만)
#     288   (자식)
#
#   -n    : 가장 나중에 시작된 것 하나만(newest). 나중에 생긴 자식, 즉 실제 서비스를 고른다.
#   -x    : 이름이 정확히 같은 것만(exact). 편집기나 grep 처럼 명령줄에 앱 이름이
#           들어 있을 뿐인 프로세스를 앱으로 오인하지 않는다.
#   --    : 옵션이 끝났다는 표시. 뒤의 값을 옵션으로 해석하지 않는다.
#   ${APP_NAME:0:15} : 0번째 글자부터 15자. 커널이 프로세스 이름을 15자까지만 저장하기 때문이다.
#           agent-app-linux-x86(19자) -> agent-app-linux(15자). 19자로 찾으면 아무것도 나오지 않는다.
#
#   찾은 PID 는 로그의 PID: 칸에 적는 데만 쓴다. 아래의 CPU, 메모리, 디스크 값은 이 앱 하나가 아니라
#   서버 전체의 사용률이다. 앱 하나의 메모리는 'ps -o pid,rss,%mem,args -p PID' 로 볼 수 있다(rss 는 kB).
find_app_pid() { pgrep -n -x -- "${APP_NAME:0:15}"; }

# 포트가 연결을 기다리는(LISTEN) 상태면 성공을 돌려준다.
#   ss    : 소켓(포트) 상태를 보는 명령. 같은 일을 하는 netstat 은 오래된 net-tools 패키지라
#           최신 서버에 없는 경우가 많고, 연결이 많으면 느리다. ss 는 기본으로 있고 빠르며,
#           포트 번호를 정확히 지정할 수 있다(grep ':80' 은 8080 도 찾는다).
#   ss -l : 대기 중인 소켓만, -t : TCP 만, -n : 포트를 숫자로, -H : 제목 줄 제거
#   "sport = :포트" : 서버 쪽 포트 번호로 걸러낸다.
#   출력 예: LISTEN 0 1 0.0.0.0:15034 0.0.0.0:*      (포트가 닫혀 있으면 아무것도 나오지 않는다)
#   [[ -n "..." ]]  : 문자열이 비어 있지 않으면 참. 즉 출력이 있으면 포트가 열린 것이다.
port_listening() { [[ -n "$(ss -H -ltn "sport = :$PORT" 2>/dev/null)" ]]; }

# 방화벽이 켜져 있으면 성공을 돌려준다.
firewall_active() {
    # command -v : 명령이 설치되어 있는지 확인. 경로 출력은 필요 없어 버린다.
    if command -v ufw >/dev/null; then
        # ufw 조회는 root 권한이 필요하다. sudoers 에서 이 명령 하나만 허용해 두었다.
        #   sudo -n : 비밀번호가 필요하면 묻지 않고 바로 실패(cron 에서 멈추지 않도록)
        #   grep -q : 출력 없이 찾았는지만 종료 코드로 알려 준다.
        #   ^       : 줄의 시작. 'Status: active' 로 시작하는 줄을 찾는다.
        sudo -n /usr/sbin/ufw status 2>/dev/null | grep -q '^Status: active'
    elif command -v firewall-cmd >/dev/null; then
        # ufw 대신 firewalld 를 쓰는 서버. &> 는 stdout 과 stderr 를 함께 보낸다.
        firewall-cmd --state &>/dev/null
    else
        return 1                                    # 둘 다 없으면 비활성으로 본다
    fi
}

# CPU 누적 시간을 "전체 유휴" 두 숫자로 출력한다.
#   /proc/stat 의 'cpu ' 줄에는 부팅 이후 CPU 가 상태별로 쓴 시간이 쌓여 있다.
#
#   출력 예와 awk 의 칸 번호
#     cpu  17691  143829  32254   55579849  6370    0    1059     0      0  0
#     $1   $2     $3      $4      $5        $6      $7   $8       $9
#          user   nice    system  idle      iowait  irq  softirq  steal
#          일반   낮은    커널    쉼        입출력  장치 장치     가상화로
#          작업   우선순위                  대기    요청 후처리   빼앗긴 시간
#     10, 11번째 칸(guest)은 user, nice 에 이미 포함된 값이라 더하지 않는다.
#
#   awk 부분
#     /^cpu /     'cpu ' 로 시작하는 줄만. 뒤의 공백 때문에 코어별 줄(cpu0, cpu1 ...)은 제외된다
#     for (i = 2; i <= 9; i++) t += $i     2번째부터 9번째 칸까지 차례로 t 에 더한다 = 전체 시간
#                 i 가 2 이면 $i 는 $2, 3 이면 $3 을 뜻한다
#     $5 + $6     idle + iowait = CPU 가 일하지 않은 시간(유휴)
#     print       두 값을 공백으로 나눠 출력한다. 위의 예는 "55781052 55586219" 가 된다
cpu_times() { awk '/^cpu /{ for (i = 2; i <= 9; i++) t += $i; print t, $5 + $6 }' /proc/stat; }

# 최근 1초 동안의 CPU 사용률(%)을 출력한다.
# 누적값을 한 번만 읽으면 부팅 이후 평균이 되므로, 두 번 읽어 늘어난 양을 비교한다.
#
#   계산 예            전체        유휴
#     첫 번째(t1 i1)   55781052    55586219
#     두 번째(t2 i2)   55781658    55586821
#     늘어난 양        606         602         -> (606 - 602) / 606 * 100 = 0.7%
cpu_usage() {
    local t1 i1 t2 i2                               # 함수 안에서만 쓰는 변수
    read -r t1 i1 < <(cpu_times)                    # 첫 번째 측정. 출력된 두 값을 나눠 담는다
    sleep 1                                         # 1초 간격
    read -r t2 i2 < <(cpu_times)                    # 두 번째 측정
    # 사용률 = (전체 증가량 - 유휴 증가량) / 전체 증가량 * 100
    # bash 는 소수 계산을 못 하므로 awk 를 쓴다. -v 는 awk 에 변수를 넘기는 옵션이다.
    # %.1f 는 소수 첫째 자리까지. 증가량이 0이면 0으로 나누지 않도록 0 을 출력한다.
    awk -v t=$((t2 - t1)) -v i=$((i2 - i1)) 'BEGIN { printf "%.1f", (t > 0 ? (t - i) * 100 / t : 0) }'
}

# 메모리 사용률(%)을 출력한다. 앱 하나가 아니라 서버 전체의 값이다.
#
#   /proc/meminfo 출력 예와 awk 의 칸 번호
#     MemTotal:       16449640 kB      전체 메모리
#     MemFree:        15723460 kB      비어 있는 메모리(계산에 넣지 않는다)
#     MemAvailable:   15662720 kB      새 프로그램이 쓸 수 있는 메모리
#     $1              $2       $3
#   MemAvailable 에는 바로 비울 수 있는 캐시도 포함되므로, 이 값을 기준으로 하면 캐시를 사용량으로
#   잘못 세지 않는다.
#
#   awk 부분
#     /^MemTotal:/{t = $2}        MemTotal: 줄의 2번째 칸(숫자)을 t 에 담는다
#     /^MemAvailable:/{a = $2}    MemAvailable: 줄의 2번째 칸을 a 에 담는다
#     END { ... }                 파일을 다 읽은 뒤 한 번 계산한다
#     printf "%.1f"               소수 첫째 자리까지, 줄을 바꾸지 않고 출력한다
#
#   계산 예: (16449640 - 15662720) / 16449640 * 100 = 4.8%
mem_usage() {
    awk '/^MemTotal:/{t = $2} /^MemAvailable:/{a = $2} END { printf "%.1f", (t - a) * 100 / t }' /proc/meminfo
}

# 루트 파티션(/)의 디스크 사용률을 숫자만 출력한다.
#
#   df -P / 출력 예와 awk 의 칸 번호 (-P 는 이름이 길어도 한 줄로 출력하게 한다)
#     Filesystem  1024-blocks  Used    Available  Capacity  Mounted on     <- NR 1(제목)
#     overlay     411959296    431508  411527788  1%        /              <- NR 2
#     $1          $2           $3      $4         $5        $6
#                 전체         사용    남음       사용률    위치
#
#   awk 부분
#     NR == 2              두 번째 줄에서만 실행한다
#     sub(/%/, "", $5)     5번째 칸에서 % 를 찾아 빈 글자로 바꾼다. "1%" -> "1"
#     print $5             숫자만 출력한다. 뒤에서 기준값과 크기를 비교하기 위해서다
disk_usage() { df -P / | awk 'NR == 2 { sub(/%/, "", $5); print $5 }'; }

# 값이 임계값보다 크면 경고를 출력한다. 종료하지는 않는다.
#   사용법: warn_if_over <이름> <값> <임계값>
#   여기의 $1, $2, $3 은 awk 의 칸이 아니라 함수에 넘긴 값이다.
#     warn_if_over CPU 25.3 20   ->  $1=CPU(이름)  $2=25.3(측정값)  $3=20(기준값)
#
#   비교에 awk 를 쓰는 이유: bash 의 [ 25.3 -gt 20 ] 은 소수를 다루지 못해 오류가 난다.
#     -v v="$2" -v l="$3"   셸의 값을 awk 변수 v(측정값), l(기준값)에 넘긴다
#     BEGIN { }             읽을 파일이 없으므로 시작할 때 한 번만 실행한다
#     exit !(v > l)         비교 결과를 종료 코드로 돌려준다. awk 는 참이 1 인데 셸은 0 이
#                           성공이므로 ! 로 뒤집는다
#
#   비교 예             v > l      종료 코드    if 의 판단
#     25.3 과 20        참(1)      0            성공 -> 경고 출력
#     20   과 20        거짓(0)    1            실패 -> 경고 없음("초과"일 때만 경고한다)
#     3.4  과 20        거짓(0)    1            실패 -> 경고 없음
warn_if_over() {
    if awk -v v="$2" -v l="$3" 'BEGIN { exit !(v > l) }'; then
        echo "[WARNING] $1 threshold exceeded ($2% > $3%)"
    fi
}

# 로그 한 줄을 파일 끝에 추가한다.
#   >> 는 이어 쓰기, > 는 지난 기록을 지우고 쓰기다. 변화를 비교하려면 기록이 남아야 한다.
#   실행할 때마다 파일을 새로 열므로, logrotate 가 파일 이름을 바꿔도 다음 기록은 새 파일에 남는다.
append_log() { echo "$1" >> "$LOG_FILE"; }

# ---------------------------------------------------------------------------
# 실행 시작
# ---------------------------------------------------------------------------

echo "====== SYSTEM MONITOR RESULT ======"
echo                                                # 빈 줄
echo "[HEALTH CHECK]"

# [1] 프로세스 점검
# printf 는 줄을 바꾸지 않으므로 결과([OK]/[FAIL])가 같은 줄에 이어서 나온다.
printf "Checking process '%s'... " "$APP_NAME"
# PID 를 pid 에 담는다. 찾지 못하면 { } 안을 실행해 [FAIL] 을 출력하고 종료한다.
pid=$(find_app_pid) || { echo "[FAIL]"; fail "process '$APP_NAME' is not running"; }
echo "[OK] (PID: $pid)"

# [2] 포트 점검: 프로세스가 살아 있어도 포트를 열지 못했을 수 있어 따로 확인한다.
printf "Checking port %s... " "$PORT"
port_listening || { echo "[FAIL]"; fail "TCP port $PORT is not listening"; }
echo "[OK]"

# [3] 방화벽 점검: 꺼져 있어도 서비스는 동작하므로 경고만 하고 계속한다.
printf "Checking firewall... "
if firewall_active; then
    echo "[OK] (active)"
else
    echo "[WARNING] firewall is not active"
fi

# [4] 자원 수집
cpu=$(cpu_usage)                                    # 두 번 측정하므로 약 1초 걸린다
mem=$(mem_usage)
disk=$(disk_usage)
# 하나라도 비어 있으면 잘못된 로그를 남기지 않고 종료한다.
[[ -n $cpu && -n $mem && -n $disk ]] || fail "failed to collect resource usage"

echo
echo "[RESOURCE MONITORING]"
echo "CPU Usage : $cpu%"
echo "MEM Usage : $mem%"
echo "DISK Used : $disk%"
echo
# 임계값을 넘은 항목만 [WARNING] 을 출력한다.
warn_if_over CPU  "$cpu"  "$CPU_LIMIT"
warn_if_over MEM  "$mem"  "$MEM_LIMIT"
warn_if_over DISK "$disk" "$DISK_LIMIT"

# [5] 로그 기록: [YYYY-MM-DD HH:MM:SS] PID:... CPU:..% MEM:..% DISK_USED:..%
# 줄 끝의 \ 는 명령이 다음 줄로 이어진다는 뜻. 기록에 실패하면 종료 코드 1로 끝낸다.
append_log "[$(date '+%F %T')] PID:$pid CPU:$cpu% MEM:$mem% DISK_USED:$disk%" \
    || fail "cannot write $LOG_FILE"

# [6] 누적 통계: report.sh(보너스 1)를 재사용한다. 없거나 실패해도 관제 결과에는 영향이 없다.
# $0 은 이 스크립트의 경로, dirname 은 그 폴더. 즉 같은 폴더의 report.sh 를 가리킨다.
report="$(dirname "$0")/report.sh"
if [[ -x $report ]]; then                           # -x : 실행할 수 있는 파일인지 확인
    echo
    "$report" -f "$LOG_FILE" 2>/dev/null            # -f : 분석할 로그 파일 지정
fi
echo
echo "[INFO] Log appended: $LOG_FILE"               # 마지막 명령이 성공하므로 종료 코드는 0
