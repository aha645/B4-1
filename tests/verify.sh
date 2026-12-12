#!/usr/bin/env bash
# 호스트에서 실행: 전 항목을 검증하고 결과를 docs/evidence/*.txt 로 저장한다(약 5분).
# 주의: 검증 중 방화벽과 앱을 잠시 중지하며, 마지막에 컨테이너를 재시작해 복구한다.
set -uo pipefail
cd "$(dirname "$0")/.."
C=agent-server OUT=docs/evidence rc=0
mkdir -p "$OUT"

wait_ready() {  # 마지막 시작 이후의 로그에 Agent READY 가 나올 때까지 최대 60초 대기
    local since i; since=$(docker inspect -f '{{.State.StartedAt}}' $C)
    for i in $(seq 60); do
        docker logs --since "$since" $C 2>&1 | grep -qx 'Agent READY' && return 0
        sleep 1
    done
    return 1
}
boot_log() { docker logs --since "$(docker inspect -f '{{.State.StartedAt}}' $C)" $C 2>&1 | sed -n '/Starting Agent Boot/,/Agent listening/p'; }

wait_ready || { echo "앱이 준비되지 않았습니다" >&2; exit 1; }
docker cp -q tests/checks.sh $C:/tmp/checks.sh
boot_log | docker exec -i $C sh -c 'cat > /tmp/boot.txt'

for s in 01_ssh 02_firewall 03_accounts 04_permissions 05_app 06_monitor 07_cron 08_rotation 09_report 10_retention 11_app_down; do
    echo "== $s"
    docker exec $C bash /tmp/checks.sh "$s" > "$OUT/$s.txt" 2>&1 || rc=1
    if [[ $s == 02_firewall ]]; then
        # 허용하지 않은 8080 에 실제 서비스를 띄우고, 다른 컨테이너에서 접속을 시도한다.
        docker exec $C /usr/sbin/sshd -p 8080 -o PidFile=/run/sshd-8080.pid
        net=$(docker inspect -f '{{range $k,$v := .NetworkSettings.Networks}}{{$k}}{{end}}' $C)
        {
            echo; echo '$ ss -ltn | grep 8080   (시험용 서비스)'; docker exec $C sh -c 'ss -ltn | grep 8080'
            echo; echo "# 별도 컨테이너에서 접속 시험"
            docker run --rm --network "$net" --entrypoint bash agent-server:b4-1 -c '
                t() { timeout 3 bash -c "</dev/tcp/agent-server/$1" 2>/dev/null && r=open || r=blocked
                      [ $r = $2 ] && echo "[PASS] $1/tcp $r" || { echo "[FAIL] $1/tcp $r"; f=1; }; }
                f=0; t 20022 open; t 15034 open; t 8080 blocked; exit $f'
        } >> "$OUT/$s.txt" 2>&1 || rc=1
        docker exec $C sh -c 'kill $(cat /run/sshd-8080.pid)'
    fi
    grep -E '^\[(PASS|FAIL)\]' "$OUT/$s.txt"
done

echo "== 12_restart"
docker restart $C >/dev/null
{
    echo '$ docker restart agent-server'
    if wait_ready; then echo "[PASS] 재시작 후 앱 자동 기동"; else echo "[FAIL] 재시작 후 앱 자동 기동"; rc=1; fi
    docker exec -u agent-admin $C /home/agent-admin/agent-app/bin/monitor.sh || rc=1
} > "$OUT/12_restart.txt" 2>&1
grep -E '^\[(PASS|FAIL)\]' "$OUT/12_restart.txt"
(( rc == 0 )) && echo "전체 통과" || echo "실패 항목 있음"
exit $rc
