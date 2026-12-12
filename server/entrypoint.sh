#!/usr/bin/env bash
#
# entrypoint.sh - 컨테이너가 시작될 때 가장 먼저 실행되는 스크립트
#   Dockerfile 의 ENTRYPOINT 로 지정되어 있고, root 로 실행된다.
#   docker-compose up, docker restart 를 할 때마다 처음부터 다시 실행된다.
#
# 실행 순서
#   [1] setup.sh  서버 초기 설정
#   [2] cron      예약 작업 실행기(백그라운드)
#   [3] 앱        agent-admin 계정으로 실행(백그라운드)
#   [4] sshd      SSH 서버(포그라운드). 이 프로세스가 컨테이너를 유지한다.

# -e          : 명령이 하나라도 실패하면 바로 중단. 설정이 덜 된 서버가 뜨는 것을 막는다.
# -u          : 정의하지 않은 변수를 쓰면 오류로 중단
# -o pipefail : 파이프(A | B)에서 하나라도 실패하면 전체를 실패로 처리
set -euo pipefail

# [1] SSH, 계정, 권한, 환경 변수, 방화벽, crontab 을 설정한다.
#     앱이 쓸 폴더와 키 파일도 여기서 만들어지므로 앱보다 먼저 실행해야 한다.
/opt/agent-src/server/setup.sh

# [2] cron 을 시작한다. 스스로 백그라운드로 들어가므로 & 가 필요 없다.
#     컨테이너에는 systemd 가 없어 서비스를 직접 시작해야 한다.
cron

# [3] 앱을 일반 계정 agent-admin 으로, 백그라운드(&)에서 실행한다. 출력은 docker logs 로 간다.
#   runuser -l        root 가 비밀번호 없이 다른 계정으로 바꿔 실행. -l 은 로그인 셸로 실행해
#                     /etc/profile.d 의 AGENT_* 환경 변수를 적용한다
#   -c '...'          실행할 명령. 작은따옴표 안의 $AGENT_HOME 은 root 가 아닌
#                     agent-admin 의 셸에서 값으로 바뀐다
#   cd ... &&         앱 폴더로 이동하고, 성공했을 때만 다음을 실행한다
#   exec              셸을 앱 프로세스로 바꾼다. 중간에 셸이 남지 않는다
#   --default-signal  백그라운드 실행은 SIGINT 무시를 상속하므로 되돌린다(Ctrl+C 신호로 종료 가능)
#   AGENT_KEY_PATH=   과제 문서의 값은 키 "파일"이지만 제공 앱은 키 "디렉토리"를 요구하므로
#                     이 프로세스에만 맞는 값을 넘긴다(다르면 'Key Path Mismatch'로 부팅 실패)
runuser -l agent-admin -c '
    cd "$AGENT_HOME" &&
    exec env --default-signal=INT,QUIT AGENT_KEY_PATH="$AGENT_HOME/api_keys" "$AGENT_HOME/agent-app-linux-x86"
' &

# [4] SSH 서버를 실행한다.
#   exec : 이 스크립트를 sshd 로 바꾼다. 컨테이너는 주 프로세스가 끝나면 함께 종료되므로,
#          계속 떠 있는 sshd 가 그 역할을 맡는다. 앱이 종료되어도 컨테이너는 유지된다.
#   -D   : 백그라운드로 들어가지 않고 포그라운드로 실행
#   -e   : 로그를 시스템 로그 대신 화면(docker logs)으로 출력
#   sshd 는 전체 경로로 실행해야 한다(그렇지 않으면 실행을 거부한다).
exec /usr/sbin/sshd -D -e
