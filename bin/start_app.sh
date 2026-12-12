#!/usr/bin/env bash
# 제공 앱을 포그라운드로 실행한다(종료: Ctrl+C). 일반 계정 전용.
set -euo pipefail
(( EUID != 0 )) || { echo "[ERROR] root 로 실행할 수 없습니다." >&2; exit 1; }
: "${AGENT_HOME:?AGENT_HOME 이 설정되지 않았습니다}"

# 과제 명세의 AGENT_KEY_PATH 는 키 "파일" 경로지만, 제공된 바이너리는 키 "디렉토리"를
# 기대한다(다르면 'Key Path Mismatch'로 부팅 실패). 이 프로세스에만 맞춰서 넘긴다.
export AGENT_KEY_PATH="$AGENT_HOME/api_keys"
cd "$AGENT_HOME"
# 백그라운드(&)로 시작되면 SIGINT 무시가 상속되어 Ctrl+C(SIGINT) 종료가 듣지 않으므로 되돌린다.
exec env --default-signal=INT,QUIT "$AGENT_HOME/agent-app-linux-x86"
