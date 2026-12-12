#!/usr/bin/env bash
#
# log_retention.sh - 시간 기반 로그 보존 정책
#   1) $LOG_DIR/*.log 중 7일 이상 수정되지 않은 파일을 gzip 으로 압축해 아카이브로 이동
#   2) 아카이브의 *.gz 중 보관한 지 30일 이상 지난 파일 삭제
#   대상이 없으면 정상 종료(0), 처리하지 못한 파일이 있으면 경고 후 1.
#
set -uo pipefail

LOG_DIR="${AGENT_LOG_DIR:-/var/log/agent-app}"
ARCHIVE_DIR="${ARCHIVE_DIR:-/var/log/monitor/agent-app/archive}"
COMPRESS_DAYS=7
DELETE_DAYS=30

rc=0
info() { echo "[INFO] $*"; }
warn() { echo "[$(date '+%F %T')] [WARNING] $*" >&2; rc=1; }

[[ -d $LOG_DIR ]] || { warn "로그 디렉토리가 없습니다: $LOG_DIR"; exit "$rc"; }
[[ -r $LOG_DIR && -w $LOG_DIR && -x $LOG_DIR ]] || { warn "로그 디렉토리 권한이 부족합니다: $LOG_DIR"; exit "$rc"; }
mkdir -p "$ARCHIVE_DIR" 2>/dev/null || { warn "아카이브 디렉토리를 만들 수 없습니다: $ARCHIVE_DIR"; exit "$rc"; }
[[ -r $ARCHIVE_DIR && -w $ARCHIVE_DIR && -x $ARCHIVE_DIR ]] || { warn "아카이브 디렉토리 권한이 부족합니다: $ARCHIVE_DIR"; exit "$rc"; }

archived=0 deleted=0

# find 의 -mtime +6 은 "만 7일 이상", +29 는 "만 30일 이상"을 뜻한다.
while IFS= read -r -d '' f; do
    if fuser -s "$f" 2>/dev/null; then          # 열린 파일을 지우면 이후 로그가 유실된다
        info "사용 중이라 건너뜀: $f"
        continue
    fi
    out="$ARCHIVE_DIR/$(basename "$f").$(date '+%Y%m%d-%H%M%S').gz"
    # 임시 파일에 압축을 마친 뒤 이름을 바꾼다. 실패하면 원본은 그대로 남는다.
    # 리다이렉션으로 만든 파일이라 수정 시각이 "보관 시점"이 되고 30일은 여기서부터 센다.
    if { gzip -c -- "$f" > "$out.tmp"; } 2>/dev/null && mv -- "$out.tmp" "$out" && rm -f -- "$f"; then
        info "압축/이동: $f -> $out"
        archived=$((archived + 1))
    else
        rm -f -- "$out.tmp"
        warn "압축 실패: $f"
    fi
done < <(find "$LOG_DIR" -maxdepth 1 -type f -name '*.log' -mtime +$((COMPRESS_DAYS - 1)) -print0)

while IFS= read -r -d '' f; do
    if rm -f -- "$f"; then
        info "삭제: $f"
        deleted=$((deleted + 1))
    else
        warn "삭제 실패: $f"
    fi
done < <(find "$ARCHIVE_DIR" -maxdepth 1 -type f -name '*.gz' -mtime +$((DELETE_DAYS - 1)) -print0)

info "완료: 압축 $archived 건, 삭제 $deleted 건"
exit "$rc"
