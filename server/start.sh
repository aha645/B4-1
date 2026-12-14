#!/usr/bin/env bash
#
# start.sh - 아래 4개 스크립트를 순서대로 호출한다(선택)
#   컨테이너는 아무 설정 없이 대기만 하는 상태로 시작한다(Dockerfile 의 CMD).
#   README 2절의 명령을 직접 입력하는 대신, 호스트에서 다음 한 줄로 같은 결과를 만들 수 있다.
#
#     docker exec agent-server /opt/agent-src/server/start.sh
#
#   자동으로 실행되지 않는다. 컨테이너를 재시작했다면 다시 실행해야 한다.
#   여러 번 실행해도 결과가 같고, 프로그램이 중복으로 뜨지 않는다(멱등성).
#   필요한 단계만 하나씩 실행해도 된다. 예) docker exec agent-server /opt/agent-src/server/4_app.sh

# -e : 한 단계라도 실패하면 바로 중단한다. 설정이 덜 된 채로 앱이 뜨는 것을 막는다.
set -euo pipefail

# 이 스크립트가 있는 폴더로 이동한다. 어디서 실행해도 같은 폴더의 스크립트를 찾을 수 있다.
cd "$(dirname "$0")"

echo "[1/4] 계정, 권한, 방화벽 설정"
./1_config.sh

echo "[2/4] logrotate 설정, crontab 등록, cron 실행"
./2_cron.sh

echo "[3/4] SSH 설정, sshd 실행"
./3_sshd.sh

echo "[4/4] agent-app-linux-x86 실행"
./4_app.sh

echo "[INFO] 완료: 앱의 시작 과정은 호스트에서 docker logs agent-server 로 확인한다"
