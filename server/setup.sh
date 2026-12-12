#!/usr/bin/env bash
# 서버 초기 설정(SSH/계정/디렉토리/ACL/환경변수/UFW/cron). root 로 실행하며 여러 번 실행해도 결과가 같다.
set -euo pipefail

SRC=/opt/agent-src
AGENT_HOME=/home/agent-admin/agent-app
LOG_DIR=/var/log/agent-app
ARCHIVE_DIR=/var/log/monitor/agent-app/archive

### 1. SSH: 포트 20022, root 원격 로그인 차단
cat > /etc/ssh/sshd_config.d/00-agent.conf <<'EOF'
Port 20022
PermitRootLogin no
EOF
chmod 644 /etc/ssh/sshd_config.d/00-agent.conf
ssh-keygen -A >/dev/null
mkdir -p /run/sshd
sshd -t

### 2. 그룹 / 계정
groupadd -f agent-common
groupadd -f agent-core
for u in agent-admin agent-dev agent-test; do
    id "$u" &>/dev/null || useradd -m -s /bin/bash "$u"
done
usermod -aG agent-common,agent-core agent-admin
usermod -aG agent-common,agent-core agent-dev
usermod -aG agent-common            agent-test

### 3. 디렉토리 / 권한 / ACL
# 홈은 750 이므로 협업 그룹에는 "통과(x)"만 허용하고 목록 조회(r)는 주지 않는다.
setfacl -m g:agent-common:--x /home/agent-admin
install -d -o agent-admin -g agent-common -m 750 "$AGENT_HOME"
install -d -o agent-dev   -g agent-core   -m 750 "$AGENT_HOME/bin"

# 공유/보안 디렉토리: setgid(2770)로 그룹을 상속하고, default ACL 로
# 생성자의 umask 와 무관하게 새 파일도 그룹 R/W 가 되도록 한다.
share_dir() {   # share_dir <group> <dir>
    install -d -o agent-admin -g "$1" -m 2770 "$2"
    setfacl    -m "u::rwx,g::rwx,g:$1:rwx,m::rwx,o::---" "$2"
    setfacl -d -m "u::rwx,g::rwx,g:$1:rwx,m::rwx,o::---" "$2"
}
share_dir agent-common "$AGENT_HOME/upload_files"
share_dir agent-core   "$AGENT_HOME/api_keys"
share_dir agent-core   "$LOG_DIR"
install -d -m 755 /var/log/monitor /var/log/monitor/agent-app
share_dir agent-core   "$ARCHIVE_DIR"

### 4. 키 파일, 앱, 스크립트
KEY="$AGENT_HOME/api_keys/t_secret.key"
[[ -f $KEY ]] || echo 'agent_api_key_test' > "$KEY"
chown agent-admin:agent-core "$KEY"
chmod 660 "$KEY"
# 제공 바이너리는 파일명으로 secret.key 를 찾으므로 과제 지정 파일을 링크로 연결한다.
ln -sfn t_secret.key "$AGENT_HOME/api_keys/secret.key"
chown -h agent-admin:agent-core "$AGENT_HOME/api_keys/secret.key"

install -o agent-admin -g agent-core -m 750 "$SRC/app/agent-app-linux-x86" "$AGENT_HOME/agent-app-linux-x86"
for s in monitor.sh report.sh log_retention.sh start_app.sh; do
    install -o agent-dev -g agent-core -m 750 "$SRC/bin/$s" "$AGENT_HOME/bin/$s"
done

### 5. 환경 변수(모든 로그인 셸)
cat > /etc/profile.d/agent-app.sh <<EOF
export AGENT_HOME=$AGENT_HOME
export AGENT_PORT=15034
export AGENT_UPLOAD_DIR=\$AGENT_HOME/upload_files
export AGENT_KEY_PATH=\$AGENT_HOME/api_keys/t_secret.key
export AGENT_LOG_DIR=$LOG_DIR
EOF
chmod 644 /etc/profile.d/agent-app.sh

### 6. 최소 권한 sudo: agent-core 는 방화벽 "조회" 명령 하나만 허용
echo '%agent-core ALL=(root) NOPASSWD: /usr/sbin/ufw status' > /etc/sudoers.d/agent-monitor
chmod 440 /etc/sudoers.d/agent-monitor
visudo -cqf /etc/sudoers.d/agent-monitor

### 7. 방화벽: 인바운드 기본 차단, 20022/tcp 와 15034/tcp 만 허용
ufw --force reset >/dev/null
rm -f /etc/ufw/*.rules.2*            # reset 이 남기는 백업
ufw default deny incoming
ufw default allow outgoing
ufw allow 20022/tcp comment 'SSH'
ufw allow 15034/tcp comment 'APP'
ufw --force enable

### 8. cron: agent-admin 계정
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
