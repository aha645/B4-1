#!/usr/bin/env bash
# 컨테이너 안에서 root 로 실행되는 검증 항목. tests/verify.sh 가 호출한다.
set -uo pipefail
umask 022      # docker exec 셸의 umask 가 0 인 환경이 있어 로그인 셸 기본값으로 맞춘다
source /etc/profile.d/agent-app.sh
BIN=$AGENT_HOME/bin
failed=0

run()  { echo; echo "\$ $*"; bash -c "$*" 2>&1; }
pass() { echo "[PASS] $1"; }
bad()  { echo "[FAIL] $1"; failed=1; }
ok()   { local d="$1"; shift; if "$@" &>/dev/null; then pass "$d"; else bad "$d"; fi; }
no()   { local d="$1"; shift; if "$@" &>/dev/null; then bad "$d"; else pass "$d"; fi; }
as()   { local u="$1"; shift; runuser -u "$u" -- "$@"; }

s01_ssh() {
    run "cat /etc/ssh/sshd_config.d/00-agent.conf"
    run "sshd -T | grep -E '^(port|permitrootlogin) '"
    run "ss -tlnp | grep sshd"
    # root 에게 유효한 키를 등록해도 거부되는지 본다(키는 검증 후 제거).
    local t u h; t=$(mktemp -d); ssh-keygen -q -t ed25519 -N '' -f "$t/k"
    for u in root agent-admin; do
        h=$(getent passwd "$u" | cut -d: -f6)
        [[ -e $h/.ssh/authorized_keys ]] && { bad "$h/.ssh/authorized_keys 가 이미 있어 건너뜀"; rm -rf "$t"; return; }
        install -d -o "$u" -g "$u" -m 700 "$h/.ssh"
        install -o "$u" -g "$u" -m 600 "$t/k.pub" "$h/.ssh/authorized_keys"
    done
    local o=(-i "$t/k" -p 20022 -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR)
    echo; echo '$ ssh -p 20022 agent-admin@127.0.0.1 id'; ssh "${o[@]}" agent-admin@127.0.0.1 id 2>&1
    echo; echo '$ ssh -p 20022 root@127.0.0.1 id   (유효한 키를 등록한 상태)'; ssh "${o[@]}" root@127.0.0.1 id 2>&1
    echo
    ok "일반 계정 SSH 접속 허용" ssh "${o[@]}" agent-admin@127.0.0.1 true
    no "root SSH 접속 차단"      ssh "${o[@]}" root@127.0.0.1 true
    no "22번 포트는 리슨하지 않음" bash -c 'ss -H -ltn "sport = :22" | grep -q .'
    rm -rf "$t" /root/.ssh/authorized_keys /home/agent-admin/.ssh/authorized_keys
}

s02_firewall() { run "ufw status verbose"; }

s03_accounts() {
    run "id agent-admin; id agent-dev; id agent-test"
    run "getent group agent-common agent-core"
}

s04_permissions() {
    run "ls -ld /home/agent-admin $AGENT_HOME $AGENT_HOME/* $AGENT_LOG_DIR /var/log/monitor/agent-app/archive"
    run "ls -l $AGENT_HOME/api_keys $BIN"
    run "getfacl -p /home/agent-admin $AGENT_HOME/upload_files $AGENT_HOME/api_keys $AGENT_LOG_DIR"
    echo "# 계정별 실제 접근 시험"
    local u d
    for u in agent-admin agent-dev agent-test; do
        ok "$u: upload_files 쓰기" as "$u" touch "$AGENT_HOME/upload_files/from_$u"
    done
    ok "agent-dev 가 만든 파일을 agent-test 가 수정" as agent-test bash -c "echo x >> $AGENT_HOME/upload_files/from_agent-dev"
    for d in "$AGENT_HOME/api_keys" "$AGENT_LOG_DIR"; do
        for u in agent-admin agent-dev; do
            ok "$u: $d 읽기/쓰기" as "$u" bash -c "ls $d && touch $d/.t && rm $d/.t"
        done
        no "agent-test: $d 조회 차단" as agent-test ls "$d"
        no "agent-test: $d 쓰기 차단" as agent-test touch "$d/.t"
    done
    no "agent-test: 키 파일 읽기 차단"    as agent-test cat "$AGENT_HOME/api_keys/t_secret.key"
    no "agent-test: monitor.sh 실행 차단" as agent-test "$BIN/monitor.sh"
    no "agent-dev: sudo 는 'ufw status' 외 차단" as agent-dev sudo -n /usr/sbin/ufw disable
    rm -f "$AGENT_HOME"/upload_files/from_agent-*
}

s05_app() {
    run "runuser -l agent-admin -c 'env | grep ^AGENT_'"
    run "runuser -u agent-admin -- cat $AGENT_HOME/api_keys/t_secret.key"
    echo; echo '$ docker logs agent-server   (Boot Sequence)'; cat /tmp/boot.txt
    run "ss -tlnp | grep 15034"
    run "ps -o user,pid,ppid,ni,args -C agent-app-linux-x86"
    echo
    ok "Agent READY 출력"      grep -qx 'Agent READY' /tmp/boot.txt
    ok "Boot 5단계 모두 [OK]"  bash -c '[ "$(grep -cE "^\[[1-5]/5\].*\[OK\]" /tmp/boot.txt)" = 5 ]'
    ok "0.0.0.0:15034 LISTEN"  bash -c 'ss -H -ltn | grep -q "0.0.0.0:15034"'
    no "root 로는 앱이 기동되지 않음" bash -lc "$AGENT_HOME/agent-app-linux-x86 | grep 'Agent READY'"
}

s06_monitor() {
    run "ls -l $BIN/monitor.sh"
    echo; echo "# (1) 정상 상태"; run "runuser -u agent-admin -- $BIN/monitor.sh; echo exit=\$?"

    echo; echo "# (2) 실제 부하로 CPU/MEM 경고 확인(yes 3개 + 메모리 점유 2GB)"
    local p=() i
    for i in 1 2 3; do yes >/dev/null & p+=($!); done
    head -c 2G /dev/zero | tail -c 2G | (sleep 12; cat >/dev/null) & 
    sleep 6
    run "runuser -u agent-admin -- $BIN/monitor.sh | tee /tmp/load.txt; echo exit=\${PIPESTATUS[0]}"
    kill "${p[@]}"; wait 2>/dev/null

    echo; echo "# (3) DISK 경고 분기: 실제로 80%를 채우지 않고 임계값만 0으로 낮춰 확인"
    run "runuser -u agent-admin -- env DISK_LIMIT=0 AGENT_LOG_DIR=/tmp $BIN/monitor.sh | tee /tmp/disk.txt | grep WARNING"

    echo; echo "# (4) 방화벽 비활성: 경고만 내고 계속 진행"
    ufw disable >/dev/null
    run "runuser -u agent-admin -- $BIN/monitor.sh > /tmp/fw.txt; echo exit=\$?; cat /tmp/fw.txt"
    ufw --force enable >/dev/null

    echo; echo "# (5) 포트 이상: 리슨하지 않는 포트를 점검"
    run "runuser -u agent-admin -- env AGENT_PORT=15999 $BIN/monitor.sh > /tmp/port.txt; echo exit=\$?; cat /tmp/port.txt"
    echo
    ok "CPU 경고"          grep -q 'WARNING. CPU'  /tmp/load.txt
    ok "MEM 경고"          grep -q 'WARNING. MEM'  /tmp/load.txt
    ok "DISK 경고"         grep -q 'WARNING. DISK' /tmp/disk.txt
    ok "방화벽 경고 후에도 로그 기록" bash -c "grep -q 'firewall is not active' /tmp/fw.txt && grep -q 'Log appended' /tmp/fw.txt"
    no "포트 이상이면 실패 종료" as agent-admin env AGENT_PORT=15999 "$BIN/monitor.sh"
    ok "방화벽 복구됨"      bash -c "ufw status | grep -q 'Status: active'"
    rm -f /tmp/{load,disk,fw,port}.txt /tmp/monitor.log
}

s07_cron() {
    run "crontab -l -u agent-admin"
    run "date '+%F %T'; wc -l < $AGENT_LOG_DIR/monitor.log; tail -n 3 $AGENT_LOG_DIR/monitor.log"
    local a b; a=$(wc -l < "$AGENT_LOG_DIR/monitor.log")
    echo; echo "# 수동 실행 없이 130초 대기"; sleep 130
    run "date '+%F %T'; wc -l < $AGENT_LOG_DIR/monitor.log; tail -n 5 $AGENT_LOG_DIR/monitor.log"
    b=$(wc -l < "$AGENT_LOG_DIR/monitor.log"); echo
    ok "cron 으로 2줄 이상 증가 ($a -> $b)" test $((b - a)) -ge 2
    no "형식에 맞지 않는 줄 없음" grep -qvE '^\[[0-9]{4}(-[0-9]{2}){2} [0-9]{2}(:[0-9]{2}){2}\] PID:[0-9]+ CPU:[0-9.]+% MEM:[0-9.]+% DISK_USED:[0-9]+%$' "$AGENT_LOG_DIR/monitor.log"
}

s08_rotation() {
    # 운영 로그를 건드리지 않도록 임시 디렉토리에서 시험한다.
    local d=/tmp/rot i; install -d -o agent-admin "$d"
    echo "# (1) 기본 한도(10MB) 경계: 10MB 파일에 한 줄이 추가되면 회전"
    as agent-admin truncate -s 10M "$d/monitor.log"
    as agent-admin env AGENT_LOG_DIR=$d "$BIN/monitor.sh" >/dev/null
    run "ls -l $d"
    ok "10MB 도달 시 회전" bash -c "[ \$(ls $d/monitor.[0-9]*.log | wc -l) = 1 ] && [ \$(wc -l < $d/monitor.log) = 1 ]"
    rm -f "$d"/*
    echo; echo "# (2) 개수 제한: 한도를 100바이트로 낮춰 매번 회전시키며 13회 실행"
    for i in $(seq 13); do as agent-admin env AGENT_LOG_DIR=$d MAX_BYTES=100 "$BIN/monitor.sh" >/dev/null; done
    run "ls -l $d"
    ok "현재 파일 포함 10개 유지" bash -c "[ \$(ls $d | wc -l) = 10 ]"
    rm -rf "$d"
}

s09_report() {
    local f=/tmp/sample.log
    printf '%s\n' '[2026-02-25 13:58:01] PID:1 CPU:10.2% MEM:3.2% DISK_USED:23%' \
                  '[2026-02-25 13:59:01] PID:1 CPU:18.7% MEM:5.0% DISK_USED:23%' \
                  '[2026-02-25 14:00:01] PID:1 CPU:25.3% MEM:9.8% DISK_USED:23%' 'broken line' > $f; chmod 644 $f
    echo "# (1) 실제 로그"; run "runuser -u agent-admin -- $BIN/report.sh"
    echo; echo "# (2) 손계산 가능한 예시 로그(평균 CPU 18.1, MEM 6.0)"; run "runuser -u agent-admin -- $BIN/report.sh -f $f"
    echo; echo "# (3) 구간 지정"; run "runuser -u agent-admin -- $BIN/report.sh -f $f -s '2026-02-25 13:59' -e '2026-02-25 13:59:30'"
    run "runuser -u agent-admin -- $BIN/report.sh -f $f -s 2026-13-01; echo exit=\$?"
    echo
    ok "평균 계산 일치" bash -c "$BIN/report.sh -f $f 2>/dev/null | grep -A1 CPU | grep -q '18.1%'"
    ok "구간 샘플 1개"  bash -c "$BIN/report.sh -f $f -s '2026-02-25 13:59' -e '2026-02-25 13:59:30' 2>/dev/null | grep -q 'Data Points: 1 '"
    rm -f $f
}

s10_retention() {
    local l=/tmp/ret/log a=/tmp/ret/archive; install -d -o agent-admin /tmp/ret $l $a
    local r="runuser -u agent-admin -- env AGENT_LOG_DIR=$l ARCHIVE_DIR=$a $BIN/log_retention.sh"
    echo "# (1) 대상 0개"; run "$r; echo exit=\$?"
    as agent-admin bash -c "echo old > $l/old8d.log; echo new > $l/new6d.log; echo held > $l/held.log; echo x > $a/a31d.gz; echo x > $a/a29d.gz
        touch -d '8 days ago' $l/old8d.log $l/held.log; touch -d '6 days ago' $l/new6d.log; touch -d '31 days ago' $a/a31d.gz; touch -d '29 days ago' $a/a29d.gz"
    runuser -u agent-admin -- sleep 5 < $l/held.log & sleep 1
    echo; echo "# (2) 8일/6일/사용 중 로그, 31일/29일 아카이브"
    run "ls -l --time-style=long-iso $l $a"; run "$r; echo exit=\$?"; run "ls -l --time-style=long-iso $l $a"; echo
    ok "8일 로그 압축/이동(내용 보존)" bash -c "[ ! -e $l/old8d.log ] && [ \"\$(zcat $a/old8d.log.*.gz)\" = old ]"
    ok "6일 로그 유지" test -e $l/new6d.log
    ok "사용 중인 로그 유지" test -e $l/held.log
    ok "31일 아카이브 삭제" test ! -e $a/a31d.gz
    ok "29일 아카이브 유지" test -e $a/a29d.gz
    wait; rm -rf /tmp/ret
    echo; echo "# (3) 예외 처리"
    run "runuser -u agent-admin -- env AGENT_LOG_DIR=/nonexistent $BIN/log_retention.sh; echo exit=\$?"
    run "runuser -u agent-admin -- env ARCHIVE_DIR=/root/archive $BIN/log_retention.sh; echo exit=\$?"
}

s11_app_down() {
    echo "# Ctrl+C(SIGINT)로 앱을 종료한 뒤의 관제 결과"
    run "pkill -INT -n -x agent-app-linux; sleep 3; pgrep -x agent-app-linux || echo '앱 프로세스 없음'"
    run "runuser -u agent-admin -- $BIN/monitor.sh; echo exit=\$?"
    echo; echo "# 다음 분 cron 실행이 실패 사유를 남기는지 확인"; sleep 65
    run "tail -n 2 $AGENT_LOG_DIR/monitor_error.log"; echo
    no "프로세스 이상이면 실패 종료" as agent-admin "$BIN/monitor.sh"
    ok "cron 실패 사유 기록" grep -q 'is not running' "$AGENT_LOG_DIR/monitor_error.log"
}

"s$1"
exit $failed
