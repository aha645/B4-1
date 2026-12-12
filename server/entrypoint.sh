#!/usr/bin/env bash
# 컨테이너 시작점: 초기 설정 -> cron -> 앱(agent-admin) -> sshd(포그라운드)
set -euo pipefail
/opt/agent-src/server/setup.sh
cron

# 앱을 일반 계정 agent-admin 으로, 백그라운드(&)에서 실행한다. 출력은 docker logs 로 간다.
#   runuser -l        로그인 셸로 실행해 /etc/profile.d 의 AGENT_* 환경 변수를 적용
#   AGENT_KEY_PATH=   과제 문서의 값은 키 "파일"이지만 제공 앱은 키 "디렉토리"를 요구하므로
#                     이 프로세스에만 맞는 값을 넘긴다(다르면 'Key Path Mismatch'로 부팅 실패)
#   --default-signal  백그라운드 실행은 SIGINT 무시를 상속하므로 되돌린다(Ctrl+C 신호로 종료 가능)
runuser -l agent-admin -c '
    cd "$AGENT_HOME" &&
    exec env --default-signal=INT,QUIT AGENT_KEY_PATH="$AGENT_HOME/api_keys" "$AGENT_HOME/agent-app-linux-x86"
' &

# sshd 를 포그라운드(-D)로 실행해 컨테이너를 유지한다. -e 는 로그를 화면(docker logs)으로 보낸다.
exec /usr/sbin/sshd -D -e
