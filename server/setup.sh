#!/usr/bin/env bash
#
# setup.sh - 서버 초기 설정
#   entrypoint.sh 가 컨테이너를 시작할 때마다 root 로 실행한다.
#   이미 설정된 상태에서 다시 실행해도 결과가 같도록 작성했다(멱등성).
#
# 설정 순서
#   1. SSH(포트, root 차단)      5. 환경 변수
#   2. 그룹과 계정               6. sudo 권한
#   3. 디렉토리, 권한, ACL       7. 방화벽(UFW)
#   4. 키 파일, 앱, 스크립트     8. cron
#
# 자주 나오는 문법
#   A || B               A 가 실패했을 때만 B 실행
#   cat > 파일 <<EOF     다음 EOF 줄까지의 내용을 파일에 쓴다(히어독)
#     <<'EOF'            따옴표가 있으면 $변수를 값으로 바꾸지 않고 그대로 쓴다
#     <<EOF              따옴표가 없으면 $변수를 값으로 바꾸고, \$ 는 $ 글자로 남긴다

# -e 명령이 실패하면 중단 / -u 정의하지 않은 변수 사용 시 중단 / pipefail 파이프 안의 실패도 감지
set -euo pipefail

# 자주 쓰는 경로
SRC=/opt/agent-src                                      # Dockerfile 이 복사해 둔 원본
AGENT_HOME=/home/agent-admin/agent-app                  # 앱의 기준 폴더
LOG_DIR=/var/log/agent-app                              # 앱과 monitor.sh 의 로그
ARCHIVE_DIR=/var/log/monitor/agent-app/archive          # 압축한 오래된 로그(보너스 2)

### 1. SSH: 포트 20022, root 원격 로그인 차단
# Ubuntu 의 sshd_config 는 맨 앞에서 sshd_config.d/*.conf 를 읽고, 같은 항목은 먼저 읽은 값이
# 적용된다. 그래서 원본을 고치지 않고 별도 파일로 바꿀 수 있다.
#   PermitRootLogin no : 비밀번호든 키든 root 의 원격 로그인을 모두 거부한다.
cat > /etc/ssh/sshd_config.d/00-agent.conf <<'EOF'
Port 20022
PermitRootLogin no
EOF
chmod 644 /etc/ssh/sshd_config.d/00-agent.conf          # 소유자만 수정, 나머지는 읽기
ssh-keygen -A >/dev/null                                # 서버 키가 없으면 만든다(있으면 그대로 둔다)
mkdir -p /run/sshd                                      # sshd 가 실행될 때 필요한 폴더
sshd -t                                                 # 설정 문법 검사. 오류가 있으면 여기서 중단된다

### 2. 그룹 / 계정
#   agent-common : admin, dev, test  (협업용 공유 폴더)
#   agent-core   : admin, dev        (API 키, 로그)
# groupadd -f : 그룹이 이미 있어도 오류로 처리하지 않는다.
groupadd -f agent-common
groupadd -f agent-core
# id 로 계정이 있는지 확인하고, 없을 때만 만든다. &>/dev/null 은 출력을 모두 버린다.
#   useradd -m : 홈 디렉토리 생성, -s : 로그인 셸 지정. 비밀번호는 설정하지 않는다.
for u in agent-admin agent-dev agent-test; do
    id "$u" &>/dev/null || useradd -m -s /bin/bash "$u"
done
# usermod -aG : 보조 그룹에 추가한다. -a 를 빼면 목록에 없는 기존 보조 그룹에서 빠지므로 주의한다.
usermod -aG agent-common,agent-core agent-admin
usermod -aG agent-common,agent-core agent-dev
usermod -aG agent-common            agent-test          # agent-core 에는 넣지 않는다

### 3. 디렉토리 / 권한 / ACL
# 권한 숫자: 소유자, 그룹, 그 외 순서이며 읽기 4 + 쓰기 2 + 실행 1. 750 = rwx r-x ---
# 디렉토리의 실행 권한(x)은 "안으로 들어갈 수 있음"을 뜻한다.

# 홈은 750 이므로 협업 그룹에는 "통과(x)"만 허용하고 목록 조회(r)는 주지 않는다.
setfacl -m g:agent-common:--x /home/agent-admin

# install -d : 디렉토리를 만들면서 소유자(-o), 그룹(-g), 권한(-m)을 한 번에 지정한다.
install -d -o agent-admin -g agent-common -m 750 "$AGENT_HOME"
install -d -o agent-dev   -g agent-core   -m 750 "$AGENT_HOME/bin"

# 공유/보안 디렉토리: setgid(2770)로 그룹을 상속하고, default ACL 로
# 생성자의 umask 와 무관하게 새 파일도 그룹 R/W 가 되도록 한다.
#   사용법: share_dir <그룹> <디렉토리>   ($1, $2)
#   setfacl -m    : 이 디렉토리의 ACL 을 설정
#   setfacl -d -m : default ACL. 앞으로 안에 생길 파일에 자동으로 적용된다
#     u::rwx 소유자 / g::rwx 소유 그룹 / g:그룹:rwx 지정한 그룹
#     m::rwx 그룹 권한의 상한(mask) / o::--- 그 외 사용자는 접근 불가
share_dir() {
    install -d -o agent-admin -g "$1" -m 2770 "$2"
    setfacl    -m "u::rwx,g::rwx,g:$1:rwx,m::rwx,o::---" "$2"
    setfacl -d -m "u::rwx,g::rwx,g:$1:rwx,m::rwx,o::---" "$2"
}
share_dir agent-common "$AGENT_HOME/upload_files"       # 공유: admin, dev, test
share_dir agent-core   "$AGENT_HOME/api_keys"           # 보안: admin, dev 만
share_dir agent-core   "$LOG_DIR"                       # 보안: admin, dev 만
install -d -m 755 /var/log/monitor /var/log/monitor/agent-app
share_dir agent-core   "$ARCHIVE_DIR"

### 4. 키 파일, 앱, 스크립트
# 키 파일이 없을 때만 만든다. 값은 과제가 지정한 시험용 문자열이다.
# 실제 서비스의 키라면 코드에 적지 않고 별도로 전달해야 한다.
KEY="$AGENT_HOME/api_keys/t_secret.key"
[[ -f $KEY ]] || echo 'agent_api_key_test' > "$KEY"
chown agent-admin:agent-core "$KEY"
chmod 660 "$KEY"                                        # 소유자와 agent-core 만 읽기/쓰기

# 제공 바이너리는 파일명으로 secret.key 를 찾으므로 과제 지정 파일을 링크로 연결한다.
#   ln -s 심볼릭 링크, -f 이미 있으면 교체, -n 기존 링크를 따라가지 않고 링크 자체를 교체
#   chown -h 는 링크가 가리키는 파일이 아니라 링크 자체의 소유자를 바꾼다.
ln -sfn t_secret.key "$AGENT_HOME/api_keys/secret.key"
chown -h agent-admin:agent-core "$AGENT_HOME/api_keys/secret.key"

# 원본을 실제 위치로 복사하면서 소유자와 권한을 지정한다.
# 스크립트는 과제 요구대로 소유자 agent-dev, 그룹 agent-core, 권한 750 이다.
install -o agent-admin -g agent-core -m 750 "$SRC/app/agent-app-linux-x86" "$AGENT_HOME/agent-app-linux-x86"
for s in monitor.sh report.sh log_retention.sh; do
    install -o agent-dev -g agent-core -m 750 "$SRC/bin/$s" "$AGENT_HOME/bin/$s"
done

### 5. 환경 변수(모든 로그인 셸)
# /etc/profile.d 의 .sh 파일은 로그인할 때 자동으로 읽힌다.
# export 가 있어야 셸에서 실행한 프로그램에도 값이 전달된다.
# \$AGENT_HOME 은 여기서 바꾸지 않고 글자 그대로 써서, 로그인할 때 값으로 바뀌게 한다.
cat > /etc/profile.d/agent-app.sh <<EOF
export AGENT_HOME=$AGENT_HOME
export AGENT_PORT=15034
export AGENT_UPLOAD_DIR=\$AGENT_HOME/upload_files
export AGENT_KEY_PATH=\$AGENT_HOME/api_keys/t_secret.key
export AGENT_LOG_DIR=$LOG_DIR
EOF
chmod 644 /etc/profile.d/agent-app.sh

### 6. 최소 권한 sudo: agent-core 는 방화벽 "조회" 명령 하나만 허용
# monitor.sh 가 방화벽 상태를 확인하려면 root 권한이 필요하다.
#   %agent-core  agent-core 그룹 전체      ALL=(root)  모든 호스트에서 root 로
#   NOPASSWD:    비밀번호 없이             그 뒤       허용할 명령(인자까지 정확히 같아야 한다)
echo '%agent-core ALL=(root) NOPASSWD: /usr/sbin/ufw status' > /etc/sudoers.d/agent-monitor
chmod 440 /etc/sudoers.d/agent-monitor                  # 아무도 수정할 수 없게 읽기 전용
visudo -cqf /etc/sudoers.d/agent-monitor                # 문법 검사(-c 검사, -q 조용히, -f 파일 지정)

### 7. 방화벽: 인바운드 기본 차단, 20022/tcp 와 15034/tcp 만 허용
# 이전 규칙을 모두 지우고 처음부터 넣어, 여기 적힌 규칙만 남게 한다.
# --force 는 확인 질문을 건너뛰어 스크립트가 멈추지 않게 한다.
ufw --force reset >/dev/null
rm -f /etc/ufw/*.rules.2*            # reset 이 남기는 백업
ufw default deny incoming            # 밖에서 들어오는 연결은 기본 차단
ufw default allow outgoing           # 밖으로 나가는 연결은 허용
ufw allow 20022/tcp comment 'SSH'
ufw allow 15034/tcp comment 'APP'
ufw --force enable                   # 허용 규칙을 넣은 뒤 마지막에 켠다

### 8. cron: agent-admin 계정
# crontab -u 계정 - : 표준 입력의 내용으로 그 계정의 crontab 전체를 교체한다.
#   앞의 다섯 칸은 분, 시, 일, 월, 요일이고 * 는 "매번"이다.
#   >/dev/null 은 화면 출력을 버리고, 2>> 는 오류 출력만 파일 끝에 덧붙인다.
# cron 은 로그인 셸이 아니라서 5번의 환경 변수를 읽지 않으므로 필요한 값을 따로 적는다.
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
