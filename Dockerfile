# 제공 앱(agent-app-linux-x86)이 x86-64 ELF 이므로 플랫폼을 고정한다.
FROM --platform=linux/amd64 ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      acl cron curl iproute2 iptables openssh-client openssh-server procps psmisc sudo tzdata ufw \
 && rm -rf /var/lib/apt/lists/* \
 && ln -sf /usr/share/zoneinfo/Asia/Seoul /etc/localtime \
 && echo Asia/Seoul > /etc/timezone \
 && rm -f /etc/ssh/ssh_host_*          # 호스트 키는 이미지에 굽지 않고 컨테이너마다 생성

COPY app/    /opt/agent-src/app/
COPY bin/    /opt/agent-src/bin/
COPY server/ /opt/agent-src/server/
RUN chmod 755 /opt/agent-src/server/*.sh

EXPOSE 20022 15034
ENTRYPOINT ["/opt/agent-src/server/entrypoint.sh"]
