#!/usr/bin/env bash
#
# 2_cron.sh - 로그 회전(logrotate) 설정, crontab 등록, cron 실행
#   README 2.9, 2.10 의 설정 명령이다. 1_config.sh 를 먼저 실행해야 한다.
#   다시 실행하면 crontab 은 같은 내용으로 교체되고, 실행 중인 cron 은 그대로 둔다.

# -e 명령이 실패하면 중단 / -u 정의하지 않은 변수 사용 시 중단 / pipefail 파이프 안의 실패도 감지
set -euo pipefail

# 새 파일과 폴더를 소유자만 수정할 수 있게 한다. docker exec 의 umask 는 0000 일 수 있다.
umask 022

SRC=/opt/agent-src
AGENT_HOME=/home/agent-admin/agent-app
LOG_DIR=/var/log/agent-app

### 1. 로그 회전: logrotate 설정과 실행 예약
# 설정 파일은 소유자가 root 이고 다른 사용자가 수정할 수 없어야 logrotate 가 읽는다.
install -o root -g root -m 644 "$SRC/server/logrotate-agent-app.conf" /etc/logrotate.d/agent-app
# logrotate 는 스스로 실행되지 않는다. 기본 예약은 하루 한 번이라 로그가 급증하면 늦으므로
# 5분마다(*/5) 실행한다. /etc/cron.d 의 파일은 시각 다음에 실행 계정(root)을 적는다.
# root 로 시작하지만 설정의 su 에 따라 agent-admin 권한으로 로그를 처리한다.
cat > /etc/cron.d/agent-logrotate <<EOF
*/5 * * * * root /usr/sbin/logrotate /etc/logrotate.d/agent-app 2>>$LOG_DIR/monitor_error.log
EOF
chmod 644 /etc/cron.d/agent-logrotate

### 2. crontab 등록: agent-admin 계정
# crontab -u 계정 - : 표준 입력의 내용으로 그 계정의 crontab 전체를 교체한다.
#   앞의 다섯 칸은 분, 시, 일, 월, 요일이고 * 는 "매번"이다.
#   >/dev/null 은 화면 출력을 버리고, 2>> 는 오류 출력만 파일 끝에 덧붙인다.
# cron 은 로그인 셸이 아니라서 1_config.sh 가 만든 환경 변수를 읽지 않으므로 필요한 값을 따로 적는다.
crontab -u agent-admin - <<EOF
SHELL=/bin/bash
AGENT_HOME=$AGENT_HOME
AGENT_PORT=15034
AGENT_LOG_DIR=$LOG_DIR
# 매분 관제. 지표는 monitor.log 에, 실패 사유(stderr)는 monitor_error.log 에 남는다.
* * * * * $AGENT_HOME/bin/monitor.sh >/dev/null 2>>$LOG_DIR/monitor_error.log
# 매일 03:10 로그 보존 정책(보너스 2)
10 3 * * * $AGENT_HOME/bin/log_retention.sh >/dev/null 2>>$LOG_DIR/monitor_error.log
EOF

### 3. cron 실행
# 스스로 백그라운드로 들어가므로 & 가 필요 없다.
#   컨테이너에는 systemd 가 없어 서비스를 직접 시작해야 한다.
# pgrep -x 로 이미 실행 중인지 확인하고, 없을 때만(||) 시작한다.
pgrep -x cron >/dev/null || cron
