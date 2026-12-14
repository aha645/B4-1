# Dockerfile - 서버 이미지를 만드는 설명서
#
# 이미지는 컨테이너의 "틀"이다. docker-compose up --build 를 실행하면 아래 명령이 위에서부터
# 차례로 실행되어 이미지가 만들어지고, 그 이미지로 컨테이너를 시작한다.
#
# 여기서는 프로그램 설치와 파일 복사만 한다. 계정, 권한(ACL), 방화벽, cron 은 설정하지 않으므로
# 컨테이너는 "설정 전 상태"로 시작한다. 설정은 컨테이너에 들어가 README 2절의 명령으로 직접 하거나,
# server/start.sh 로 한 번에 한다.
# 이미지에 설정을 넣지 않는 이유는, 방화벽 규칙은 실행 중인 컨테이너에만 존재하고
# ACL 은 이미지에 보존된다는 보장이 없기 때문이다.

# FROM: 바탕이 되는 이미지. 과제 개발 환경인 Ubuntu 22.04 를 쓴다.
# --platform: 제공 앱(agent-app-linux-x86)이 x86-64 용이므로 CPU 종류를 고정한다.
FROM --platform=linux/amd64 ubuntu:22.04

# ENV: 환경 변수 설정. 패키지를 설치할 때 질문 화면이 떠서 빌드가 멈추는 것을 막는다.
ENV DEBIAN_FRONTEND=noninteractive

# RUN: 빌드 중에 실행할 명령. && 는 앞 명령이 성공해야 다음을 실행하고,
# 줄 끝의 \ 는 명령이 다음 줄로 이어진다는 뜻이다. RUN 하나가 이미지 층(레이어) 하나가
# 되므로, 설치와 정리를 한 RUN 에 묶어야 지운 파일만큼 이미지가 작아진다.
#
#   apt-get update     설치할 수 있는 패키지 목록을 받는다
#   apt-get install    패키지를 설치한다
#     -y                       설치 확인 질문에 자동으로 yes
#     --no-install-recommends  꼭 필요하지 않은 추천 패키지는 제외
#
#   설치하는 패키지
#     acl              setfacl, getfacl (세밀한 권한 설정)
#     cron             정해진 시각에 명령 자동 실행
#     iproute2         ss (포트 상태 확인)
#     iptables         ufw 가 내부에서 사용하는 방화벽 도구
#     logrotate        로그 회전(크기가 커진 로그를 나눠 보관)
#     openssh-client   ssh, ssh-keygen (접속 시험, 키 생성)
#     openssh-server   sshd (SSH 서버)
#     procps           ps, pgrep, pkill (프로세스 확인)
#     psmisc           fuser (파일을 열고 있는 프로세스 확인)
#     sudo             일반 계정에 특정 명령만 root 권한으로 허용
#     tzdata           시간대 정보
#     ufw              방화벽
#
#   rm -rf /var/lib/apt/lists/*   설치가 끝나 필요 없는 패키지 목록을 지워 용량을 줄인다
#   ln -sf ... /etc/localtime     서버 시간대를 한국 시간으로 맞춘다(로그와 cron 의 기준 시각)
#   echo ... > /etc/timezone      시간대 이름을 기록한다
#   rm -f /etc/ssh/ssh_host_*     설치 중 만들어진 SSH 서버 키를 지운다. 남겨 두면 같은 이미지로
#                                 만든 모든 서버가 같은 비밀 키를 쓰게 된다. 새 키는 컨테이너
#                                 안에서 ssh-keygen -A 로 만든다(README 2.1).
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      acl cron iproute2 iptables logrotate openssh-client openssh-server procps psmisc sudo tzdata ufw \
 && rm -rf /var/lib/apt/lists/* \
 && ln -sf /usr/share/zoneinfo/Asia/Seoul /etc/localtime \
 && echo Asia/Seoul > /etc/timezone \
 && rm -f /etc/ssh/ssh_host_*

# COPY: 프로젝트 폴더의 파일을 이미지 안으로 복사한다(왼쪽이 프로젝트, 오른쪽이 이미지).
# 복사에서 제외할 파일은 .dockerignore 에 적는다.
#   app/     제공 앱 바이너리
#   bin/     monitor.sh, report.sh 등 운영 스크립트
#   server/  README 2절의 명령을 모아 둔 스크립트(선택), logrotate 설정 파일
#
# 실제 위치($AGENT_HOME)가 아니라 /opt/agent-src 에 "원본"으로 보관한다. 파일은 두 단계로 옮겨진다.
#   [빌드할 때]  프로젝트의 app/, bin/, server/ -> /opt/agent-src/   (아래의 COPY)
#   [설정할 때]  /opt/agent-src/ 의 app/, bin/  -> $AGENT_HOME/      (README 2.6, 2.7 의 install)
#
# $AGENT_HOME 에 바로 복사하지 않는 이유
#   1. 빌드할 때는 계정이 없다. monitor.sh 는 소유자 agent-dev, 그룹 agent-core 여야 하는데
#      이 계정과 그룹은 컨테이너 안에서 만든다(README 2.3).
#   2. 설정 과정을 직접 해 볼 수 있다. 이미지에는 재료만 두고, 설치와 권한 지정은 명령으로 한다.
#   3. 원본이 남는다. 설치한 스크립트를 잘못 고치거나 지워도 install 로 다시 설치하면 된다.
#
# /opt 는 리눅스에서 기본 패키지가 아닌, 따로 추가한 소프트웨어를 두는 곳이다.
# agent-src 는 agent 의 source(원본)라는 뜻으로 붙인 이름이며, 과제가 정한 경로는 아니다.
#
# (주의) 프로젝트의 bin/ 을 고쳤다면 docker-compose up -d --build 로 이미지를 다시 빌드해야 반영된다.
COPY app/    /opt/agent-src/app/
COPY bin/    /opt/agent-src/bin/
COPY server/ /opt/agent-src/server/

# server/ 의 스크립트에 실행 권한을 준다(755: 소유자는 모두 가능, 나머지는 읽기와 실행).
RUN chmod 755 /opt/agent-src/server/*.sh

# EXPOSE: 이 이미지가 쓰는 포트를 알리는 표시다(20022 SSH, 15034 앱).
# 이 줄만으로 포트가 열리지는 않으며, 실제 공개는 docker-compose.yml 의 ports 가 한다.
EXPOSE 20022 15034

# CMD: 컨테이너가 시작될 때 실행할 기본 명령.
# 아무 설정도 하지 않고 대기만 한다. 컨테이너는 주 프로세스가 끝나면 함께 종료되므로,
# 끝나지 않는 sleep infinity 로 컨테이너를 유지하고 docker exec 로 들어가 설정한다.
# ENTRYPOINT 와 달리 docker run 이미지 뒤에 다른 명령을 적으면 그것으로 바뀐다.
CMD ["sleep", "infinity"]
