#!/usr/bin/env bash
# 컨테이너 시작점: 초기 설정 -> cron -> 앱(agent-admin) -> sshd(포그라운드)
set -euo pipefail
/opt/agent-src/server/setup.sh
cron
# 로그인 셸(-l)로 실행해 /etc/profile.d 의 환경 변수를 적용한다. 출력은 docker logs 로 간다.
runuser -l agent-admin -c '$AGENT_HOME/bin/start_app.sh' &
exec /usr/sbin/sshd -D -e
