# B4-1 요구사항 수행 내역서

제공 앱 `agent-app-linux-x86`을 Docker 컨테이너(Ubuntu 22.04)에서 실행하고, 보안·권한·관제·로그 관리를 구성한 기록이다.

| 최종 결과물 | 위치 |
|---|---|
| **1. 수행 내역서** – 수행 내역 | 이 문서 [2절](#2-수행-내역), 보너스는 [3절](#3-보너스-과제) |
| **1. 수행 내역서** – 필수 증거자료 체크리스트 | 이 문서 [4절](#4-필수-증거자료-체크리스트) |
| **2. 자동화 스크립트 소스코드** | [bin/monitor.sh](bin/monitor.sh), 설명은 [5절](#5-자동화-스크립트-소스코드) |

보너스 스크립트는 [bin/report.sh](bin/report.sh)와 [bin/log_retention.sh](bin/log_retention.sh)이고, 참고 자료로 [과제 목표별 예상 질문과 답변](docs/예상질문_답변.md)이 있다.

## 1. 따라 하기 전에

### 1.1 이 문서를 읽는 방법

2절과 3절의 모든 항목은 같은 형식이다.

| 구분 | 내용 |
|---|---|
| **요구사항** | 과제가 요구한 내용 |
| **설정 명령** | 실제로 입력하는 명령. 명령별 이유는 아래의 **▶ 명령어 상세 설명**을 누르면 펼쳐진다 |
| **확인 명령** | 설정이 적용됐는지 확인하는 명령 |
| **결과** | 실제로 나온 출력 |
| **판정** | 출력의 어느 부분이 요구사항을 만족하는지 |

명령이 여러 개면 결과에 `$ 명령`을 함께 적어 어느 명령의 출력인지 구분했다. `$`는 "여기서 명령을 입력했다"는 표시이므로 입력하지 않는다. 명령은 하나씩 실행하면 결과를 확인하기 쉽다.

출력은 따로 표시한 것을 빼고 모두 2026-12-14에 설정 전 상태의 컨테이너에서 명령을 차례로 실행해 얻었다. 명령과 출력 원본은 [13_manual_steps.txt](docs/evidence/13_manual_steps.txt)에 있다. 시각, 프로세스 번호(PID), CPU·메모리 값은 실행할 때마다 다르다.

### 1.2 컨테이너 준비

저장소를 받아 이미지를 빌드하고 컨테이너를 시작한 뒤, root로 들어간다.

```bash
git clone https://github.com/aha645/B4-1.git
cd B4-1
docker-compose up -d --build
docker exec -it agent-server bash
```

`docker` 명령을 찾지 못하면 OrbStack에서는 `export PATH=$PATH:/Applications/OrbStack.app/Contents/MacOS/xbin`을 먼저 실행한다.

컨테이너는 **설정 전 상태**로 시작한다. 이미지에는 필요한 프로그램과 원본 파일(`/opt/agent-src/`)만 들어 있고, 시작할 때 `sleep infinity`로 대기만 한다. 다음 명령으로 확인한다.

```bash
id agent-admin
ufw status
ls /etc/ssh/sshd_config.d/ /home
ps -eo user,pid,args
```

```text
$ id agent-admin
id: 'agent-admin': no such user

$ ufw status
Status: inactive

$ ls /etc/ssh/sshd_config.d/ /home
/etc/ssh/sshd_config.d/:

/home:

$ ps -eo user,pid,args
USER         PID COMMAND
root           1 /sbin/docker-init -- sleep infinity
root           6 sleep infinity
root           7 ps -eo user,pid,args
```

| 명령 | 결과의 뜻 |
|---|---|
| `id agent-admin` | 계정이 아직 없다 |
| `ufw status` | 방화벽이 꺼져 있다 |
| `ls ...` | 두 폴더가 모두 비어 있다. SSH 설정 파일도, 계정의 홈 폴더도 없다 |
| `ps ...` | `sleep`으로 대기만 하고 있다. cron, 앱, sshd는 없다. 직접 들어가서 실행하면 지금 쓰는 `bash`도 함께 보인다 |

`docker-init`은 `docker-compose.yml`의 `init: true`로 Docker가 실행한 것이다.

들어간 뒤 **가장 먼저** 다음을 실행하고, 같은 터미널에서 2.1부터 순서대로 진행한다.

```bash
umask 022
export AGENT_HOME=/home/agent-admin/agent-app
```

`umask 022`는 새로 만드는 파일과 폴더를 소유자만 수정할 수 있게 한다. OrbStack의 `docker exec` 셸은 umask가 `0000`이어서, 이 설정이 없으면 2.1에서 `/run/sshd must be owned by root and not group or world-writable` 오류로 sshd가 실행되지 않는다.

2절의 설정은 **root 권한**으로 한다. `docker exec`로 들어가면 처음부터 root이며, `whoami`로 확인할 수 있다. 프롬프트 끝이 `#`이면 root, `$`이면 일반 사용자다.

<details>
<summary><b>설정은 왜 root로 하는가</b> (눌러서 펼치기)</summary>

시스템 전체에 영향을 주는 작업이라 일반 사용자가 하면 `Permission denied` 같은 권한 오류가 난다. 처음에는 `agent-admin` 계정이 아직 없어 그 계정으로 시작할 수도 없다.

| 설정 작업 | root가 필요한 이유 |
|---|---|
| SSH 설정(2.1) | `/etc/ssh` 안의 파일을 바꾼다 |
| 방화벽(2.2) | 서버 전체의 네트워크 규칙을 바꾼다 |
| 계정과 그룹(2.3) | `/etc/passwd`, `/etc/group`을 바꾼다 |
| 소유자와 권한(2.4) | 파일의 소유자를 다른 계정으로 바꾼다 |
| logrotate, cron(2.9, 2.10) | `/etc/logrotate.d`, `/etc/cron.d`에 파일을 만들고 다른 계정의 crontab을 등록한다 |

**필요한 것은 root 권한이지 root 로그인이 아니다.** 일반 서버에서는 일반 계정으로 접속해 `sudo`로 실행한다. 그래서 `PermitRootLogin no`로 root의 SSH 로그인을 막아도 관리할 수 있다. 단, 막기 전에 `sudo`를 쓸 수 있는 계정이 있는지 확인한다. `docker exec`는 SSH를 거치지 않으므로 이 설정의 영향을 받지 않는다.

**설정이 끝난 뒤의 운영은 일반 계정으로 한다.** 앱과 `monitor.sh`는 `agent-admin`으로 실행한다. 문제가 생겨도 피해가 그 계정의 권한 안에 머문다. 앱도 root로 실행하면 첫 단계에서 거부한다(2.6).

</details>

처음부터 다시 하려면 `exit`로 나온 뒤 호스트에서 컨테이너를 지우고 새로 만든다. **`-v`는 볼륨에 쌓인 로그까지 지우므로** 남길 로그가 있으면 빼고 실행한다. 로그를 남기면 2.9와 3.1의 줄 수와 통계가 아래 결과와 다르게 나온다.

```bash
docker-compose down -v
docker-compose up -d
```

### 1.3 한 번에 구성하는 방법(선택)

직접 입력하지 않고 완성된 상태를 만들려면 호스트에서 다음을 실행한다.

```bash
docker exec agent-server /opt/agent-src/server/start.sh
```

[start.sh](server/start.sh)는 2절의 명령을 나눠 담은 스크립트 4개를 순서대로 호출한다. 여러 번 실행해도 결과가 같고 프로그램이 중복으로 뜨지 않는다.

| 순서 | 스크립트 | 하는 일 | 같은 내용 |
|---|---|---|---|
| 1 | [1_config.sh](server/1_config.sh) | 계정, 폴더 권한, 키 파일, 앱과 스크립트 설치, 환경 변수, sudo, 방화벽 설정, 로그 보관 폴더 생성 | 2.2~2.7, 3.2 |
| 2 | [2_cron.sh](server/2_cron.sh) | logrotate 설정, crontab 등록, cron 실행 | 2.9, 2.10 |
| 3 | [3_sshd.sh](server/3_sshd.sh) | SSH 설정, sshd 실행 | 2.1 |
| 4 | [4_app.sh](server/4_app.sh) | `agent-app-linux-x86` 실행 | 2.6 |

필요한 단계만 실행할 수도 있다. 예를 들어 앱만 종료됐다면 `docker exec agent-server /opt/agent-src/server/4_app.sh`를 실행한다. 2번과 4번은 1번을 먼저 실행한 상태여야 한다.

**컨테이너를 재시작하면** 계정, 폴더, 설정 파일은 남지만 방화벽 규칙과 실행 중이던 cron, 앱, sshd는 사라진다. 이때는 `start.sh`를 다시 실행해 복구한다.

`monitor.sh`는 cron이 매분 실행한다. 이것은 과제의 필수 요구다(2.10).

### 1.4 과제 문서와 제공 앱의 차이

| 항목 | 과제 문서 | 실제 바이너리 | 처리 |
|---|---|---|---|
| `AGENT_KEY_PATH` | `$AGENT_HOME/api_keys/t_secret.key` (파일) | `$AGENT_HOME/api_keys` (디렉토리) | 시스템 환경 변수는 문서대로 두고, 앱을 실행할 때(2.6) 앱 프로세스에만 디렉토리 값을 전달 |
| 키 파일명 | `t_secret.key` | `secret.key` | 문서대로 `t_secret.key`를 만들고 `secret.key`를 심볼릭 링크로 연결 |
| 프로세스명 | `agent_app.py` | `agent-app-linux-x86` | "또는 제공 앱 파일명" 조항에 따라 실제 파일명을 점검 |

문서의 값을 그대로 넘기면 앱은 다음과 같이 부팅에 실패한다.

```text
[2/5] Verifying Environment Variables     [FAIL]
   >>> Key Path Mismatch. Expected: /home/agent-admin/agent-app/api_keys
```

## 2. 수행 내역

### 2.1 SSH 설정

**요구사항**

- SSH 접속 포트를 20022로 변경한다.
- root 원격 로그인을 차단한다.

**설정 명령**

```bash
cat > /etc/ssh/sshd_config.d/00-agent.conf <<'EOF'
Port 20022
PermitRootLogin no
EOF
chmod 644 /etc/ssh/sshd_config.d/00-agent.conf
ssh-keygen -A
mkdir -p /run/sshd
sshd -t && echo "sshd config OK"
/usr/sbin/sshd
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

| 명령 | 이유 |
|---|---|
| `cat > 파일 <<'EOF'` | 다음 `EOF`까지의 내용을 파일로 만든다. Ubuntu의 `sshd_config`는 `sshd_config.d/*.conf`를 먼저 읽고 먼저 읽은 값을 쓰므로, 원본을 고치지 않고 바꿀 수 있다 |
| `Port 20022` | 22번을 노리는 자동 스캔을 줄인다 |
| `PermitRootLogin no` | 비밀번호든 키든 root 로그인을 모두 거부한다. 이름이 알려진 최고 권한 계정을 공격 대상에서 뺀다 |
| `ssh-keygen -A` | SSH 서버 키가 없으면 만든다. 없으면 sshd가 실행되지 않는다 |
| `mkdir -p /run/sshd` | sshd가 실행될 때 필요한 폴더를 만든다 |
| `sshd -t` | 실행 전에 설정 문법을 검사한다 |
| `/usr/sbin/sshd` | SSH 서버를 백그라운드로 실행한다. 전체 경로로 실행해야 한다 |

</details>

**확인 명령**

```bash
sshd -T | grep -E '^(port|permitrootlogin) '
ss -tulnp | grep sshd
```

`sshd -T`는 모든 설정 파일을 합쳐 실제로 적용되는 값을 출력한다. `ss -tulnp`는 TCP(`-t`)·UDP(`-u`) 중 대기 중인(`-l`) 포트를 숫자로(`-n`), 프로세스와 함께(`-p`) 보여 준다.

**결과**

```text
$ sshd -T | grep -E '^(port|permitrootlogin) '
port 20022
permitrootlogin no

$ ss -tulnp | grep sshd
tcp   LISTEN 0      128          0.0.0.0:20022      0.0.0.0:*    users:(("sshd",pid=18,fd=3))
tcp   LISTEN 0      128             [::]:20022         [::]:*    users:(("sshd",pid=18,fd=4))
```

앱까지 실행한 뒤(2.6) `ss -tuln`의 전체 출력은 다음과 같다. 기본 포트 22번은 없고, 허용할 두 포트만 열려 있다.

```text
$ ss -tuln
Netid State  Recv-Q Send-Q Local Address:Port  Peer Address:PortProcess
tcp   LISTEN 0      128          0.0.0.0:20022      0.0.0.0:*
tcp   LISTEN 0      1            0.0.0.0:15034      0.0.0.0:*
tcp   LISTEN 0      128             [::]:20022         [::]:*
```

실제 접속 시험은 계정이 필요하므로 2.3을 마친 뒤 실행한다. 두 계정에 **같은 키**를 등록해, 거부되는 이유가 키가 아니라 root 차단 설정임을 확인한다.

```bash
ssh-keygen -q -t ed25519 -N '' -f /tmp/k
for u in agent-admin root; do
    h=$(getent passwd $u | cut -d: -f6)
    install -d -o $u -g $u -m 700 $h/.ssh
    install -o $u -g $u -m 600 /tmp/k.pub $h/.ssh/authorized_keys
done
S="ssh -i /tmp/k -p 20022 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o BatchMode=yes"
$S agent-admin@127.0.0.1 id
$S root@127.0.0.1 id
rm -r /tmp/k /tmp/k.pub /root/.ssh /home/agent-admin/.ssh
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**흐름:** 시험용 키 한 쌍을 만들고 → 두 계정에 같은 공개 키를 등록하고 → 각각 접속해 보고 → 시험에 쓴 키를 지운다. 공개 키(`k.pub`)는 서버에 등록하는 자물쇠, 개인 키(`k`)는 접속하는 사람이 가진 열쇠와 같다.

**1단계 – 키 만들기**

| 부분 | 뜻 |
|---|---|
| `ssh-keygen` | SSH 키 한 쌍을 만든다 |
| `-q` | 진행 메시지를 출력하지 않는다 |
| `-t ed25519` | 키의 종류. 짧고 안전해 요즘 권장되는 방식이다 |
| `-N ''` | 키의 암호를 비워 둔다. 접속할 때 암호를 묻지 않아 시험하기 쉽다. 실제로 쓸 키에는 암호를 넣는 것이 안전하다 |
| `-f /tmp/k` | 저장 위치. 개인 키 `/tmp/k`와 공개 키 `/tmp/k.pub`이 만들어진다 |

**암호를 비워 두면 묻지 않는가?** 키를 만들 때도, 접속할 때도 키의 암호를 묻지 않는다.

| 언제 | `-N ''`를 쓰면 | `-N`을 쓰지 않으면 |
|---|---|---|
| 키를 만들 때 | 묻지 않고 바로 만든다 | 암호를 묻는다. Enter만 두 번 누르면 `-N ''`와 같다 |
| 접속할 때 | 묻지 않는다 | 암호를 넣어 만들었다면 그 키의 암호를 묻는다 |

키의 암호와 계정 비밀번호는 다르다.

- **키의 암호(passphrase):** 내 컴퓨터에 있는 개인 키 파일을 잠근다. 서버로 보내지 않는다.
- **계정 비밀번호:** 서버에 있는 계정의 비밀번호다. 키로 로그인되면 묻지 않는다.

키의 암호가 없어도 개인 키 파일을 가진 사람만 접속할 수 있다. 대신 파일을 도난당하면 바로 쓰일 수 있으므로, 계속 쓸 키에는 암호를 넣고 `ssh-agent`에 등록해 입력 횟수를 줄인다.

서버가 키를 받아 주지 않으면(공개 키 미등록, `.ssh` 권한 오류 등) SSH는 계정 비밀번호를 물을 수 있다. 이 시험에서는 `BatchMode=yes` 때문에 묻지 않고 바로 실패한다.

**2단계 – 두 계정에 공개 키 등록**

| 부분 | 뜻 |
|---|---|
| `for u in agent-admin root; do ... done` | `u`에 계정 이름을 하나씩 넣어 같은 작업을 두 번 한다 |
| `getent passwd $u` | 계정 정보 한 줄을 출력한다. 예: `root:x:0:0:root:/root:/bin/bash` |
| `cut -d: -f6` | `:`로 나눈 6번째 칸, 즉 홈 디렉토리만 꺼낸다 |
| `h=$( ... )` | 그 결과를 변수 `h`에 담는다. `agent-admin`은 `/home/agent-admin`, `root`는 `/root`다 |
| `install -d ... -m 700 $h/.ssh` | 소유자만 들어갈 수 있는 `.ssh` 폴더를 만든다 |
| `install ... -m 600 /tmp/k.pub $h/.ssh/authorized_keys` | 공개 키를 접속 허용 목록 파일로 복사하고, 소유자만 읽고 쓰게 한다 |

소유자와 권한을 지정하는 이유는, 다른 사용자가 고칠 수 있는 `.ssh`나 `authorized_keys`는 sshd가 믿지 않고 무시하기 때문이다.

**root가 필요한 부분:** 계정 정보를 읽는 것은 누구나 할 수 있지만, 다른 사람의 홈에 쓰는 것은 root만 할 수 있다.

- **`getent passwd`는 누구나 실행할 수 있다.** 읽는 파일인 `/etc/passwd`가 모든 사용자에게 공개되어 있다. 비밀번호 칸에는 `x`만 있고, 실제 비밀번호 해시는 일반 사용자가 읽을 수 없는 `/etc/shadow`에 있다.
- **`install`은 root로 실행해야 한다.** `/root`는 root만 들어갈 수 있고, `-o`로 소유자를 다른 계정으로 지정하는 것도 root만 할 수 있다. 일반 사용자는 자기 홈에 자기 소유의 `.ssh`만 만들 수 있다.

**3단계 – 접속 시험**

`S="ssh ..."`는 두 번 쓸 긴 명령을 변수에 담은 것이다. `$S agent-admin@127.0.0.1 id`는 `ssh (옵션들) agent-admin@127.0.0.1 id`로 바뀌어 실행된다.

| 부분 | 뜻 |
|---|---|
| `-i /tmp/k` | 접속에 쓸 개인 키 |
| `-p 20022` | 접속할 포트. 없으면 22번으로 접속한다 |
| `-o StrictHostKeyChecking=no` | 처음 접속하는 서버를 믿을지 묻지 않는다 |
| `-o UserKnownHostsFile=/dev/null` | 서버 정보를 저장하지 않아 시험 흔적이 남지 않는다 |
| `-o LogLevel=ERROR` | 안내 문구는 숨기고 오류만 보여 준다 |
| `-o BatchMode=yes` | 비밀번호를 묻지 않고 바로 실패한다. 키로만 시험할 수 있다 |
| `agent-admin@127.0.0.1` | `계정@주소`. `127.0.0.1`은 자기 자신, 즉 이 컨테이너다 |
| 끝의 `id` | 접속해서 실행할 명령. 계정 정보를 출력하고 바로 접속을 끝낸다 |

`StrictHostKeyChecking=no`는 자기 자신에게 접속하는 시험이라 쓴 것이다. 실제 서버에 쓰면 가짜 서버를 알아채지 못하므로 쓰지 않는다.

**4단계 – 정리**

`rm -r`로 시험용 키와 두 계정의 `.ssh` 폴더를 지운다. **이미 쓰던 SSH 키가 있는 서버라면 `.ssh`를 통째로 지우면 안 된다.** 여기서는 방금 만든 폴더라 지워도 된다.

</details>

**결과**

```text
$ $S agent-admin@127.0.0.1 id
uid=1000(agent-admin) gid=1002(agent-admin) groups=1002(agent-admin),1000(agent-common),1001(agent-core)

$ $S root@127.0.0.1 id
root@127.0.0.1: Permission denied (publickey,password).
```

**판정: 정상.** sshd가 20022번에서만 대기한다. 같은 키로 `agent-admin`은 접속되고 `root`는 거부됐다. 증거: [01_ssh.txt](docs/evidence/01_ssh.txt)

**무차별 대입(brute force) 공격을 막는 흐름:** 공격자는 포트를 찾고, 계정 이름을 정하고, 비밀번호를 반복해 넣는다. 단계마다 막는 수단이 다르므로 함께 써야 한다.

| 공격 단계 | 막는 수단 | 효과와 한계 |
|---|---|---|
| 22번 포트를 자동으로 스캔 | 포트를 20022로 변경 | 자동 공격이 크게 준다. 전체 포트를 스캔하면 찾을 수 있다 |
| 어느 서버에나 있는 `root`로 시도 | `PermitRootLogin no` | 계정 이름부터 알아내야 한다. 뚫려도 바로 최고 권한을 얻지 못한다 |
| 비밀번호를 반복해 입력 | 키 인증 | 추측할 비밀번호가 없다 |

이 구성의 세 계정은 비밀번호를 만들지 않아 비밀번호로는 로그인할 수 없고, 키를 등록해야만 접속된다. 실제 서버라면 `PasswordAuthentication no`로 비밀번호 인증 자체를 끄는 것이 더 확실하다.

### 2.2 방화벽 설정

**요구사항**

- UFW와 firewalld 중 하나를 활성화한다. → **UFW**를 선택했다. Ubuntu의 기본 방화벽 도구이고, 포트 두 개만 여는 단순한 정책이라 명령이 짧은 UFW로 충분하다. firewalld는 RHEL 계열의 기본 도구로, 네트워크 구역(zone)마다 정책을 다르게 할 때 유리하다. firewalld를 쓸 때의 명령은 이 절 끝에 있다.
- 들어오는 연결은 TCP 20022(SSH)와 TCP 15034(APP)만 허용한다.

**설정 명령**

```bash
ufw --force reset
ufw default deny incoming
ufw default allow outgoing
ufw allow 20022/tcp comment 'SSH'
ufw allow 15034/tcp comment 'APP'
ufw --force enable
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

| 명령 | 이유 |
|---|---|
| `ufw --force reset` | 이전 규칙을 지워, 여기 적은 규칙만 남게 한다. `--force`는 확인 질문을 건너뛴다 |
| `ufw default deny incoming` | 규칙에 없는, 밖에서 들어오는 연결을 모두 차단한다 |
| `ufw default allow outgoing` | 서버에서 밖으로 나가는 연결은 허용한다 |
| `ufw allow 20022/tcp`, `15034/tcp` | 필요한 두 포트만 연다. `/tcp`를 빼면 UDP까지 열린다 |
| `ufw --force enable` | 방화벽을 켠다. 허용 규칙보다 먼저 켜면 원격 서버에서는 SSH 접속이 막힐 수 있어 **마지막에** 실행한다 |

</details>

**확인 명령**

```bash
ufw status verbose
```

**결과**

```text
Status: active
Logging: on (low)
Default: deny (incoming), allow (outgoing), deny (routed)
New profiles: skip

To                         Action      From
--                         ------      ----
20022/tcp                  ALLOW IN    Anywhere                   # SSH
15034/tcp                  ALLOW IN    Anywhere                   # APP
20022/tcp (v6)             ALLOW IN    Anywhere (v6)              # SSH
15034/tcp (v6)             ALLOW IN    Anywhere (v6)              # APP
```

`(v6)` 두 줄은 같은 규칙의 IPv6용이며, 다른 포트를 연 것이 아니다.

실제 차단 여부는 앱이 실행된 2.6 이후에 시험한다. 먼저 **컨테이너 안에서** 허용하지 않은 8080에 시험용 서비스를 띄운다. 서비스가 없으면 방화벽과 관계없이 접속이 실패하기 때문이다.

```bash
/usr/sbin/sshd -p 8080
```

**호스트의 다른 터미널에서** 별도의 컨테이너로 접속해 본다.

```bash
IP=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' agent-server)
docker run --rm --platform linux/amd64 agent-server:b4-1 bash -c "
for p in 20022 15034 8080; do
  timeout 3 bash -c \"</dev/tcp/$IP/\$p\" 2>/dev/null && echo \"\$p open\" || echo \"\$p blocked\"
done"
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**흐름:** `agent-server`의 IP를 알아내고 → 임시 컨테이너를 하나 띄워 → 그 안에서 세 포트에 차례로 접속해 보고 → 접속되면 `open`, 안 되면 `blocked`를 출력한다.

**왜 다른 컨테이너에서 접속하는가?** UFW는 자기 자신에게 보내는 접속(`127.0.0.1`)을 막지 않는다. `agent-server` 안에서 시험하면 8080도 열린 것으로 나오므로, 바깥에서 접속해야 방화벽을 시험할 수 있다.

**1단계 – IP 알아내기**

| 부분 | 뜻 |
|---|---|
| `docker inspect agent-server` | 컨테이너의 상세 정보를 출력한다 |
| `-f '{{ ... }}'` | 그중 필요한 값만 꺼낸다 |
| `{{range .NetworkSettings.Networks}} ... {{end}}` | 컨테이너가 연결된 네트워크를 하나씩 살펴본다 |
| `{{.IPAddress}}` | 그 네트워크에서 쓰는 IP 주소 |
| `IP=$( ... )` | 결과를 변수 `IP`에 담는다 |

**2단계 – 임시 컨테이너 띄우기**

| 부분 | 뜻 |
|---|---|
| `docker run` | 새 컨테이너를 만들어 실행한다 |
| `--rm` | 끝나면 컨테이너를 자동으로 지운다 |
| `--platform linux/amd64` | 이미지와 같은 CPU 종류로 실행한다 |
| `agent-server:b4-1` | 이미 만들어 둔 이미지를 다시 쓴다. 새로 받을 것이 없다 |
| `bash -c "..."` | 컨테이너 안에서 실행할 명령 |

**3단계 – 포트에 접속해 보기**

| 부분 | 뜻 |
|---|---|
| `for p in 20022 15034 8080; do ... done` | `p`에 포트 번호를 하나씩 넣어 반복한다 |
| `</dev/tcp/주소/포트` | 그 주소와 포트로 TCP 접속을 시도한다(아래 설명) |
| `bash -c "..."` | `timeout`은 프로그램만 실행할 수 있다. `</dev/tcp/...`는 bash의 기능이므로 bash를 하나 띄워 그 안에서 실행한다 |
| `timeout 3` | 3초 안에 끝나지 않으면 중단한다. UFW의 `deny`는 거절 응답 없이 버리므로, 없으면 오래 기다린다 |
| `2>/dev/null` | 접속 실패 오류 문구를 숨긴다 |
| `&& echo "open"` | 접속에 성공하면 출력한다 |
| `\|\| echo "blocked"` | 실패하면 출력한다 |

**`</dev/tcp/주소/포트`는 어떻게 접속을 시도하는가?**

전화에 비유하면 주소는 전화번호, 포트는 내선 번호다. 이 명령은 **전화를 걸어 상대가 받는지만 확인하고 바로 끊는 것**과 같다.

1. `<`는 원래 "뒤에 적은 파일을 열어 입력으로 쓰라"는 기호다. 예: `wc -l < a.txt`
2. bash는 파일 이름이 `/dev/tcp/주소/포트` 모양이면 파일을 여는 대신 **그 주소와 포트로 TCP 접속**을 한다. `/dev/tcp`라는 폴더는 실제로 없고, bash가 정해 둔 약속이다.
3. 운영체제가 상대에게 "접속해도 되는가?"라는 신호(SYN)를 보내고 응답을 기다린다.
4. 응답에 따라 명령의 성공과 실패가 정해진다. `<` 앞에 명령이 없으므로 데이터는 주고받지 않고 바로 끊는다.

| 상대의 상태 | 돌아오는 응답 | 전화에 비유하면 | 출력 |
|---|---|---|---|
| 서비스가 있고 방화벽이 허용 | 수락(SYN-ACK) | 상대가 받는다 | 바로 `open` |
| 방화벽은 허용하지만 서비스가 없음 | 거절(RST) | 없는 번호라고 안내한다 | 바로 `blocked` |
| 방화벽이 버림 | 없음 | 신호만 계속 간다 | 3초 뒤 `blocked` |

`<`를 빠뜨리면 bash가 `/dev/tcp/...`라는 프로그램을 실행하려다 실패하므로, 포트가 열려 있어도 항상 `blocked`가 나온다. 또 bash의 기능이므로 Mac의 기본 셸인 zsh에서는 동작하지 않는다.

**`&&`와 `||`는 어떻게 결과를 고르는가?** 모든 명령은 끝날 때 성공(0)이나 실패(0이 아닌 값)를 남긴다. `A && B`는 A가 성공하면 B를, `A || B`는 A가 실패하면 B를 실행한다. 그래서 접속에 성공하면 `open`, 실패하면 `blocked`가 출력된다.

**`\"`와 `\$p`에 `\`를 붙이는 이유:** 큰따옴표 안의 변수는 호스트의 셸이 먼저 값으로 바꾼다. `$IP`는 호스트에서 구한 값이라 그대로 두고, `$p`는 컨테이너 안에서 정해지므로 `\`를 붙여 호스트가 바꾸지 않게 한다. `\"`는 바깥쪽 큰따옴표가 중간에 끝나지 않게 한다.

**주의:** `blocked`는 "접속되지 않았다"는 뜻이다. 서비스가 꺼져 있어도 `blocked`로 나온다. 그래서 앞에서 8080에 시험용 서비스를 먼저 띄웠다.

</details>

**이 시험은 앱을 실행한 뒤 두 번까지만 정확하다.** 제공된 앱은 들어온 접속을 꺼내 처리하지 않아 두 번 접속하면 대기열이 가득 찬다. 세 번째부터는 방화벽과 관계없이 `15034 blocked`로 나온다. 이때는 컨테이너 안에서 앱을 재시작한 뒤 다시 시험한다.

```bash
pkill -INT -n -x agent-app-linux; sleep 4
/opt/agent-src/server/4_app.sh
```

**결과**

```text
20022 open
15034 open
8080 blocked
```

시험이 끝나면 **컨테이너 안에서** 시험용 서비스를 끈다.

```bash
pkill -f 'sshd.*-p 8080'
```

**판정: 정상.** `Status: active`이고 기본 정책이 `deny (incoming)`이며, 허용 규칙은 두 포트뿐이다. 8080은 서비스가 떠 있는데도 차단됐다. 증거: [02_firewall.txt](docs/evidence/02_firewall.txt)

**firewalld를 쓴다면:** 같은 정책을 다음 명령으로 설정하고 확인한다. 이 과제에서는 UFW를 선택했으므로 실행하지 않았다. 두 도구를 함께 켜면 규칙이 충돌하므로 하나만 쓴다.

| 할 일 | UFW(사용) | firewalld(참고) |
|---|---|---|
| 포트 허용 | `ufw allow 20022/tcp` | `firewall-cmd --permanent --add-port=20022/tcp` |
| 적용 | `ufw --force enable` | `firewall-cmd --reload` |
| 활성 상태 확인 | `ufw status` | `firewall-cmd --state` |
| 허용 목록 확인 | `ufw status verbose` | `firewall-cmd --list-all` |

참고로 UFW의 기본 규칙(`/etc/ufw/before.rules`)에는 로컬 네트워크 탐색용 UDP 멀티캐스트(5353, 1900) 허용이 들어 있다. 직접 연 포트가 아니며, TCP로 허용된 포트는 위의 두 개뿐이다.

### 2.3 계정과 그룹

**요구사항**

| 계정 | 역할 | `agent-common` | `agent-core` | 권한을 주는 목적 |
|---|---|---|---|---|
| `agent-admin` | 운영/관리, cron 실행자 | ○ | ○ | 앱과 관제를 실행하고 키와 로그를 관리한다 |
| `agent-dev` | 개발/운영, monitor.sh 작성자 | ○ | ○ | 스크립트를 고치고 로그로 장애를 분석한다 |
| `agent-test` | QA/테스트 | ○ | ✕ | 공유 파일로 시험만 한다. 키와 로그는 필요 없다 |

- **`agent-common`:** 협업 그룹. 공유 폴더 `upload_files`를 함께 읽고 쓴다.
- **`agent-core`:** 운영 그룹. 키와 로그에 접근하고 관제 스크립트를 실행한다.

**설정 명령**

```bash
groupadd -f agent-common
groupadd -f agent-core
useradd -m -s /bin/bash agent-admin
useradd -m -s /bin/bash agent-dev
useradd -m -s /bin/bash agent-test
usermod -aG agent-common,agent-core agent-admin
usermod -aG agent-common,agent-core agent-dev
usermod -aG agent-common agent-test
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

| 명령 | 이유 |
|---|---|
| `groupadd -f` | 그룹을 만든다. `-f`는 이미 있어도 오류로 처리하지 않는다 |
| `useradd -m -s /bin/bash` | 계정을 만든다. `-m`은 홈 디렉토리 생성, `-s`는 로그인 셸 지정 |
| `usermod -aG` | 보조 그룹에 추가한다. **`-a`를 빼면 목록에 없는 기존 보조 그룹에서 빠진다** |

</details>

**확인 명령**

```bash
id agent-admin; id agent-dev; id agent-test
getent group agent-common agent-core
```

**결과**

```text
$ id agent-admin; id agent-dev; id agent-test
uid=1000(agent-admin) gid=1002(agent-admin) groups=1002(agent-admin),1000(agent-common),1001(agent-core)
uid=1001(agent-dev) gid=1003(agent-dev) groups=1003(agent-dev),1000(agent-common),1001(agent-core)
uid=1002(agent-test) gid=1004(agent-test) groups=1004(agent-test),1000(agent-common)

$ getent group agent-common agent-core
agent-common:x:1000:agent-admin,agent-dev,agent-test
agent-core:x:1001:agent-admin,agent-dev
```

**판정: 정상.** `agent-common`에는 세 계정이 모두 있고, `agent-core`에는 `agent-test`가 없다. 증거: [03_accounts.txt](docs/evidence/03_accounts.txt)

### 2.4 디렉토리 구조와 접근 권한

**요구사항**

| 경로 | 그룹 | 접근 |
|---|---|---|
| `$AGENT_HOME/upload_files` | `agent-common` | admin, dev, test 읽기/쓰기 |
| `$AGENT_HOME/api_keys` | `agent-core`만 | admin, dev 읽기/쓰기 |
| `/var/log/agent-app` | `agent-core`만 | admin, dev 읽기/쓰기 |

**설정 명령**

```bash
# 홈 디렉토리 통과 허용
setfacl -m g:agent-common:--x /home/agent-admin

# 디렉토리 생성
install -d -o agent-admin -g agent-common -m 750 $AGENT_HOME
install -d -o agent-dev -g agent-core -m 750 $AGENT_HOME/bin
install -d -o agent-admin -g agent-common -m 2770 $AGENT_HOME/upload_files
install -d -o agent-admin -g agent-core -m 2770 $AGENT_HOME/api_keys
install -d -o agent-admin -g agent-core -m 2770 /var/log/agent-app

# 공유 폴더 ACL: agent-common
ACL=u::rwx,g::rwx,g:agent-common:rwx,m::rwx,o::---
setfacl -m $ACL $AGENT_HOME/upload_files
setfacl -d -m $ACL $AGENT_HOME/upload_files

# 보안 폴더 ACL: agent-core
ACL=u::rwx,g::rwx,g:agent-core:rwx,m::rwx,o::---
setfacl -m $ACL $AGENT_HOME/api_keys /var/log/agent-app
setfacl -d -m $ACL $AGENT_HOME/api_keys /var/log/agent-app
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

| 명령 | 이유 |
|---|---|
| `setfacl -m g:agent-common:--x /home/agent-admin` | 홈은 750이라 다른 계정이 들어갈 수 없다. 통과 권한(`x`)만 주어 안쪽 폴더에 갈 수 있게 하고, 홈의 목록은 볼 수 없게 한다 |
| `install -d -o -g -m` | 폴더를 만들면서 소유자, 그룹, 권한을 한 번에 지정한다 |
| `-m 2770` | 소유자와 그룹만 읽기·쓰기·들어가기가 가능하다. 맨 앞 2(setgid)는 새 파일이 폴더의 그룹을 물려받게 한다 |
| `setfacl -m` | 폴더 자체의 ACL을 설정한다. `o::---`는 그 외 사용자의 접근을 막는다 |
| `setfacl -d -m` | 앞으로 폴더 안에 생길 파일에 적용될 기본 ACL. 만든 사람의 umask와 관계없이 그룹이 읽고 쓸 수 있게 한다 |

</details>

디렉토리마다 접근 목적과 피해가 다르므로 나누어 관리한다.

| 디렉토리 | 접근 목적 | 잘못 열려 있을 때의 피해 |
|---|---|---|
| `upload_files` | 세 계정의 협업 | 작다. 모두가 쓰는 파일이다 |
| `api_keys` | 앱 인증. 거의 바뀌지 않고 읽기만 한다 | **유출**: 다른 사람이 키로 서비스를 쓴다 |
| `/var/log/agent-app` | 장애 분석. 계속 추가로 쓴다 | **변조**: 장애나 침입의 흔적을 지울 수 있다 |

키와 로그는 허용 그룹이 같지만 폴더를 분리했다. 로그를 압축·삭제하는 작업이 키 파일을 건드리지 않고, 나중에 로그만 다른 팀에 열어 주더라도 키는 그대로 보호된다.

**확인 명령**

```bash
ls -ld $AGENT_HOME $AGENT_HOME/* /var/log/agent-app
getfacl -p $AGENT_HOME/api_keys
```

**결과**

```text
$ ls -ld $AGENT_HOME $AGENT_HOME/* /var/log/agent-app
drwxr-x---  1 agent-admin agent-common 46 Dec 14 12:54 /home/agent-admin/agent-app
drwxrws---+ 1 agent-admin agent-core    0 Dec 14 12:54 /home/agent-admin/agent-app/api_keys
drwxr-x---  1 agent-dev   agent-core    0 Dec 14 12:54 /home/agent-admin/agent-app/bin
drwxrws---+ 1 agent-admin agent-common  0 Dec 14 12:54 /home/agent-admin/agent-app/upload_files
drwxrws---+ 1 agent-admin agent-core    0 Dec 14 12:54 /var/log/agent-app

$ getfacl -p $AGENT_HOME/api_keys
# file: /home/agent-admin/agent-app/api_keys
# owner: agent-admin
# group: agent-core
# flags: -s-
user::rwx
group::rwx
group:agent-core:rwx
mask::rwx
other::---
default:user::rwx
default:group::rwx
default:group:agent-core:rwx
default:mask::rwx
default:other::---
```

`drwxrws---`의 `s`는 setgid, 끝의 `+`는 ACL이 있다는 표시다.

계정을 바꿔 가며 실제로 접근해 본다.

```bash
su - agent-dev -c "echo hello > $AGENT_HOME/upload_files/a.txt"
su - agent-test -c "echo world >> $AGENT_HOME/upload_files/a.txt && cat $AGENT_HOME/upload_files/a.txt"
su - agent-dev -c "touch $AGENT_HOME/api_keys/t /var/log/agent-app/t && echo dev-write-OK; rm $AGENT_HOME/api_keys/t /var/log/agent-app/t"
su - agent-test -c "ls $AGENT_HOME/api_keys"
su - agent-test -c "ls /var/log/agent-app"
su - agent-test -c "touch /var/log/agent-app/t"
rm $AGENT_HOME/upload_files/a.txt
```

```text
$ su - agent-dev -c "echo hello > ...a.txt"                   (출력 없음 = 성공)

$ su - agent-test -c "echo world >> ...a.txt && cat ...a.txt"
hello
world

$ su - agent-dev -c "touch .../api_keys/t /var/log/agent-app/t && echo dev-write-OK; ..."
dev-write-OK

$ su - agent-test -c "ls $AGENT_HOME/api_keys"
ls: cannot open directory '/home/agent-admin/agent-app/api_keys': Permission denied

$ su - agent-test -c "ls /var/log/agent-app"
ls: cannot open directory '/var/log/agent-app': Permission denied

$ su - agent-test -c "touch /var/log/agent-app/t"
touch: cannot touch '/var/log/agent-app/t': Permission denied
```

긴 경로와 명령은 `...`으로 줄여 적었다.

세 계정으로 모든 폴더를 확인한 결과를 정책의 이유와 함께 정리하면 다음과 같다([15_checks.txt](docs/evidence/15_checks.txt)).

| 폴더 | admin | dev | test | 이렇게 정한 이유 |
|---|---|---|---|---|
| `upload_files` | 읽기/쓰기 | 읽기/쓰기 | 읽기/쓰기 | 협업 파일이므로 모두 쓴다 |
| `api_keys` | 읽기/쓰기 | 읽기/쓰기 | **거부** | 시험에 키가 필요 없으므로 유출 경로를 줄인다 |
| `/var/log/agent-app` | 읽기/쓰기 | 읽기/쓰기 | **거부** | 운영 기록의 변조를 막는다 |

**판정: 정상.** `agent-dev`가 만든 공유 파일을 `agent-test`가 수정할 수 있다. 보안 폴더 두 곳은 `agent-dev`는 쓸 수 있고 `agent-test`는 모두 거부된다. 증거: [04_permissions.txt](docs/evidence/04_permissions.txt)(접근 시험 15개 항목)

### 2.5 환경 변수와 키 파일

**요구사항**

- 환경 변수 `AGENT_HOME`, `AGENT_PORT`, `AGENT_UPLOAD_DIR`, `AGENT_KEY_PATH`, `AGENT_LOG_DIR`을 설정한다.
- `$AGENT_HOME/api_keys/t_secret.key`에 `agent_api_key_test` 한 줄을 저장한다.

**설정 명령 – 환경 변수**

```bash
cat > /etc/profile.d/agent-app.sh <<'EOF'
export AGENT_HOME=/home/agent-admin/agent-app
export AGENT_PORT=15034
export AGENT_UPLOAD_DIR=$AGENT_HOME/upload_files
export AGENT_KEY_PATH=$AGENT_HOME/api_keys/t_secret.key
export AGENT_LOG_DIR=/var/log/agent-app
EOF
chmod 644 /etc/profile.d/agent-app.sh
```

`/etc/profile.d/`의 `.sh` 파일은 로그인할 때 자동으로 읽히므로 모든 계정에 같은 값이 적용된다. `export`가 있어야 셸에서 실행한 프로그램에도 값이 전달된다. 경로와 포트를 코드 밖에 두면 프로그램을 고치지 않고 환경에 맞게 바꿀 수 있다.

**설정 명령 – 키 파일**

```bash
echo 'agent_api_key_test' > $AGENT_HOME/api_keys/t_secret.key
chown agent-admin:agent-core $AGENT_HOME/api_keys/t_secret.key
chmod 660 $AGENT_HOME/api_keys/t_secret.key
ln -sfn t_secret.key $AGENT_HOME/api_keys/secret.key
chown -h agent-admin:agent-core $AGENT_HOME/api_keys/secret.key
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

| 명령 | 이유 |
|---|---|
| `chmod 660` | 소유자와 `agent-core` 그룹만 읽고 쓸 수 있게 한다 |
| `ln -sfn` | 제공 앱이 `secret.key`라는 이름으로 파일을 찾으므로 과제가 지정한 파일에 링크를 연결한다(1.4) |
| `chown -h` | 링크가 가리키는 파일이 아니라 링크 자체의 소유자를 바꾼다 |

</details>

**확인 명령**

```bash
su - agent-admin -c 'env | grep ^AGENT_'
ls -l $AGENT_HOME/api_keys
su - agent-admin -c 'cat $AGENT_KEY_PATH; wc -l < $AGENT_KEY_PATH'
su - agent-test -c 'cat $AGENT_KEY_PATH'
```

`su -`의 `-`가 있어야 로그인 셸이 되어 환경 변수가 적용된다.

**결과**

```text
$ su - agent-admin -c 'env | grep ^AGENT_'
AGENT_UPLOAD_DIR=/home/agent-admin/agent-app/upload_files
AGENT_PORT=15034
AGENT_KEY_PATH=/home/agent-admin/agent-app/api_keys/t_secret.key
AGENT_HOME=/home/agent-admin/agent-app
AGENT_LOG_DIR=/var/log/agent-app

$ ls -l $AGENT_HOME/api_keys
lrwxrwxrwx  1 agent-admin agent-core 12 Dec 14 12:54 secret.key -> t_secret.key
-rw-rw----+ 1 agent-admin agent-core 19 Dec 14 12:54 t_secret.key

$ su - agent-admin -c 'cat $AGENT_KEY_PATH; wc -l < $AGENT_KEY_PATH'
agent_api_key_test
1

$ su - agent-test -c 'cat $AGENT_KEY_PATH'
cat: /home/agent-admin/agent-app/api_keys/t_secret.key: Permission denied
```

**판정: 정상.** 변수 5개가 요구한 값과 같다. 키 파일은 지정한 내용 한 줄이며 `agent-test`는 읽을 수 없다. 증거: [05_app.txt](docs/evidence/05_app.txt)

### 2.6 앱 실행

**요구사항**

- 일반 계정으로 실행한다(root 실행 금지).
- Boot Sequence 5단계가 모두 `[OK]`이고 마지막에 `Agent READY`가 출력된다.
- 앱이 `0.0.0.0:15034`에서 LISTEN 상태가 된다.

**설정 명령**

```bash
install -o agent-admin -g agent-core -m 750 /opt/agent-src/app/agent-app-linux-x86 $AGENT_HOME/
runuser -l agent-admin -c '
    cd "$AGENT_HOME" &&
    exec env --default-signal=INT,QUIT AGENT_KEY_PATH="$AGENT_HOME/api_keys" "$AGENT_HOME/agent-app-linux-x86"
' > /tmp/app.log 2>&1 &
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

| 부분 | 이유 |
|---|---|
| `install -o -g -m` | 이미지에 보관한 앱을 실제 위치로 복사하면서 소유자와 권한을 지정한다 |
| `runuser -l agent-admin` | root에서 일반 계정으로 바꿔 실행한다. `-l`은 로그인 셸로 실행해 2.5의 환경 변수를 적용한다 |
| `exec` | 셸을 앱 프로세스로 바꿔 중간에 셸이 남지 않게 한다 |
| `env --default-signal=INT,QUIT` | 백그라운드로 실행해도 Ctrl+C 신호(SIGINT)로 종료할 수 있게 한다(7절) |
| `AGENT_KEY_PATH=...` | 이 앱에만 키 디렉토리 경로를 넘긴다(1.4) |
| `> /tmp/app.log 2>&1 &` | 출력을 파일에 저장하고 백그라운드로 실행한다. `start.sh`로 실행하면 파일 대신 `docker logs`로 본다 |

</details>

**확인 명령** (10초쯤 기다린 뒤 실행)

```bash
head -n 14 /tmp/app.log
ss -tulnp | grep 15034
ps -o user:12,pid,ppid,args -C agent-app-linux-x86
```

**결과**

```text
$ head -n 14 /tmp/app.log
>>> Starting Agent Boot Sequence...
[1/5] Checking User Account               [OK]
   ... Running as service user 'agent-admin' (uid=1000)
[2/5] Verifying Environment Variables     [OK]
   ... All required Envs correct
[3/5] Checking Required Files             [OK]
   ... Verified 'secret.key' with correct key string.
[4/5] Checking Port Availability          [OK]
   ... Port 15034 is available.
[5/5] Verifying Log Permission            [OK]
   ... Log directory is writable: /var/log/agent-app
------------------------------------------------------------
All Boot Checks Passed!
Agent READY

$ ss -tulnp | grep 15034
tcp   LISTEN 0      1            0.0.0.0:15034      0.0.0.0:*

$ ps -o user:12,pid,ppid,args -C agent-app-linux-x86
USER             PID    PPID COMMAND
agent-admin      339     337 /home/agent-admin/agent-app/agent-app-linux-x86
agent-admin      341     339 /home/agent-admin/agent-app/agent-app-linux-x86
```

| 부트 단계 | 확인하는 것 | 실패하면 볼 곳 |
|---|---|---|
| 1/5 User Account | root가 아닌 일반 계정인가 | 실행 계정(`runuser`) |
| 2/5 Environment Variables | 환경 변수가 요구한 값과 같은가 | 2.5, 키 경로는 1.4 |
| 3/5 Required Files | 키 파일이 있고 내용이 맞는가 | 2.5의 키 파일과 링크 |
| 4/5 Port Availability | 15034번을 다른 프로그램이 쓰고 있지 않은가 | `ss -tlnp` |
| 5/5 Log Permission | 로그 폴더에 쓸 수 있는가 | 2.4의 권한 |

`Agent READY`는 시작 준비가 끝났다는 뜻이고, 이어지는 `Agent listening at port 15034`부터 접속을 받는다. 그 뒤 반복되는 `Step Info`, `[CPU]`, `[Memory]` 줄은 앱이 부하를 올리고 내리는 정상 동작이다.

앱은 부모와 자식 두 프로세스로 실행된다. 잘못된 조건에서는 해당 단계에서 멈추는 것도 확인했다([15_checks.txt](docs/evidence/15_checks.txt)).

```text
(실패 1: root로 실행)
[1/5] Checking User Account               [FAIL]
   >>> Error: Running as 'root' is forbidden.

(실패 2: 키 경로를 디렉토리가 아닌 파일로 지정)
[1/5] Checking User Account               [OK]
[2/5] Verifying Environment Variables     [FAIL]
   >>> Key Path Mismatch. Expected: /home/agent-admin/agent-app/api_keys
```

**판정: 정상.** 5단계가 모두 `[OK]`이고 `Agent READY`가 나왔다. 실행 계정은 `agent-admin`이고 `0.0.0.0:15034`에서 LISTEN 중이다. 증거: [05_app.txt](docs/evidence/05_app.txt)

### 2.7 monitor.sh 설치와 권한

**요구사항**

- 경로 `$AGENT_HOME/bin/monitor.sh`, 소유자 `agent-dev`, 그룹 `agent-core`, 권한 750
- cron 실행 계정인 `agent-admin`이 실행할 수 있어야 한다.

**설정 명령**

```bash
install -o agent-dev -g agent-core -m 750 /opt/agent-src/bin/*.sh $AGENT_HOME/bin/
echo '%agent-core ALL=(root) NOPASSWD: /usr/sbin/ufw status' > /etc/sudoers.d/agent-monitor
chmod 440 /etc/sudoers.d/agent-monitor
visudo -cf /etc/sudoers.d/agent-monitor
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

| 명령 | 이유 |
|---|---|
| `install ... *.sh` | `monitor.sh`와 보너스 스크립트 2개를 지정한 소유자와 권한으로 설치한다 |
| `echo '%agent-core ...'` | 방화벽 상태 조회에는 root 권한이 필요하다. `agent-core`에 `ufw status` **한 명령만** 비밀번호 없이 허용한다 |
| `visudo -cf` | sudo 설정의 문법을 검사한다. 잘못된 파일은 sudo 전체를 못 쓰게 만들 수 있다 |

</details>

**확인 명령**

```bash
ls -l $AGENT_HOME/bin
su - agent-test -c '$AGENT_HOME/bin/monitor.sh'
su - agent-dev -c 'sudo -n /usr/sbin/ufw disable'
```

**결과**

```text
$ ls -l $AGENT_HOME/bin
-rwxr-x--- 1 agent-dev agent-core  5698 Dec 14 12:54 log_retention.sh
-rwxr-x--- 1 agent-dev agent-core 13576 Dec 14 12:54 monitor.sh
-rwxr-x--- 1 agent-dev agent-core  7609 Dec 14 12:54 report.sh

$ su - agent-test -c '$AGENT_HOME/bin/monitor.sh'
-bash: line 1: /home/agent-admin/agent-app/bin/monitor.sh: Permission denied

$ su - agent-dev -c 'sudo -n /usr/sbin/ufw disable'
sudo: a password is required
```

파일 크기는 실행 당시의 값이며, 이후 주석을 보완해 지금과 다르다.

**판정: 정상.** `-rwxr-x---`는 750이고 소유자와 그룹이 요구사항과 같다. `agent-core`가 아닌 `agent-test`는 실행할 수 없고, 허용하지 않은 `ufw disable`은 거부된다. `agent-admin`의 실행은 2.8에서 확인한다. 증거: [04_permissions.txt](docs/evidence/04_permissions.txt)

| 계정 | `monitor.sh`와의 관계 | 적용되는 권한(750) | 실행 | 수정 |
|---|---|---|---|---|
| `agent-dev` | 소유자. 스크립트 작성자 | 7 = `rwx` | 가능 | 가능 |
| `agent-admin` | `agent-core` 그룹. **cron 실행 계정** | 5 = `r-x` | 가능 | 불가 |
| `agent-test` | 그 외 | 0 = `---` | 불가 | 불가 |

계정마다 직접 확인한 결과다([15_checks.txt](docs/evidence/15_checks.txt)).

**만든 사람과 실행하는 사람의 분리:** 소유자 `agent-dev`만 스크립트를 고칠 수 있다(`rwx`). cron 실행 계정 `agent-admin`은 `agent-core` 그룹의 권한(`r-x`)으로 **실행만 하고 고치지는 못한다.** `agent-admin`으로 파일을 수정하거나 지우려고 하면 `Permission denied`로 거부된다. 실수나 무단 수정을 막는 장치이며 완전한 차단은 아니다. `agent-admin`은 상위 폴더 `$AGENT_HOME`의 소유자여서 `bin` 폴더 자체의 이름은 바꿀 수 있다.

### 2.8 monitor.sh 동작

**요구사항**

| 구분 | 점검 | 이상 시 | 이유 |
|---|---|---|---|
| **치명적** | 앱 프로세스 실행 | `exit 1` | 서비스가 중단됐다 |
| **치명적** | TCP 15034 LISTEN | `exit 1` | 프로세스가 있어도 접속할 수 없다 |
| 비치명적 | 방화벽 활성화 | `[WARNING]` 후 계속 | 서비스는 되지만 보안이 약해졌다 |
| 비치명적 | CPU > 20%, MEM > 10% | `[WARNING]` 후 계속 | 느려질 수 있지만 아직 동작한다 |
| 비치명적 | DISK_USED > 80% | `[WARNING]` 후 계속 | 가득 차기 전에 정리할 시간이 있다 |

비치명적 항목에서 종료하면 그 시각의 수치가 로그에 남지 않아, 정작 문제가 생긴 순간의 기록을 잃는다.

**설정 명령:** 없다. 2.7에서 설치한 스크립트를 실행한다. 구현 방법은 [5절](#5-자동화-스크립트-소스코드)에 있다.

**(1) 정상 실행**

```bash
su - agent-admin -c '$AGENT_HOME/bin/monitor.sh; echo exit=$?'
```

```text
====== SYSTEM MONITOR RESULT ======

[HEALTH CHECK]
Checking process 'agent-app-linux-x86'... [OK] (PID: 341)
Checking port 15034... [OK]
Checking firewall... [OK] (active)

[RESOURCE MONITORING]
CPU Usage : 7.2%
MEM Usage : 6.2%
DISK Used : 1%
...
[INFO] Log appended: /var/log/agent-app/monitor.log
exit=0
```

`...` 부분에는 `report.sh`의 누적 통계가 나온다(3.1).

**(2) 임계값 경고** – 기준을 0%로 낮춰 세 경고가 모두 나오는지 본다.

```bash
su - agent-admin -c 'CPU_LIMIT=0 MEM_LIMIT=0 DISK_LIMIT=0 $AGENT_HOME/bin/monitor.sh | grep WARNING; echo exit=${PIPESTATUS[0]}'
```

```text
[WARNING] CPU threshold exceeded (4.0% > 0%)
[WARNING] MEM threshold exceeded (6.2% > 0%)
[WARNING] DISK threshold exceeded (1% > 0%)
exit=0
```

기본 기준값에서도 확인했다. 다음은 2026-12-12에 실제 부하(`yes` 3개와 메모리 2GB 점유)를 준 결과다. 디스크는 실제로 80%까지 채우지 않고 위의 방법으로만 확인했다.

```text
[WARNING] CPU threshold exceeded (50.6% > 20%)
[WARNING] MEM threshold exceeded (17.5% > 10%)
```

**(3) 방화벽 비활성** – 방화벽을 껐다가 시험 후 반드시 다시 켠다.

```bash
ufw disable
su - agent-admin -c '$AGENT_HOME/bin/monitor.sh > /tmp/fw.txt; echo exit=$?; grep firewall /tmp/fw.txt'
ufw --force enable
```

```text
exit=0
Checking firewall... [WARNING] firewall is not active
```

**(4) 포트 이상** – 아무도 쓰지 않는 15999번을 점검하게 한다.

```bash
su - agent-admin -c 'AGENT_PORT=15999 $AGENT_HOME/bin/monitor.sh; echo exit=$?'
```

```text
Checking process 'agent-app-linux-x86'... [OK] (PID: 341)
Checking port 15999... [FAIL]
[2026-12-14 12:54:49] [ERROR] TCP port 15999 is not listening
exit=1
```

프로세스가 살아 있어도 포트 점검이 따로 필요한 이유다. 다음은 앱을 끄고 이름만 같고 포트를 열지 않는 시험용 프로세스를 띄운 결과다([14_review.txt](docs/evidence/14_review.txt)). 프로세스만 봤다면 정상으로 판단했을 것이다.

```text
Checking process 'agent-app-linux-x86'... [OK] (PID: 356)
Checking port 15034... [FAIL]
[2026-12-14 13:56:01] [ERROR] TCP port 15034 is not listening
exit=1
```

| 프로세스 | 포트 LISTEN | 외부 접속 | 가능한 원인 | `monitor.sh` |
|---|---|---|---|---|
| ✕ | ✕ | ✕ | 앱이 종료됨 | 프로세스 `[FAIL]` |
| ○ | ✕ | ✕ | 다른 프로그램이 포트를 먼저 사용(`Address already in use`), 시작 중이거나 멈춤, 설정한 포트가 다름 | 포트 `[FAIL]` |
| ○ | `127.0.0.1`만 | ✕ | 앱이 로컬 주소에만 바인딩됨 | `[OK]`, **감지 못 함** |
| ○ | ○ | ✕ | 방화벽이 포트를 막음(2.2의 8080 시험) | `[OK]`, **감지 못 함** |

접속이 안 될 때는 안쪽부터 바깥쪽으로 확인한다.

1. **프로세스:** `pgrep -x agent-app-linux`. 없으면 앱을 다시 실행한다.
2. **리슨:** `ss -tlnp | grep 15034`. 없으면 바인딩 실패다. 앱 로그에서 `Address already in use`를 찾고, 포트를 쓰는 다른 프로그램을 확인한다.
3. **바인딩 주소:** 2번 결과가 `0.0.0.0`인지 `127.0.0.1`인지 본다. `127.0.0.1`이면 서버 안에서만 접속된다.
4. **방화벽:** `ufw status`에 `15034/tcp ALLOW`가 있는지 본다.
5. **외부 접속:** 다른 컴퓨터에서 접속해 본다. 1~4번이 정상인데 실패하면 중간 네트워크나 Docker의 포트 연결을 의심한다.

방화벽은 바인딩을 막지 않는다. 막힌 포트도 서버 안에서는 LISTEN으로 보이므로, 마지막 두 경우는 다른 컴퓨터에서 접속해 봐야 알 수 있다.

**(5) 프로세스 이상** – 앱을 종료해야 하므로 **3절까지 마친 뒤 마지막에** 실행한다. `SIGINT`는 Ctrl+C와 같은 신호다.

```bash
pkill -INT -n -x agent-app-linux; sleep 3
su - agent-admin -c '$AGENT_HOME/bin/monitor.sh; echo exit=$?'
```

```text
Checking process 'agent-app-linux-x86'... [FAIL]
[2026-12-14 12:57:23] [ERROR] process 'agent-app-linux-x86' is not running
exit=1
```

**사례 정리** – 위의 시험을 같은 형식으로 모으면 다음과 같다([15_checks.txt](docs/evidence/15_checks.txt)).

| 사례 | 프로세스 | 포트 | 방화벽 | 종료 코드 | 운영자가 할 일 |
|---|---|---|---|---|---|
| 정상 | `[OK]` | `[OK]` | `[OK]` | 0 | 없음 |
| 앱이 꺼짐 | `[FAIL]` | 점검 안 함 | 점검 안 함 | **1** | 바로 앱을 다시 실행한다 |
| 포트가 닫힘 | `[OK]` | `[FAIL]` | 점검 안 함 | **1** | 포트 충돌과 앱 로그를 확인한다 |
| 방화벽이 꺼짐 | `[OK]` | `[OK]` | `[WARNING]` | 0 | 서비스는 유지하고 방화벽을 켠다 |
| 자원 초과 | `[OK]` | `[OK]` | `[OK]` | 0, `[WARNING]` | 계속되는지 추세를 본다 |

**판정: 정상.** 프로세스나 포트에 이상이 있으면 `exit=1`로 끝난다. 방화벽과 자원 문제는 `[WARNING]`만 출력하고 `exit=0`으로 끝난다. 증거: [06_monitor.txt](docs/evidence/06_monitor.txt), [11_app_down.txt](docs/evidence/11_app_down.txt)

컨테이너의 `/proc`은 Docker 가상머신 전체를 보여 주므로 CPU와 메모리 값은 컨테이너가 아닌 **가상머신 전체** 기준이다.

### 2.9 로그 기록과 용량 관리

**요구사항**

- `/var/log/agent-app/monitor.log`에 `[YYYY-MM-DD HH:MM:SS] PID:... CPU:..% MEM:..% DISK_USED:..%` 형식으로 기록한다.
- 로그는 최대 10MB, 10개 파일을 유지한다.

기록은 `monitor.sh`가, 용량 관리는 리눅스의 표준 회전 도구인 **logrotate**가 맡는다.

**설정 명령**

```bash
install -o root -g root -m 644 /opt/agent-src/server/logrotate-agent-app.conf /etc/logrotate.d/agent-app
cat > /etc/cron.d/agent-logrotate <<'EOF'
*/5 * * * * root /usr/sbin/logrotate /etc/logrotate.d/agent-app 2>>/var/log/agent-app/monitor_error.log
EOF
chmod 644 /etc/cron.d/agent-logrotate
```

설치하는 [logrotate-agent-app.conf](server/logrotate-agent-app.conf)의 핵심은 다음과 같다.

```text
/var/log/agent-app/monitor.log {
    su agent-admin agent-core
    size 10M
    rotate 9
    missingok
    notifempty
    nocompress
    dateext
    dateformat .%Y%m%d-%H%M%S
    extension .log
    create 0660 agent-admin agent-core
}
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

| 부분 | 이유 |
|---|---|
| `size 10M` | 파일이 10MB에 이르면 회전한다. 날짜와 관계없이 크기로만 판단한다 |
| `rotate 9` | 회전된 파일을 9개 남긴다. 현재 파일을 더해 **최대 10개**다 |
| `create 0660 ...` | 이름을 바꾼 뒤 같은 소유자와 권한으로 새 파일을 만든다 |
| `su agent-admin agent-core` | root 대신 이 계정의 권한으로 처리한다. 로그 폴더에 그룹 쓰기 권한이 있어 이 설정이 필요하다 |
| `dateext`, `dateformat`, `extension` | 이름을 `monitor.<날짜-시각>.log`로 만든다. 언제 회전했는지 알 수 있고 보존 정책의 `*.log` 대상에도 포함된다 |
| `missingok`, `notifempty` | 파일이 없거나 비어 있으면 오류 없이 넘어간다 |
| `nocompress` | 회전된 로그도 `report.sh`가 읽을 수 있게 둔다. 압축은 보존 정책이 한다 |
| `*/5 * * * * root` | logrotate는 스스로 실행되지 않으므로 cron이 **5분마다** 실행한다. 기본 예약은 하루 한 번이라 급증에 늦다 |

</details>

앱 로그 `agent_app.log`에도 같은 한도를 적용하되 `create` 대신 **`copytruncate`** 를 쓴다. 앱은 파일을 계속 열어 두므로 이름을 바꾸면 옛 파일에 계속 쓴다. `copytruncate`는 복사본을 만들고 원본을 비우므로 앱을 재시작하지 않아도 된다. 복사와 비우기 사이에 쓴 줄은 유실될 수 있다.

**회전 순서:** 크기 확인 → `monitor.log`의 이름을 변경 → 새 `monitor.log` 생성 → 9개를 넘는 오래된 파일 삭제. `monitor.sh`는 실행할 때마다 파일을 새로 열므로 다음 기록부터 새 파일에 남는다.

5분마다 확인하므로 10MB를 조금 넘을 수 있다. `monitor.log`는 1분에 약 60바이트씩 늘어 초과분은 수백 바이트 정도다.

**확인 명령 – 형식**

```bash
tail -n 3 /var/log/agent-app/monitor.log
```

```text
[2026-12-14 12:54:46] PID:341 CPU:7.2% MEM:6.2% DISK_USED:1%
[2026-12-14 12:54:47] PID:341 CPU:4.0% MEM:6.2% DISK_USED:1%
[2026-12-14 12:54:48] PID:341 CPU:5.4% MEM:6.2% DISK_USED:1%
```

한 줄은 다음과 같이 나뉜다.

| 부분 | 뜻 | 장애를 추적할 때 |
|---|---|---|
| `[2026-12-14 12:54:46]` | 기록 시각. 연-월-일 시:분:초(한국 시간) | 줄이 빠진 시각이 중단된 시각이다 |
| `PID:341` | 앱의 프로세스 번호 | 바뀌었으면 그사이 재시작된 것이다 |
| `CPU:7.2%` | 최근 1초 동안의 전체 CPU 사용률 | 갑자기 오르면 부하나 무한 반복을 의심한다 |
| `MEM:6.2%` | 전체 메모리 사용률 | 내려오지 않고 계속 오르면 누수를 의심한다 |
| `DISK_USED:1%` | 루트 파티션(`/`) 사용률 | 80%에 가까워지면 정리한다 |

이렇게 비교하려면 지난 기록이 남아 있어야 하므로 `>`가 아닌 `>>`로 쓴다. 매분 실행할 때 3분 뒤의 결과가 다르다.

| 기호 | 동작 | 3분 뒤 `monitor.log` |
|---|---|---|
| `>` | 기존 내용을 지우고 쓴다 | 1줄. 마지막 상태만 남아 변화를 알 수 없다 |
| `>>` | 파일 끝에 추가한다 | 3줄. 변화를 비교할 수 있지만 계속 커지므로 회전이 필요하다 |

같은 내용을 세 번 기록해 비교한 결과다.

```text
$ for i in 1 2 3; do echo "기록 $i" > /tmp/a.log; echo "기록 $i" >> /tmp/b.log; done

$ cat /tmp/a.log            (> 로 기록)
기록 3

$ cat /tmp/b.log            (>> 로 기록)
기록 1
기록 2
기록 3
```

**확인 명령 – 설정 검사.** `-d`는 실제로 회전하지 않고 어떻게 처리할지만 보여 준다.

```bash
logrotate -d /etc/logrotate.d/agent-app 2>&1 | grep -E 'rotating pattern|error|does not need'
```

```text
rotating pattern: /var/log/agent-app/monitor.log  10485760 bytes (9 rotations)
  log does not need rotating (log size is below the 'size' threshold)
rotating pattern: /var/log/agent-app/agent_app.log  10485760 bytes (9 rotations)
  log does not need rotating (log size is below the 'size' threshold)
```

**확인 명령 – 회전.** 실제 로그를 건드리지 않도록 같은 설정에서 경로만 `/tmp/rot`으로 바꿔 시험한다. 10MB 파일을 한 번 회전하고, 이어서 12번 더 반복한다(약 15초).

```bash
install -d -o agent-admin -g agent-core -m 2770 /tmp/rot
sed 's#/var/log/agent-app#/tmp/rot#' /etc/logrotate.d/agent-app > /tmp/rot.conf
truncate -s 10M /tmp/rot/monitor.log
chown agent-admin:agent-core /tmp/rot/monitor.log
logrotate -s /tmp/rot.state /tmp/rot.conf
ls -l /tmp/rot
for i in $(seq 12); do truncate -s 10M /tmp/rot/monitor.log; sleep 1; logrotate -s /tmp/rot.state /tmp/rot.conf; done
ls /tmp/rot
ls /tmp/rot | wc -l
rm -r /tmp/rot /tmp/rot.conf /tmp/rot.state
```

`-s`는 시험용 상태 파일을 따로 써서 실제 회전 기록과 섞이지 않게 한다.

**결과**

```text
$ ls -l /tmp/rot            (10MB 파일을 한 번 회전한 뒤)
-rw-r--r-- 1 agent-admin agent-core 10485760 Dec 14 14:26 monitor.20261214-142616.log
-rw-rw---- 1 agent-admin agent-core        0 Dec 14 14:26 monitor.log

$ ls /tmp/rot               (12번 더 회전한 뒤)
monitor.20261214-142620.log
monitor.20261214-142621.log
monitor.20261214-142622.log
monitor.20261214-142623.log
monitor.20261214-142624.log
monitor.20261214-142625.log
monitor.20261214-142626.log
monitor.20261214-142627.log
monitor.20261214-142628.log
monitor.log

$ ls /tmp/rot | wc -l
10
```

**cron이 자동으로 회전하는지도 확인했다.** 실제 `monitor.log`를 10MB로 키우고 손대지 않은 결과, 14:25에 회전되고 새 파일에 기록이 이어졌다.

```text
$ ls -l /var/log/agent-app/monitor*.log          (14:22, 회전 전)
10485760 Dec 14 14:22 monitor.log

$ ls -l /var/log/agent-app/monitor*.log          (14:26, 회전 후)
10485882 Dec 14 14:24 monitor.20261214-142501.log
     122 Dec 14 14:26 monitor.log
```

**판정: 정상.** 로그 형식이 요구사항과 같다. 10MB(10485760바이트)에서 회전하고, 13번 회전한 뒤에도 파일은 10개다. 회전은 cron이 자동으로 실행한다. 증거: [08_rotation.txt](docs/evidence/08_rotation.txt)

**크기 기준 회전과 시간 기준 보존의 차이:** 막으려는 문제가 달라 둘 다 필요하다.

| | 회전(logrotate, 2.9) | 보존 정책(`log_retention.sh`, 3.2) |
|---|---|---|
| 기준 | 크기: 10MB, 10개 | 시간: 7일 압축, 30일 삭제 |
| 설정 | `server/logrotate-agent-app.conf` | `bin/log_retention.sh` |
| 실행 시점 | 5분마다 | 매일 03:10 |
| 대상 | `monitor.log`, `agent_app.log` | 로그 폴더의 모든 `*.log` |
| 막는 문제 | 갑자기 늘어난 로그 | 조금씩 쌓인 오래된 로그 |

### 2.10 cron 자동 실행

**요구사항**

- `agent-admin`의 crontab으로 `monitor.sh`를 매분 실행한다.
- 1~2분 안에 `monitor.log`에 새 줄이 자동으로 쌓인다.

| 실행 계정 | 실행 주기 | 스크립트 |
|---|---|---|
| **`agent-admin`** | **매분** | `monitor.sh` |
| `agent-admin` | 매일 03:10 | `log_retention.sh`(보너스 2) |
| `root`(처리는 `agent-admin` 권한) | 5분마다 | logrotate(2.9) |

**설정 명령**

```bash
crontab -u agent-admin - <<'EOF'
SHELL=/bin/bash
AGENT_HOME=/home/agent-admin/agent-app
AGENT_PORT=15034
AGENT_LOG_DIR=/var/log/agent-app
* * * * * /home/agent-admin/agent-app/bin/monitor.sh >/dev/null 2>>/var/log/agent-app/monitor_error.log
10 3 * * * /home/agent-admin/agent-app/bin/log_retention.sh >/dev/null 2>>/var/log/agent-app/monitor_error.log
EOF
cron
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

| 부분 | 이유 |
|---|---|
| `crontab -u agent-admin -` | 이어지는 내용으로 `agent-admin`의 crontab **전체를 교체**한다 |
| `AGENT_HOME=...` 등 | cron은 로그인 셸이 아니어서 2.5의 환경 변수를 읽지 않으므로 따로 적는다 |
| `* * * * *` | 분, 시, 일, 월, 요일 순서이며 `*`는 "매번"이다. 즉 매분 실행한다 |
| `10 3 * * *` | 매일 03:10에 실행한다(보너스 2) |
| `>/dev/null` | 화면 출력은 버린다. 수치는 `monitor.log`에 이미 있다 |
| `2>>...monitor_error.log` | 실패 사유만 파일 끝에 덧붙인다 |
| `cron` | 예약 작업 실행기를 시작한다. 컨테이너에는 systemd가 없어 직접 실행한다 |

</details>

**확인 명령**

```bash
crontab -l -u agent-admin
date '+%F %T'; wc -l < /var/log/agent-app/monitor.log
sleep 130
date '+%F %T'; wc -l < /var/log/agent-app/monitor.log
tail -n 3 /var/log/agent-app/monitor.log
```

**결과** (`crontab -l`은 위에서 등록한 내용과 같아 생략)

```text
$ date '+%F %T'; wc -l < /var/log/agent-app/monitor.log
2026-12-14 12:55:09
3

$ sleep 130                 (출력 없음)

$ date '+%F %T'; wc -l < /var/log/agent-app/monitor.log
2026-12-14 12:57:19
5

$ tail -n 3 /var/log/agent-app/monitor.log
[2026-12-14 12:54:48] PID:341 CPU:5.4% MEM:6.2% DISK_USED:1%
[2026-12-14 12:56:02] PID:341 CPU:8.4% MEM:6.3% DISK_USED:1%
[2026-12-14 12:57:03] PID:341 CPU:8.2% MEM:6.9% DISK_USED:1%
```

**판정: 정상.** 직접 실행하지 않고 130초를 기다리는 동안 3줄에서 5줄로 늘었고, 12:56과 12:57에 한 줄씩 기록됐다. 증거: [07_cron.txt](docs/evidence/07_cron.txt)

## 3. 보너스 과제

### 3.1 report.sh – 요약 리포트

**요구사항**

- `monitor.log`를 분석해 CPU/MEM/DISK의 평균·최대·최소와 샘플 수를 출력한다.
- (선택) 시작/종료 시각을 받아 해당 구간만 분석한다.

**설정 명령:** 없다. 2.7에서 함께 설치했다.

**확인 명령**

```bash
su - agent-admin -c '$AGENT_HOME/bin/report.sh'
```

**결과**

```text
====== STATISTICS REPORT ======
[CPU]
Average : 6.6%
Maximum : 8.4% at 2026-12-14 12:56:02
Minimum : 4.0% at 2026-12-14 12:54:47
[Memory]
Average : 6.4%
Maximum : 6.9% at 2026-12-14 12:57:03
Minimum : 6.2% at 2026-12-14 12:54:46
[Disk]
Average : 1.0%
Maximum : 1.0% at 2026-12-14 12:54:46
Minimum : 1.0% at 2026-12-14 12:54:46
[Samples]
Data Points: 5 samples
Period     : 2026-12-14 12:54:46 ~ 2026-12-14 12:57:03
```

계산과 구간 지정이 맞는지는 값을 아는 예시 로그로 확인한다. CPU 평균은 (10.2 + 18.7 + 25.3) / 3 = 18.1, 메모리 평균은 (3.2 + 5.0 + 9.8) / 3 = 6.0이어야 한다.

```bash
su - agent-admin -c 'cat > /tmp/sample.log <<EOF
[2026-02-25 13:58:01] PID:100 CPU:10.2% MEM:3.2% DISK_USED:23%
[2026-02-25 13:59:01] PID:100 CPU:18.7% MEM:5.0% DISK_USED:23%
[2026-02-25 14:00:01] PID:100 CPU:25.3% MEM:9.8% DISK_USED:23%
EOF
$AGENT_HOME/bin/report.sh -f /tmp/sample.log
$AGENT_HOME/bin/report.sh -f /tmp/sample.log -s "2026-02-25 13:59" -e "2026-02-25 13:59:30" | tail -n 3'
```

```text
$ $AGENT_HOME/bin/report.sh -f /tmp/sample.log
====== STATISTICS REPORT ======
[CPU]
Average : 18.1%
Maximum : 25.3% at 2026-02-25 14:00:01
Minimum : 10.2% at 2026-02-25 13:58:01
[Memory]
Average : 6.0%
Maximum : 9.8% at 2026-02-25 14:00:01
Minimum : 3.2% at 2026-02-25 13:58:01
[Disk]
Average : 23.0%
Maximum : 23.0% at 2026-02-25 13:58:01
Minimum : 23.0% at 2026-02-25 13:58:01
[Samples]
Data Points: 3 samples
Period     : 2026-02-25 13:58:01 ~ 2026-02-25 14:00:01

$ $AGENT_HOME/bin/report.sh -f /tmp/sample.log -s "2026-02-25 13:59" -e "2026-02-25 13:59:30" | tail -n 3
[Samples]
Data Points: 1 samples
Period     : 2026-02-25 13:59:01 ~ 2026-02-25 13:59:01
```

<details>
<summary><b>옵션 설명</b> (눌러서 펼치기)</summary>

| 옵션 | 뜻 |
|---|---|
| `-s` | 시작 시각. 날짜만 쓰면 그날 00:00:00부터 |
| `-e` | 종료 시각. 날짜만 쓰면 그날 23:59:59까지 |
| `-f` | 분석할 파일. 없으면 회전된 로그까지 모두 분석 |
| `-h` | 사용법 출력 |

</details>

**판정: 정상.** 손으로 계산한 평균과 같고, 구간을 지정하면 그 안의 1개만 집계한다. 증거: [09_report.txt](docs/evidence/09_report.txt)

### 3.2 log_retention.sh – 로그 보존 정책

**요구사항**

- 7일 이상 지난 `/var/log/agent-app/*.log`를 압축해 `/var/log/monitor/agent-app/archive/`로 옮긴다.
- 30일 이상 지난 `archive/*.gz`를 삭제한다.
- (권장) 폴더 없음, 권한 부족, 대상 0개를 안전하게 처리한다.

**설정 명령**

```bash
install -d -m 755 /var/log/monitor /var/log/monitor/agent-app
install -d -o agent-admin -g agent-core -m 2770 /var/log/monitor/agent-app/archive
```

보관 폴더를 만든다. 스크립트는 2.7에서 설치했고, 매일 03:10 실행은 2.10에서 등록했다.

**확인 명령** – 수정 날짜를 과거로 바꾼 파일을 `/tmp/ret`에 만들어 시험한다.

```bash
su - agent-admin -c '
mkdir -p /tmp/ret/log /tmp/ret/archive
touch -d "8 days ago" /tmp/ret/log/old8d.log
touch -d "6 days ago" /tmp/ret/log/new6d.log
touch -d "31 days ago" /tmp/ret/archive/a31d.gz
touch -d "29 days ago" /tmp/ret/archive/a29d.gz
export AGENT_LOG_DIR=/tmp/ret/log ARCHIVE_DIR=/tmp/ret/archive
$AGENT_HOME/bin/log_retention.sh; echo exit=$?
ls /tmp/ret/log /tmp/ret/archive
$AGENT_HOME/bin/log_retention.sh; echo exit=$?
AGENT_LOG_DIR=/nonexistent $AGENT_HOME/bin/log_retention.sh; echo exit=$?
ARCHIVE_DIR=/root/archive $AGENT_HOME/bin/log_retention.sh; echo exit=$?
rm -r /tmp/ret'
```

**결과**

```text
$ $AGENT_HOME/bin/log_retention.sh; echo exit=$?        (첫 번째 실행)
[INFO] 압축/이동: /tmp/ret/log/old8d.log -> /tmp/ret/archive/old8d.log.20261214-125720.gz
[INFO] 삭제: /tmp/ret/archive/a31d.gz
[INFO] 완료: 압축 1 건, 삭제 1 건
exit=0

$ ls /tmp/ret/log /tmp/ret/archive
/tmp/ret/archive:
a29d.gz
old8d.log.20261214-125720.gz

/tmp/ret/log:
new6d.log

$ $AGENT_HOME/bin/log_retention.sh; echo exit=$?        (두 번째 실행: 대상 없음)
[INFO] 완료: 압축 0 건, 삭제 0 건
exit=0

$ AGENT_LOG_DIR=/nonexistent $AGENT_HOME/bin/log_retention.sh; echo exit=$?
[2026-12-14 12:57:20] [WARNING] 로그 디렉토리가 없습니다: /nonexistent
exit=1

$ ARCHIVE_DIR=/root/archive $AGENT_HOME/bin/log_retention.sh; echo exit=$?
[2026-12-14 12:57:20] [WARNING] 아카이브 디렉토리를 만들 수 없습니다: /root/archive
exit=1
```

<details>
<summary><b>구현 방법 설명</b> (눌러서 펼치기)</summary>

| 구현 방법 | 이유 |
|---|---|
| `find ... -mtime +6`, `+29` | `find`는 하루 미만을 버리고 "더 큰" 값을 찾으므로 7일 이상은 `+6`, 30일 이상은 `+29`다 |
| `fuser -s 파일` | 프로세스가 열고 있는 로그는 건너뛴다. 지우면 이후 기록이 유실된다. 컨테이너에서는 root로 실행하면 다른 계정이 연 파일을 조회하지 못하므로, **앱과 같은 `agent-admin`으로 실행해야 한다** |
| `gzip -c` | 원본을 두고 압축 결과만 만든다. 압축에 성공한 뒤에만 원본을 지운다 |

</details>

**판정: 정상.** 8일 된 로그는 압축되고 6일 된 로그는 남았다. 31일 된 보관 파일은 삭제되고 29일 된 파일은 남았다. 대상이 없으면 정상 종료하고, 폴더가 없거나 권한이 부족하면 경고 후 `exit=1`로 끝난다. 증거: [10_retention.txt](docs/evidence/10_retention.txt)

## 4. 필수 증거자료 체크리스트

| # | 요구사항 | 확인한 결과 | 판정 | 수행 내역 | 증거 원본 |
|---|---|---|---|---|---|
| 1 | SSH 포트 20022 | `port 20022`, `0.0.0.0:20022` LISTEN | ☑ 정상 | [2.1](#21-ssh-설정) | [01_ssh.txt](docs/evidence/01_ssh.txt) |
| 2 | root 원격 로그인 차단 | 유효한 키로도 `Permission denied` | ☑ 정상 | [2.1](#21-ssh-설정) | [01_ssh.txt](docs/evidence/01_ssh.txt) |
| 3 | 방화벽 활성화, 20022·15034/tcp만 허용 | `Status: active`, 8080 차단 | ☑ 정상 | [2.2](#22-방화벽-설정) | [02_firewall.txt](docs/evidence/02_firewall.txt) |
| 4 | 계정 3개, 그룹 2개 | `agent-test`만 `agent-core`에 없음 | ☑ 정상 | [2.3](#23-계정과-그룹) | [03_accounts.txt](docs/evidence/03_accounts.txt) |
| 5 | 디렉토리 구조와 권한(ACL) | `agent-test`의 보안 폴더 접근 거부 | ☑ 정상 | [2.4](#24-디렉토리-구조와-접근-권한) | [04_permissions.txt](docs/evidence/04_permissions.txt) |
| 6 | 환경 변수와 키 파일 | 변수 5개, 키 1줄 | ☑ 정상 | [2.5](#25-환경-변수와-키-파일) | [05_app.txt](docs/evidence/05_app.txt) |
| 7 | Boot 5단계 `[OK]`, `Agent READY`, 15034 LISTEN | 모두 출력됨, `agent-admin`으로 실행 | ☑ 정상 | [2.6](#26-앱-실행) | [05_app.txt](docs/evidence/05_app.txt) |
| 8 | monitor.sh 소유자·그룹·권한 | `-rwxr-x--- agent-dev agent-core` | ☑ 정상 | [2.7](#27-monitorsh-설치와-권한) | [04_permissions.txt](docs/evidence/04_permissions.txt) |
| 9 | 프로세스·포트 이상 시 `exit 1` | 두 경우 모두 `exit=1` | ☑ 정상 | [2.8](#28-monitorsh-동작) | [06_monitor.txt](docs/evidence/06_monitor.txt), [11_app_down.txt](docs/evidence/11_app_down.txt) |
| 10 | 방화벽·자원 경고 후 계속 진행 | `[WARNING]`, `exit=0` | ☑ 정상 | [2.8](#28-monitorsh-동작) | [06_monitor.txt](docs/evidence/06_monitor.txt) |
| 11 | monitor.log 기록 형식 | 지정 형식과 일치 | ☑ 정상 | [2.9](#29-로그-기록과-용량-관리) | [07_cron.txt](docs/evidence/07_cron.txt) |
| 12 | 로그 10MB/10개 유지 | logrotate가 10MB에서 회전, 13회 회전 후 10개 | ☑ 정상 | [2.9](#29-로그-기록과-용량-관리) | [08_rotation.txt](docs/evidence/08_rotation.txt) |
| 13 | cron 매분 자동 실행 | 130초 동안 2줄 증가 | ☑ 정상 | [2.10](#210-cron-자동-실행) | [07_cron.txt](docs/evidence/07_cron.txt) |
| B1 | 보너스 1: 요약 리포트 | 손계산과 일치, 구간 지정 동작 | ☑ 정상 | [3.1](#31-reportsh--요약-리포트) | [09_report.txt](docs/evidence/09_report.txt) |
| B2 | 보너스 2: 로그 보존 정책 | 7일·30일 경계, 예외 처리 확인 | ☑ 정상 | [3.2](#32-log_retentionsh--로그-보존-정책) | [10_retention.txt](docs/evidence/10_retention.txt) |

증거 파일은 다음과 같이 얻었다.

- **01~11번(08번 제외):** 2026-12-12에 같은 설정을 스크립트로 적용한 컨테이너
- **[08_rotation.txt](docs/evidence/08_rotation.txt):** 2026-12-14에 logrotate로 바꾼 뒤 다시 확인한 기록
- **[12_restart.txt](docs/evidence/12_restart.txt):** 2026-12-14에 컨테이너를 재시작한 뒤 `start.sh`로 복구한 기록
- **[13_manual_steps.txt](docs/evidence/13_manual_steps.txt):** 2026-12-14에 설정 전 상태로 시작한 시험용 컨테이너(`b4-practice`)에서 2절과 3절의 명령을 차례로 실행한 기록
- **[14_review.txt](docs/evidence/14_review.txt):** 2026-12-14에 시험용 컨테이너에서 명령 비교, 리슨 실패, nginx 전환, 로그 급증 대응을 확인한 기록
- **[15_checks.txt](docs/evidence/15_checks.txt):** 2026-12-14에 시험용 컨테이너에서 SSH, 부트 성공과 실패, 관제 사례, 권한, cron, 자동 회전을 항목별로 확인한 기록

## 5. 자동화 스크립트 소스코드

| 파일 | 구분 | 실행 시점 |
|---|---|---|
| [bin/monitor.sh](bin/monitor.sh) | **필수 제출물** | cron이 매분 |
| [bin/report.sh](bin/report.sh) | 보너스 1 | 수동, `monitor.sh` 끝부분 |
| [bin/log_retention.sh](bin/log_retention.sh) | 보너스 2 | cron이 매일 03:10 |

전체 코드는 위 파일에 있고, 줄마다 주석으로 설명했다. 여기에는 `monitor.sh`가 요구사항을 어떻게 구현했는지, 명령을 왜 골랐는지(5.1), 웹 서버로 바꿀 때(5.2)와 로그가 급증할 때(5.3)의 대응을 정리한다.

| 구분 | 방법 | 이상 시 |
|---|---|---|
| 프로세스 | `pgrep -x`로 이름을 정확히 비교 | `exit 1` |
| 포트 | `ss`로 15034/tcp LISTEN 확인 | `exit 1` |
| 방화벽 | `ufw status` | `[WARNING]`, 계속 진행 |
| CPU | `/proc/stat`을 1초 간격으로 두 번 읽은 차이 | 20% 초과 시 `[WARNING]` |
| 메모리 | `(MemTotal - MemAvailable) / MemTotal` | 10% 초과 시 `[WARNING]` |
| 디스크 | `df -P /` | 80% 초과 시 `[WARNING]` |

실행 순서는 **프로세스 → 포트 → 방화벽 → 자원 수집 → 경고 → 로그 기록 → 통계 출력**이다. 앞의 두 항목은 서비스가 중단된 상태이므로 즉시 종료하고, 나머지는 서비스는 되지만 위험한 상태이므로 경고만 한다.

| 명령 | 뜻 |
|---|---|
| `pgrep -n -x agent-app-linux` | 이름으로 프로세스 번호(PID)를 찾는다. `-x`는 이름이 정확히 같은 것만, `-n`은 가장 나중에 시작된 것만. 커널이 이름을 15자까지만 저장하므로 앞 15자로 비교한다. 앱은 부모와 자식 두 개로 뜨며 실제 서비스는 나중에 생긴 자식이다 |
| `ss -H -ltn "sport = :15034"` | 15034번에서 대기 중인 TCP 소켓만 출력한다. `-H`는 제목 줄 제거. 결과가 비어 있으면 포트가 닫힌 것이다 |
| `sudo -n /usr/sbin/ufw status` | 방화벽 상태 조회. `-n`은 비밀번호가 필요하면 묻지 않고 실패해 cron에서 멈추지 않게 한다 |
| `df -P /` | 루트 파티션(`/`) 사용량. `-P`는 항목이 길어도 한 줄로 출력해 값을 안정적으로 잘라낼 수 있게 한다 |

각 값은 다음 원천에서 읽는다.

| 값 | 원천 | 읽는 부분 | 계산 |
|---|---|---|---|
| CPU | `/proc/stat` | `cpu` 줄의 2~9번째 칸(누적 시간), 유휴는 5·6번째 칸 | (전체 증가량 - 유휴 증가량) / 전체 증가량 × 100 |
| MEM | `/proc/meminfo` | `MemTotal`, `MemAvailable` 줄의 2번째 칸 | (전체 - 사용 가능) / 전체 × 100 |
| DISK | `df -P /` | 2번째 줄의 5번째 칸 | `%` 글자만 지운다 |

`top`이나 `free`의 화면을 자르지 않고 `/proc`을 직접 읽는 이유는, 화면 형식은 버전에 따라 달라질 수 있지만 `/proc`의 형식은 일정하기 때문이다.

CPU를 두 번 읽는 이유는 `/proc/stat`이 부팅 이후의 누적값이기 때문이다. 1초 사이에 늘어난 양을 비교해야 현재 사용률이 나온다. 메모리는 필요하면 바로 비울 수 있는 캐시를 사용량에서 빼기 위해 `MemAvailable`을 기준으로 계산한다.

로그는 `>>`로 파일 끝에 추가만 한다. 용량 관리는 `monitor.sh`가 아니라 logrotate가 맡는다(2.9).

회전을 스크립트에 직접 구현하지 않고 logrotate를 쓴 이유는 다음과 같다.

| | logrotate | 스크립트에 직접 구현 |
|---|---|---|
| 검증 | 대부분의 리눅스 서버가 쓰는 표준 도구 | 오류 처리까지 직접 만들고 시험해야 한다 |
| 설정 변경 | 설정 파일의 숫자만 바꾼다 | 코드를 고쳐야 한다 |
| 다른 로그에 적용 | 설정 블록을 추가한다. `agent_app.log`도 이렇게 처리했다 | 로그마다 코드가 필요하다 |
| 역할 | 관제와 용량 관리가 분리된다 | 관제 스크립트가 두 가지 일을 한다 |
| 단점 | cron 주기 사이에는 한도를 조금 넘을 수 있다 | 쓸 때마다 확인할 수 있다 |

### 5.1 명령을 선택한 이유

**프로세스: `ps` 대신 `pgrep`.** `ps`는 실행 중인 프로세스의 **목록을 보여 주는** 명령이고, `pgrep`은 이름으로 **PID를 찾는** 명령이다. `ps`로 앱을 찾으려면 `grep`으로 걸러야 하는데, 그러면 앱이 아닌 것까지 나온다.

```text
$ ps -ef | grep agent-app                       (긴 줄은 줄임)
root         282       1  runuser -l agent-admin -c ... agent-app-linux-x86
agent-a+     283     282  /home/agent-admin/agent-app/agent-app-linux-x86
agent-a+     285     283  /home/agent-admin/agent-app/agent-app-linux-x86
root         292     286  bash -c ps -ef | grep agent-app
root         294     292  grep agent-app

$ pgrep -n -x agent-app-linux
285
```

앱은 283, 285번뿐인데 `ps | grep`은 실행 도구와 `grep` 자신까지 5줄을 보여 준다. 앱이 죽어도 `grep` 줄이 남아 **정상으로 잘못 판단**할 수 있다. `pgrep -x`는 이름이 정확히 같은 것만 찾고, 없으면 종료 코드 1을 돌려주어 스크립트에서 바로 판단할 수 있다. `ps`는 실행 계정이나 부모 프로세스를 사람이 자세히 볼 때 쓴다(2.6).

**포트: `netstat` 대신 `ss`.** 둘 다 열린 포트와 연결을 보여 주고 `-tuln` 옵션의 뜻도 같다.

| | `ss` | `netstat` |
|---|---|---|
| 패키지 | `iproute2`. 최신 배포판의 표준 | `net-tools`. 오래되어 기본 설치에서 빠지는 추세. 이 컨테이너에도 없다 |
| 정보를 얻는 방법 | 커널에 직접 요청(netlink) | `/proc/net` 파일을 읽어 해석 |
| 연결이 많을 때 | 빠르다 | 느려진다 |
| 포트 거르기 | `"sport = :15034"`로 정확히 지정 | `grep`이 필요하다. `:80`으로 찾으면 `:8080`도 나온다 |

| 점검 | 선택한 명령 | 다른 방법 | 선택한 이유 |
|---|---|---|---|
| 프로세스 | `pgrep -n -x` | `ps -ef \| grep` | 자기 자신을 찾지 않고 종료 코드로 판단할 수 있다 |
| 포트 | `ss -H -ltn` | `netstat -tln`, `lsof -i` | 기본 도구이고 빠르며 포트를 정확히 지정한다 |
| CPU | `/proc/stat` | `top -bn1` | 화면 형식에 영향받지 않는다 |
| 메모리 | `/proc/meminfo` | `free` | 캐시를 뺀 실제 여유량을 바로 얻는다 |
| 디스크 | `df -P` | `du` | `df`는 파티션 전체 사용률, `du`는 폴더별 크기다. 여유 공간 점검에는 `df`가 맞다 |

### 5.2 웹 서버를 관제하도록 바꿀 때

점검 대상을 변수로 빼 두어 **코드를 고치지 않고** 환경 변수만 바꾸면 된다. nginx로 바꾼다면 다음 항목을 확인한다.

| 바꿀 항목 | 지금 | nginx 예시 | 바꾸는 곳 |
|---|---|---|---|
| 프로세스 이름 | `agent-app-linux-x86` | `nginx` | `APP_NAME` |
| 포트 | 15034 | 80 또는 443 | `AGENT_PORT` |
| 관제 로그 폴더 | `/var/log/agent-app` | `/var/log/web-monitor` | `AGENT_LOG_DIR`, 폴더 생성과 권한(2.4) |
| CPU 임계값 | 20% | 70%(예시) | `CPU_LIMIT` |
| 메모리 임계값 | 10% | 80%(예시) | `MEM_LIMIT` |
| 디스크 임계값 | 80% | 80%. 접속 로그가 많으면 더 낮게 | `DISK_LIMIT` |
| 방화벽 | 15034/tcp | 80/tcp, 443/tcp | `ufw allow` (2.2) |
| 자동 실행 | crontab의 변수 | 위 변수를 추가 | crontab (2.10) |

적용은 다음 순서로 한다.

1. **웹 서버 확인:** `pgrep -x nginx`, `ss -tln`으로 프로세스 이름과 포트를 확인한다.
2. **방화벽:** `ufw allow 80/tcp`, `ufw allow 443/tcp`
3. **로그 폴더:** `/var/log/web-monitor`를 만들고 `agent-admin`이 쓸 수 있게 한다(2.4).
4. **수동 실행:** 아래 명령처럼 변수를 바꿔 실행하고 `exit=0`인지 본다.
5. **임계값:** 며칠 동안 수집한 값으로 정한다.
6. **자동 실행:** crontab에 변수를 적고 등록한다(2.10).
7. **로그 회전:** logrotate 설정에 새 로그 경로를 추가한다(2.9).

실제로 nginx를 설치해 4번을 확인했다.

```bash
su - agent-admin -c 'APP_NAME=nginx AGENT_PORT=80 AGENT_LOG_DIR=/var/log/web-monitor CPU_LIMIT=70 MEM_LIMIT=80 $AGENT_HOME/bin/monitor.sh; echo exit=$?'
```

```text
Checking process 'nginx'... [OK] (PID: 734)
Checking port 80... [OK]
...
[INFO] Log appended: /var/log/web-monitor/monitor.log
exit=0
```

nginx를 끄면 `process 'nginx' is not running`과 함께 `exit=1`로 끝난다. 증거: [14_review.txt](docs/evidence/14_review.txt)

변수만으로 해결되지 않는 점도 있다.

- **임계값은 측정해서 정한다.** 위의 70%, 80%는 예시다. 평소 값을 `report.sh`로 며칠 확인하고, 평소 최댓값보다 조금 높게 잡아야 잦은 거짓 경고를 막는다.
- **포트는 한 번에 하나만 점검한다.** 80과 443을 모두 보려면 로그 폴더를 나눠 두 번 실행하거나 스크립트를 고쳐야 한다.
- **포트가 열려 있어도 오류 페이지를 줄 수 있다.** 웹 서버는 `curl -fsS http://127.0.0.1/`처럼 실제 응답까지 확인하는 점검을 추가하는 것이 좋다.
- **PID가 바뀌어도 장애가 아닐 수 있다.** 가장 나중에 생긴 작업 프로세스를 기록하므로, nginx 설정을 다시 읽으면(reload) PID가 바뀐다.
- **웹 서버 자체의 로그는 별도로 관리한다.** 접속 로그(`/var/log/nginx/access.log`)는 이 구성의 회전 대상이 아니다. Ubuntu의 nginx 패키지가 설치하는 별도의 logrotate 설정으로 관리한다.

### 5.3 로그가 급증할 때의 대응

로그가 디스크를 채우면 앱이 파일을 쓰지 못해 서비스가 중단될 수 있다. 시점에 따라 할 일이 다르다.

| 시점 | 목표 | 할 일 |
|---|---|---|
| **단기**(지금 바로) | 공간 확보 | 원인 파일을 찾고, 보관된 로그를 지우고, 쓰는 중인 로그는 비운다 |
| **중기**(며칠 안) | 재발 방지 | 로그가 늘어난 원인을 고치고 회전·압축·보존 정책을 조정한다 |
| **상시**(계속) | 조기 발견 | 디스크 사용률과 로그 크기를 점검해 가득 차기 전에 알아챈다 |

| 대응 | 자동화 | 실행 기준 |
|---|---|---|
| 디스크 사용률 기록 | 자동(`monitor.sh`) | 매분 |
| 80% 초과 경고 | 일부만 자동. 화면에만 출력되고 알림은 없다 | 실행할 때마다 |
| 크기 기준 회전과 오래된 파일 삭제 | 자동(logrotate) | 5분마다, 10MB 이상, 10개 초과 |
| 압축과 보관 파일 삭제 | 자동(`log_retention.sh`) | 매일 03:10, 7일과 30일 |
| 급증 원인 파악, 쓰는 중인 로그 비우기 | **수동** | 80%를 넘었거나 급격히 오를 때 |

로그를 비우는 작업을 자동화하지 않은 이유는, 급증한 로그가 장애 원인을 찾을 단서일 수 있어 사람이 확인하고 지워야 하기 때문이다.

**단기 – 공간 확보**

```bash
df -h /var/log/agent-app                  # 1. 디스크가 얼마나 찼는지
du -sh /var/log/* | sort -h | tail -n 5   # 2. 어느 폴더가 큰지
ls -lS /var/log/agent-app                 # 3. 어느 파일이 큰지(큰 순서)
ls /var/log/agent-app/monitor.[0-9]*.log  # 4. 지워도 되는 회전된 로그 확인
```

| 대상 | 방법 | 이유 |
|---|---|---|
| 회전된 로그, 오래된 `*.gz` | `rm` | 아무도 쓰고 있지 않아 바로 공간이 생긴다. 분석에 필요하면 먼저 다른 곳에 복사한다 |
| 쓰는 중인 로그 | `truncate -s 0 파일` | 파일은 두고 내용만 비운다. 앱을 재시작하지 않아도 이어서 기록된다 |

쓰는 중인 로그를 `rm`으로 지우면 안 된다. 이름만 사라지고, 앱이 파일을 닫을 때까지 **공간이 돌아오지 않는다.** 50MB 파일로 확인한 결과다.

```text
$ rm /tmp/big.log; ls /tmp/big.log
ls: cannot access '/tmp/big.log': No such file or directory
삭제 후에도 열려 있는 크기: 52428800 bytes
```

반면 실행 중인 앱의 로그를 `truncate -s 0`으로 비우면 0바이트가 되고, 15초 뒤 새 기록이 정상적으로 이어졌다. 증거: [14_review.txt](docs/evidence/14_review.txt)

**중기 – 재발 방지**

| 할 일 | 이 프로젝트에서 |
|---|---|
| 원인 제거 | 같은 오류가 반복되면 그 오류를 고치고, 필요 이상으로 자세한 로그는 줄인다 |
| 크기 기준 회전 | `monitor.log`는 10MB × 10개로 최대 약 100MB다. 더 줄이려면 logrotate 설정의 `size`와 `rotate`를 낮춘다 |
| 시간 기준 보존 | `log_retention.sh`의 7일 압축, 30일 삭제(3.2). 더 빨리 쌓이면 기간을 줄인다 |
| 회전 주기 | 5분마다 확인한다. 5분 안에 디스크를 채울 만큼 빠르게 늘면 주기를 1분으로 줄인다 |
| 저장 공간 분리 | 로그를 별도 파티션에 두면 가득 차도 시스템 전체에는 영향이 없다 |

**상시 – 모니터링**

- `monitor.sh`가 매분 디스크 사용률을 `monitor.log`에 남기고, 80%를 넘으면 `[WARNING]`을 출력한다.
- cron은 화면 출력을 버리므로(`>/dev/null`) `[WARNING]` 문구는 남지 않는다. 대신 기록된 수치로 80%를 넘은 시각을 찾는다.

```bash
awk -F'DISK_USED:' '{sub(/%/,"",$2); if ($2+0 > 80) print}' /var/log/agent-app/monitor.log
```

- `report.sh`의 `[Disk]` 최댓값으로 늘어나는 추세를 본다.
- 실제 운영이라면 80%를 넘을 때 메일이나 메신저로 알리는 기능을 추가한다. 이 과제에는 구현하지 않았다.

## 6. Docker 구성

### 폴더 구조

```text
.
├── README.md             이 문서(요구사항 수행 내역서)
├── Dockerfile            이미지를 만드는 방법
├── docker-compose.yml    컨테이너를 실행하는 설정
├── .dockerignore         이미지에 넣지 않을 파일 목록
├── .gitignore            저장소에 올리지 않을 파일 목록
├── app/
│   └── agent-app-linux-x86    과제에서 제공한 앱
├── bin/                  서버에서 운영에 쓰는 스크립트
│   ├── monitor.sh             관제(필수 제출물)
│   ├── report.sh              요약 리포트(보너스 1)
│   └── log_retention.sh       로그 보존 정책(보너스 2)
├── server/               2절의 명령을 모아 둔 스크립트(선택, 1.3)
│   ├── start.sh               아래 4개를 순서대로 호출
│   ├── 1_config.sh            계정, 권한, 환경 변수, 방화벽 설정
│   ├── 2_cron.sh              logrotate 설정, crontab 등록, cron 실행
│   ├── 3_sshd.sh              SSH 설정, sshd 실행
│   ├── 4_app.sh               앱 실행
│   └── logrotate-agent-app.conf   로그 회전 설정(10MB, 10개)
└── docs/
    ├── 예상질문_답변.md          예상 질문과 답변
    └── evidence/              실행 결과 원본(4절)
```

이 중 `app/`, `bin/`, `server/`만 이미지에 복사되어 컨테이너 안에서 쓰인다. `docs/`는 호스트에서만 쓴다.

### 컨테이너 안의 주요 경로

2절을 마치면 컨테이너 안에 다음 경로가 있다. `/opt/agent-src/`는 처음부터 있고, 나머지는 설정하면서 만들어진다.

| 경로 | 내용 |
|---|---|
| `/opt/agent-src/` | 이미지에 복사된 원본(`app/`, `bin/`, `server/`). 이유는 아래 설명 참고 |
| `/home/agent-admin/agent-app/` | `$AGENT_HOME`. 앱 실행 파일과 아래 세 폴더 |
| `$AGENT_HOME/bin/` | 설치된 운영 스크립트 |
| `$AGENT_HOME/upload_files/` | 세 계정이 함께 쓰는 공유 폴더 |
| `$AGENT_HOME/api_keys/` | 키 파일 `t_secret.key`와 이를 가리키는 링크 `secret.key` |
| `/var/log/agent-app/` | `monitor.log`(관제 기록), `monitor_error.log`(실패 사유), `agent_app.log`(앱 자체 로그) |
| `/var/log/monitor/agent-app/archive/` | 압축해 보관하는 오래된 로그 |

### 원본을 /opt/agent-src/에 두는 이유

파일은 두 단계로 옮겨진다.

```text
[빌드할 때]  프로젝트의 app/, bin/, server/  →  /opt/agent-src/    (Dockerfile의 COPY)
[설정할 때]  /opt/agent-src/의 app/, bin/    →  $AGENT_HOME/       (2.6, 2.7의 install)
```

`$AGENT_HOME`에 바로 복사하지 않는 이유는 다음과 같다.

1. **빌드할 때는 계정이 없다.** `monitor.sh`는 소유자가 `agent-dev`, 그룹이 `agent-core`여야 하는데, 이 계정과 그룹은 컨테이너 안에서 만든다(2.3).
2. **설정 과정을 직접 해 볼 수 있다.** 이미지에는 재료만 두고, 설치와 권한 지정은 명령으로 한다.
3. **원본이 남는다.** 설치한 스크립트를 잘못 고치거나 지워도 2.7의 `install`로 다시 설치하면 된다.

`/opt`는 리눅스에서 기본 패키지가 아닌, 따로 추가한 소프트웨어를 두는 곳이다. `agent-src`는 agent의 source(원본)라는 뜻으로 붙인 이름이며, 과제가 정한 경로는 아니다.

**주의:** 프로젝트의 `bin/`을 고쳤다면 `docker-compose up -d --build`로 다시 빌드해야 반영된다. 컨테이너가 새로 만들어지므로 2절의 설정도 다시 해야 한다.

### 빌드와 실행

```bash
docker-compose up -d --build
```

`docker-compose.yml`이 있는 프로젝트 최상위 폴더에서 실행한다. 컨테이너 실행에 필요한 설정이 이 파일에 모여 있어 명령이 짧다.

| 부분 | 뜻 |
|---|---|
| `docker-compose` | 현재 폴더의 `docker-compose.yml`을 읽어 그 안에 정의된 서비스를 관리한다 |
| `up` | 네트워크, 볼륨, 컨테이너를 만들고 시작한다. 이미 있으면 바뀐 것만 다시 만든다 |
| `-d` | detached. 백그라운드로 실행하고 터미널을 돌려준다. 없으면 로그가 화면에 계속 나오고 Ctrl+C를 누르면 컨테이너도 멈춘다 |
| `--build` | 시작하기 전에 이미지를 다시 빌드한다. 없으면 기존 이미지를 그대로 써서 `bin/`이나 `server/`의 수정이 반영되지 않는다 |

이 한 줄로 다음이 차례대로 일어난다.

1. **설정 읽기:** `docker-compose.yml`의 `build: .`에 따라 현재 폴더의 `Dockerfile`로 빌드한다.
2. **이미지 빌드:** `ubuntu:22.04`에 sshd, ufw, cron 등을 설치하고 `app/`, `bin/`, `server/`를 이미지 안 `/opt/agent-src/`로 복사한다.
3. **컨테이너 생성:** 포트, 볼륨, 권한을 적용해 `agent-server`를 만든다.
4. **대기:** `sleep infinity`만 실행된다. 컨테이너는 주 프로세스가 끝나면 함께 종료되므로, 끝나지 않는 명령으로 유지한다.

계정, 권한, 방화벽은 이미지에 넣지 않고 컨테이너 안에서 설정한다. 방화벽 규칙은 실행 중인 컨테이너의 네트워크에 속하고, POSIX ACL은 이미지 레이어에서 보존이 보장되지 않기 때문이다.

`docker-compose.yml`의 주요 설정은 다음과 같다.

| 설정 | 뜻 |
|---|---|
| `platform: linux/amd64` | 제공 앱이 x86-64용이므로 CPU 종류를 고정한다 |
| `container_name: agent-server` | `docker exec`, `docker logs`에서 쓸 이름 |
| `init: true` | 작은 init 프로세스를 1번으로 두어, 부모가 먼저 끝난 프로세스가 좀비로 남지 않게 한다 |
| `cap_add: [NET_ADMIN]` | 컨테이너 안에서 방화벽 규칙을 바꿀 권한. 모든 권한을 주는 `privileged` 대신 이것만 준다 |
| `ports: 127.0.0.1:20022:20022` | `호스트 주소:호스트 포트:컨테이너 포트`. 이 Mac에서만 접속할 수 있다 |
| `volumes: agent-log:/var/log/agent-app` | 로그를 컨테이너 밖 Docker 볼륨에 저장해 컨테이너를 다시 만들어도 남긴다 |
| `logging: max-size, max-file` | `docker logs`에 쌓이는 출력을 10MB 파일 3개로 제한한다 |

### 상태 확인과 종료

```bash
docker-compose ps
docker logs agent-server
docker restart agent-server
docker-compose down
```

| 명령 | 하는 일 |
|---|---|
| `docker-compose ps` | 이 프로젝트의 컨테이너 상태와 공개된 포트를 보여 준다. `Up`이면 실행 중이다 |
| `docker logs agent-server` | 컨테이너가 화면에 출력한 내용을 보여 준다. `start.sh`로 실행한 앱의 Boot Sequence를 여기서 확인한다. 2.6처럼 직접 실행했다면 `/tmp/app.log`를 본다. `-f`를 붙이면 새 출력을 계속 따라간다 |
| `docker restart agent-server` | 같은 컨테이너를 멈췄다 다시 시작한다. 방화벽, cron, 앱, sshd는 자동으로 켜지지 않으므로 1.3의 명령으로 복구한다 |
| `docker-compose down` | 컨테이너와 네트워크를 삭제한다. 볼륨은 남아 로그가 유지된다. `-v`를 붙이면 **로그 볼륨까지 삭제**되어 되돌릴 수 없다 |

### 컨테이너 안에서 자주 쓰는 명령

```bash
docker exec -it agent-server su - agent-admin
```

| 부분 | 뜻 |
|---|---|
| `docker exec` | 이미 실행 중인 컨테이너 안에서 명령을 하나 더 실행한다 |
| `-it` | `-i`는 키보드 입력을 전달하고 `-t`는 터미널 화면을 연결한다. 함께 써야 대화형 셸을 쓸 수 있다 |
| `su - agent-admin` | `agent-admin`으로 전환한다. `-`가 있어야 로그인 셸이 되어 `/etc/profile.d/`의 `AGENT_*` 환경 변수가 적용된다 |

들어간 뒤에는 다음 명령을 쓴다. 나올 때는 `exit`를 입력한다.

| 명령 | 하는 일 |
|---|---|
| `$AGENT_HOME/bin/monitor.sh` | 지금 상태를 점검해 화면에 보여 주고 `monitor.log`에 한 줄 추가한다 |
| `echo $?` | 직전 명령의 종료 코드를 보여 준다. `0`은 정상, `1`은 실패다 |
| `tail -f $AGENT_LOG_DIR/monitor.log` | 로그의 마지막 10줄을 보여 주고, `-f`(follow)로 새로 추가되는 줄을 계속 출력한다. Ctrl+C로 끝낸다 |
| `$AGENT_HOME/bin/report.sh` | 쌓인 로그의 평균, 최대, 최소를 보여 준다 |

## 7. 문제 해결 기록

| 증상 | 원인 | 조치 |
|---|---|---|
| 문서대로 설정해도 앱 부팅 실패 | 바이너리가 요구하는 키 경로·파일명이 다름 | 1.4 참고 |
| 앱에 SIGINT를 보내도 종료되지 않음 | 셸이 백그라운드(`&`) 작업에 SIGINT 무시를 상속시킴(`/proc/PID/status`의 `SigIgn`으로 확인) | `env --default-signal=INT,QUIT`로 실행 |
| 방화벽이 허용하는데도 외부에서 15034 접속이 세 번째부터 시간 초과 | 앱이 대기 중인 접속을 처리하지 않아 대기열(크기 1)이 가득 참. `ss -ltn`의 `Recv-Q`가 2로 남는 것으로 확인 | 앱 재시작(2.2) |

`env --default-signal=INT,QUIT 명령`은 지정한 신호의 처리 방식을 기본값으로 되돌린 뒤 명령을 실행한다. SIGINT는 터미널에서 Ctrl+C를 누를 때 보내지는 신호다.

## 8. 알려진 한계

- logrotate는 5분마다 확인하므로 그사이에는 10MB를 넘을 수 있다. `agent_app.log`는 `copytruncate` 방식이라 회전하는 순간의 줄이 유실될 수 있다(2.9).
- `monitor.sh`는 포트가 LISTEN인지만 확인하므로, 앱의 접속 대기열이 가득 차 새로 접속할 수 없어도 `[OK]`로 나온다(7절).
- 컨테이너를 지워도 로그는 Docker 볼륨에 남는다. 로그까지 지우려면 `docker-compose down -v`를 쓴다.
- 앱이 죽어도 자동으로 다시 띄우지 않는다. monitor.sh의 역할은 감지와 기록까지이며, 복구하려면 2.6의 실행 명령이나 1.3의 `4_app.sh`를 실행한다.
- cron으로 실행할 때는 `[WARNING]` 문구가 저장되지 않고 알림도 가지 않는다. 수치는 `monitor.log`에 남는다(5.3).
- 컨테이너를 재시작해도 방화벽, cron, 앱, sshd는 자동으로 켜지지 않는다(1.3).
