#!/usr/bin/env bash
#
# 3_sshd.sh - SSH 설정과 sshd 실행
#   README 2.1 의 설정 명령이다. 다시 실행해도 sshd 가 중복으로 뜨지 않는다.
#   설정을 바꿨다면 실행 중인 sshd 를 끄고(pkill -x sshd) 다시 실행해야 적용된다.

# -e 명령이 실패하면 중단 / -u 정의하지 않은 변수 사용 시 중단 / pipefail 파이프 안의 실패도 감지
set -euo pipefail

# 새 파일과 폴더를 소유자만 수정할 수 있게 한다. docker exec 의 umask 는 0000 일 수 있다.
umask 022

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

### 2. sshd 실행
# SSH 서버를 실행한다. 스스로 백그라운드로 들어간다.
#   sshd 는 전체 경로로 실행해야 한다(그렇지 않으면 실행을 거부한다).
# pgrep -x 로 이미 실행 중인지 확인하고, 없을 때만(||) 시작한다.
pgrep -x sshd >/dev/null || /usr/sbin/sshd
