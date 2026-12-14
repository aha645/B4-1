#!/usr/bin/env bash
#
# log_retention.sh - 시간 기반 로그 보존 정책
#   1) $LOG_DIR/*.log 중 7일 이상 수정되지 않은 파일을 gzip 으로 압축해 아카이브로 이동
#   2) 아카이브의 *.gz 중 보관한 지 30일 이상 지난 파일 삭제
#   대상이 없으면 정상 종료(0), 처리하지 못한 파일이 있으면 경고 후 1.
#   cron(agent-admin)에서 매일 03:10 에 실행된다.
#   앱과 같은 계정(agent-admin)으로 실행해야 한다. 컨테이너의 root 는 다른 계정이 연 파일을
#   조회하지 못할 수 있어, fuser 로 사용 중인 로그를 가려내지 못한다.
#
# monitor.sh 의 로그 회전과 다른 점
#   회전(monitor.sh)  : "크기" 기준. monitor.log 가 10MB 를 넘으면 나누고 10개만 유지
#   보존(이 스크립트) : "시간" 기준. 오래된 로그를 압축해 보관하고, 기한이 지나면 삭제

# -u 정의하지 않은 변수 사용 시 중단 / pipefail 파이프 안의 실패도 감지
# -e 는 쓰지 않는다. 파일 하나가 실패해도 나머지는 계속 처리하기 위해서다.
set -uo pipefail

# 환경 변수가 있으면 그 값을, 없으면 :- 뒤의 기본값을 쓴다.
LOG_DIR="${AGENT_LOG_DIR:-/var/log/agent-app}"                      # 정리할 로그 폴더
ARCHIVE_DIR="${ARCHIVE_DIR:-/var/log/monitor/agent-app/archive}"    # 압축 파일 보관 폴더
COMPRESS_DAYS=7                                                     # 압축 기준(일)
DELETE_DAYS=30                                                      # 삭제 기준(일)

rc=0                                    # 종료 코드. 경고가 한 번이라도 나오면 1 로 바뀐다
info() { echo "[INFO] $*"; }            # 진행 상황은 화면(stdout)으로
# 경고는 시각과 함께 stderr 로. cron 에서는 stderr 만 monitor_error.log 에 저장된다.
warn() { echo "[$(date '+%F %T')] [WARNING] $*" >&2; rc=1; }

# ---------------------------------------------------------------------------
# 사전 점검: 문제가 있으면 아무것도 건드리지 않고 경고 후 종료한다.
#   -d 폴더가 있는가 / -r 읽기 / -w 쓰기 / -x 폴더 안으로 들어가기
#   파일을 지우거나 옮기려면 파일이 아니라 "폴더"의 쓰기 권한이 필요하다.
# ---------------------------------------------------------------------------
[[ -d $LOG_DIR ]] || { warn "로그 디렉토리가 없습니다: $LOG_DIR"; exit "$rc"; }
[[ -r $LOG_DIR && -w $LOG_DIR && -x $LOG_DIR ]] || { warn "로그 디렉토리 권한이 부족합니다: $LOG_DIR"; exit "$rc"; }
# 보관 폴더는 없으면 만든다. -p 는 중간 폴더까지 만들고, 이미 있어도 오류를 내지 않는다.
mkdir -p "$ARCHIVE_DIR" 2>/dev/null || { warn "아카이브 디렉토리를 만들 수 없습니다: $ARCHIVE_DIR"; exit "$rc"; }
[[ -r $ARCHIVE_DIR && -w $ARCHIVE_DIR && -x $ARCHIVE_DIR ]] || { warn "아카이브 디렉토리 권한이 부족합니다: $ARCHIVE_DIR"; exit "$rc"; }

archived=0 deleted=0                    # 처리한 파일 수

# ---------------------------------------------------------------------------
# 1) 오래된 로그 압축
# ---------------------------------------------------------------------------
# find 의 -mtime +6 은 "만 7일 이상", +29 는 "만 30일 이상"을 뜻한다.
# (하루가 안 되는 부분을 버린 뒤 "6보다 큰" 값을 찾기 때문에 기준일에서 1을 뺀다)
#
# 반복문의 구조: while ... done < <(find ...)  find 가 찾은 파일을 하나씩 f 에 담아 처리한다.
#   find -print0 과 read -d '' : 파일 이름을 널 문자로 구분해 공백이 든 이름도 안전하다
#   IFS= 과 -r                 : 이름 앞뒤의 공백과 역슬래시를 바꾸지 않고 그대로 읽는다
while IFS= read -r -d '' f; do
    # fuser -s : 파일을 열고 있는 프로세스가 있으면 성공(0). -s 는 출력하지 않는다.
    if fuser -s "$f" 2>/dev/null; then          # 열린 파일을 지우면 이후 로그가 유실된다
        info "사용 중이라 건너뜀: $f"
        continue                                # 다음 파일로 넘어간다
    fi
    # basename 은 경로에서 파일 이름만 남긴다. 시각을 붙여 같은 이름끼리 덮어쓰지 않게 한다.
    out="$ARCHIVE_DIR/$(basename "$f").$(date '+%Y%m%d-%H%M%S').gz"
    # 임시 파일에 압축을 마친 뒤 이름을 바꾼다. 실패하면 원본은 그대로 남는다.
    # 리다이렉션으로 만든 파일이라 수정 시각이 "보관 시점"이 되고 30일은 여기서부터 센다.
    #   gzip -c : 원본을 그대로 두고 압축 결과를 출력한다
    #   &&      : 압축 -> 이름 변경 -> 원본 삭제. 앞 단계가 성공해야 다음으로 간다
    if { gzip -c -- "$f" > "$out.tmp"; } 2>/dev/null && mv -- "$out.tmp" "$out" && rm -f -- "$f"; then
        info "압축/이동: $f -> $out"
        archived=$((archived + 1))
    else
        rm -f -- "$out.tmp"                     # 만들다 만 임시 파일 정리
        warn "압축 실패: $f"
    fi
# -maxdepth 1 하위 폴더 제외 / -type f 일반 파일만 / -name '*.log' 이름이 .log 로 끝나는 것
done < <(find "$LOG_DIR" -maxdepth 1 -type f -name '*.log' -mtime +$((COMPRESS_DAYS - 1)) -print0)

# ---------------------------------------------------------------------------
# 2) 기한이 지난 아카이브 삭제
# ---------------------------------------------------------------------------
while IFS= read -r -d '' f; do
    if rm -f -- "$f"; then
        info "삭제: $f"
        deleted=$((deleted + 1))
    else
        warn "삭제 실패: $f"
    fi
done < <(find "$ARCHIVE_DIR" -maxdepth 1 -type f -name '*.gz' -mtime +$((DELETE_DAYS - 1)) -print0)

info "완료: 압축 $archived 건, 삭제 $deleted 건"
exit "$rc"                              # 경고가 있었으면 1, 없었으면 0
