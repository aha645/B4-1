#!/usr/bin/env bash
#
# 4_app.sh - 제공 앱(agent-app-linux-x86) 실행
#   README 2.6 의 실행 명령이다. 1_config.sh 를 먼저 실행해야 한다.
#   앱만 종료됐을 때는 이 스크립트만 다시 실행하면 된다. 실행 중이면 아무것도 하지 않는다.

# -e 명령이 실패하면 중단 / -u 정의하지 않은 변수 사용 시 중단 / pipefail 파이프 안의 실패도 감지
set -euo pipefail

# 앱을 일반 계정 agent-admin 으로, 백그라운드(&)에서 실행한다.
#   pgrep 의 이름       커널이 프로세스 이름을 15자까지만 저장하므로 앞 15자로 찾는다
#   runuser -l        root 가 비밀번호 없이 다른 계정으로 바꿔 실행. -l 은 로그인 셸로 실행해
#                     /etc/profile.d 의 AGENT_* 환경 변수를 적용한다
#   -c '...'          실행할 명령. 작은따옴표 안의 $AGENT_HOME 은 root 가 아닌
#                     agent-admin 의 셸에서 값으로 바뀐다
#   cd ... &&         앱 폴더로 이동하고, 성공했을 때만 다음을 실행한다
#   exec              셸을 앱 프로세스로 바꾼다. 중간에 셸이 남지 않는다
#   --default-signal  백그라운드 실행은 SIGINT 무시를 상속하므로 되돌린다(Ctrl+C 신호로 종료 가능)
#   AGENT_KEY_PATH=   과제 문서의 값은 키 "파일"이지만 제공 앱은 키 "디렉토리"를 요구하므로
#                     이 프로세스에만 맞는 값을 넘긴다(다르면 'Key Path Mismatch'로 부팅 실패)
#   /proc/1/fd/1      1번 프로세스의 출력 통로. 앱의 출력을 docker logs 에서 볼 수 있게 한다
if ! pgrep -x agent-app-linux >/dev/null; then
    runuser -l agent-admin -c '
        cd "$AGENT_HOME" &&
        exec env --default-signal=INT,QUIT AGENT_KEY_PATH="$AGENT_HOME/api_keys" "$AGENT_HOME/agent-app-linux-x86"
    ' </dev/null >/proc/1/fd/1 2>&1 &
fi
