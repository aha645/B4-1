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
# 로그 회전과 다른 점
#   회전(logrotate)   : "크기" 기준. 로그가 10MB 에 이르면 나누고 10개만 유지
#   보존(이 스크립트) : "시간" 기준. 오래된 로그를 압축해 보관하고, 기한이 지나면 삭제
#
#   로그 하나가 거치는 과정
#     monitor.log -> (10MB, logrotate) -> monitor.<시각>.log -> (7일) -> archive/*.gz -> (30일) -> 삭제
#
# 기호의 뜻
#   $*            함수에 넘긴 값 전체.  info 완료 3건  ->  $* 는 "완료 3건"
#   $f            반복문이 이번에 처리하는 파일의 경로
#   $((a + 1))    정수 계산
#   A && B        A 가 성공하면 B 실행          A || B    A 가 실패하면 B 실행
#   2>/dev/null   오류 메시지를 버림            >&2       출력을 stderr 로 보냄
#
# 아래의 예는 날짜를 과거로 바꾼 시험 파일로 실행한 결과다.
#   log/      old8d.log(8일 전)  new6d.log(6일 전)  held.log(8일 전, 다른 프로그램이 열고 있음)
#   archive/  a31d.gz(31일 전)   a29d.gz(29일 전)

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
#
#   출력 예 (둘 다 종료 코드 1)
#     [2026-12-15 12:36:08] [WARNING] 로그 디렉토리가 없습니다: /nonexistent
#     [2026-12-15 12:36:08] [WARNING] 아카이브 디렉토리를 만들 수 없습니다: /root/archive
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
#     수정한 뒤 지난 시간   세는 날수   6보다 큰가   결과
#     6일 23시간            6           아니요       그대로 둔다
#     7일                   7           예           압축한다
#
# find 출력 예: 8일 된 두 파일만 나오고 6일 된 new6d.log 는 나오지 않는다.
#     log/old8d.log
#     log/held.log
#
# 파일마다 처리하는 과정
#     파일        fuser -s 의 종료 코드     처리
#     held.log    0 (열고 있는 프로그램)    건너뛴다
#     old8d.log   1 (아무도 열지 않음)      압축 -> 이름 변경 -> 원본 삭제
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
    #   f                   log/old8d.log
    #   basename "$f"       old8d.log
    #   date 의 결과        20261215-123608
    #   out                 archive/old8d.log.20261215-123608.gz
    out="$ARCHIVE_DIR/$(basename "$f").$(date '+%Y%m%d-%H%M%S').gz"
    # 임시 파일에 압축을 마친 뒤 이름을 바꾼다. 실패하면 원본은 그대로 남는다.
    # 리다이렉션으로 만든 파일이라 수정 시각이 "보관 시점"이 되고 30일은 여기서부터 센다.
    #   gzip -c : 원본을 그대로 두고 압축 결과를 출력한다
    #   &&      : 압축 -> 이름 변경 -> 원본 삭제. 앞 단계가 성공해야 다음으로 간다
    #       gzip -c old8d.log > ....gz.tmp   실패하면 .tmp 만 지우고 원본은 남긴다
    #       mv ....gz.tmp ....gz             압축이 끝난 파일만 .gz 이름을 갖는다
    #       rm -f old8d.log                  여기까지 성공해야 원본을 지운다
    #   --      : 옵션이 끝났다는 표시. - 로 시작하는 파일 이름을 옵션으로 해석하지 않는다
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
# 반복문의 구조는 1)과 같고, 찾는 폴더와 이름, 기준일만 다르다.
#     a31d.gz   31일   29보다 크다        삭제한다
#     a29d.gz   29일   29보다 크지 않다   그대로 둔다
# .gz 의 수정 시각은 압축해서 보관한 시각이므로, 30일은 로그를 쓴 날이 아니라 보관한 날부터 센다.
while IFS= read -r -d '' f; do
    if rm -f -- "$f"; then
        info "삭제: $f"
        deleted=$((deleted + 1))
    else
        warn "삭제 실패: $f"
    fi
done < <(find "$ARCHIVE_DIR" -maxdepth 1 -type f -name '*.gz' -mtime +$((DELETE_DAYS - 1)) -print0)

# 출력 예: 위의 시험 파일을 모두 처리한 결과
#     [INFO] 압축/이동: log/old8d.log -> archive/old8d.log.20261215-123608.gz
#     [INFO] 사용 중이라 건너뜀: log/held.log
#     [INFO] 삭제: archive/a31d.gz
#     [INFO] 완료: 압축 1 건, 삭제 1 건
info "완료: 압축 $archived 건, 삭제 $deleted 건"
exit "$rc"                              # 경고가 있었으면 1, 없었으면 0
