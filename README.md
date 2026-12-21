# B4-1 요구사항 수행 내역서

제공 앱 `agent-app-linux-x86`을 Docker 컨테이너(Ubuntu 22.04)에서 실행하고, 보안·권한·관제·로그 관리를 구성한 기록이다.

| 최종 결과물 | 위치 |
|---|---|
| **1. 수행 내역서** – 수행 내역 | 이 문서 [2절](#2-수행-내역), 보너스는 [3절](#3-보너스-과제) |
| **1. 수행 내역서** – 필수 증거자료 체크리스트 | 이 문서 [4절](#4-필수-증거자료-체크리스트) |
| **2. 자동화 스크립트 소스코드** | [bin/monitor.sh](bin/monitor.sh), 설명은 [5절](#5-자동화-스크립트-소스코드) |

monitor.sh의 요구사항을 직접 확인하는 순서는 [9절](#9-monitorsh-요구사항-확인-방법)에 모았다. 보너스 스크립트는 [bin/report.sh](bin/report.sh)와 [bin/log_retention.sh](bin/log_retention.sh)이고, 참고 자료로 [과제 목표별 예상 질문과 답변](docs/예상질문_답변.md)이 있다.

## 1. 따라 하기 전에

### 1.1 이 문서를 읽는 방법

처음에는 **요구사항과 판정만 보이고**, 과정은 의미별로 접어 두었다. ▶를 누르면 펼쳐지고 다시 누르면 접힌다.

| 표시 | 들어 있는 내용 |
|---|---|
| ▶ 📂 설정 방법 | 입력한 명령 |
| ▶ 📂 확인 방법과 결과 | 확인 명령과 실제 출력 |
| ▶ 📂 참고 | 요구사항은 아니지만 이해를 돕는 설명 |
| ▶ … 상세 설명 | 위의 구획 안에서 명령을 하나씩 풀이한 것 |

직접 따라 할 때는 **설정 방법**, **확인 방법과 결과**를 차례로 펼쳐서 실행한다. 빠르게 검토할 때는 [4절 체크리스트](#4-필수-증거자료-체크리스트)에서 전체 결과를 먼저 보고 필요한 항목만 펼치면 된다.

2절과 3절의 모든 항목은 같은 형식이다.

| 구분 | 내용 |
|---|---|
| **요구사항** | 과제가 요구한 내용 |
| **설정 명령** | 실제로 입력하는 명령. 명령의 뜻과 동작은 아래의 **▶ … 상세 설명**을 누르면 펼쳐진다 |
| **확인 명령** | 설정이 적용됐는지 확인하는 명령 |
| **결과** | 실제로 나온 출력 |
| **판정** | 출력의 어느 부분이 요구사항을 만족하는지 |

명령이 여러 개면 결과에 `$ 명령`을 함께 적어 어느 명령의 출력인지 구분했다. `$`는 "여기서 명령을 입력했다"는 표시이므로 입력하지 않는다. 명령은 하나씩 실행하면 결과를 확인하기 쉽다.

출력은 따로 표시한 것을 빼고 모두 2026-12-15에 설정 전 상태의 컨테이너에서 명령을 차례로 실행해 얻었다. 명령과 출력 원본은 [13_manual_steps.txt](docs/evidence/13_manual_steps.txt)에 있다. 시각, 프로세스 번호(PID), CPU·메모리 값은 실행할 때마다 다르다.

### 1.2 컨테이너 준비

저장소를 받아 이미지를 빌드하고 컨테이너를 시작한 뒤, root로 들어간다. Windows에서 받을 때 줄 끝이 결과에 영향을 주는 이유는 1.6에 정리했다.

<details>
<summary><b>📂 저장소를 받아 컨테이너에 들어가기</b></summary>

```bash
git clone https://github.com/aha645/B4-1.git
cd B4-1
docker-compose up -d --build
docker exec -it agent-server bash
```

<details>
<summary><b>저장소 받기 상세 설명</b> (눌러서 펼치기)</summary>

**`git clone https://github.com/aha645/B4-1.git`**

1. 구성 요소별 상세 분석
   - `git`: 파일의 변경 이력을 관리하는 도구다
   - `clone` (복제): 원격 저장소를 이력까지 통째로 내려받는다
   - `https://github.com/aha645/B4-1.git`: 내려받을 저장소의 주소다
2. 전체 동작
   - GitHub에 접속해 저장소를 내려받고, 현재 폴더 아래에 B4-1 폴더를 만든다.

**`cd B4-1`**

1. 구성 요소별 상세 분석
   - `cd` (Change Directory): 작업할 폴더를 바꾼다
   - `B4-1`: 이동할 폴더다
2. 전체 동작
   - 셸의 현재 위치를 B4-1로 옮긴다. 다음 명령이 이 폴더의 `docker-compose.yml`을 읽으므로 먼저 이동한다.

</details>

<details>
<summary><b>컨테이너 시작과 접속 상세 설명</b> (눌러서 펼치기)</summary>

**`docker-compose up -d --build`**

1. 구성 요소별 상세 분석
   - `docker-compose`: `docker-compose.yml`에 적은 대로 컨테이너를 관리한다
   - `up`: 네트워크, 볼륨, 컨테이너를 만들고 시작한다
   - `-d` (--detach): 백그라운드로 실행하고 터미널을 돌려준다
   - `--build`: 시작하기 전에 이미지를 다시 만든다
2. 전체 동작
   - `Dockerfile`로 이미지를 만든 뒤 그 이미지로 `agent-server` 컨테이너를 시작한다. 컨테이너는 설정 전 상태로 대기한다.

**`docker exec -it agent-server bash`**

1. 구성 요소별 상세 분석
   - `docker exec` (Execute): 이미 실행 중인 컨테이너 안에서 명령을 실행한다
   - `-i` (--interactive): 키보드 입력을 컨테이너로 전달한다
   - `-t` (--tty): 터미널 화면을 연결한다
   - `agent-server`: 대상 컨테이너의 이름이다
   - `bash` (Bourne Again Shell): 실행할 프로그램, 즉 명령을 입력받는 셸이다
2. 전체 동작
   - 컨테이너 안에 bash를 하나 띄우고 내 터미널과 연결한다. 사용자를 지정하지 않았으므로 root로 들어간다.

</details>

`docker` 명령을 찾지 못하면 OrbStack에서는 `export PATH=$PATH:/Applications/OrbStack.app/Contents/MacOS/xbin`을 먼저 실행한다.

</details>

<details>
<summary><b>📂 설정 전 상태인지 확인하기</b></summary>

컨테이너는 **설정 전 상태**로 시작한다. 이미지에는 필요한 프로그램과 원본 파일(`/opt/agent-src/`)만 들어 있고, 시작할 때 `sleep infinity`로 대기만 한다. 다음 명령으로 확인한다.

```bash
id agent-admin
ufw status
ls /etc/ssh/sshd_config.d/ /home
ps -eo user,pid,args
```

<details>
<summary><b>계정과 방화벽 확인 상세 설명</b> (눌러서 펼치기)</summary>

**`id agent-admin`**

1. 구성 요소별 상세 분석
   - `id` (Identity): 계정의 번호와 소속 그룹을 보여 준다
   - `agent-admin`: 확인할 계정이다. 생략하면 현재 계정을 보여 준다
2. 전체 동작
   - 계정 목록에서 `agent-admin`을 찾아 출력한다. 없으면 `no such user`가 나온다.

**`ufw status`**

1. 구성 요소별 상세 분석
   - `ufw` (Uncomplicated Firewall): "복잡하지 않은 방화벽"이라는 뜻의 방화벽 설정 도구다
   - `status`: 현재 상태와 규칙을 보여 준다
2. 전체 동작
   - 방화벽이 켜져 있는지 확인한다. 설정은 바꾸지 않는다.

</details>

<details>
<summary><b>폴더와 프로세스 확인 상세 설명</b> (눌러서 펼치기)</summary>

**`ls /etc/ssh/sshd_config.d/ /home`**

1. 구성 요소별 상세 분석
   - `ls` (List): 파일 목록을 보여 준다
   - `/etc/ssh/sshd_config.d/`: SSH 서버의 추가 설정을 모아 두는 폴더다
   - `/home`: 모든 계정의 홈 폴더가 모여 있는 곳이다. `agent-admin`의 홈 폴더는 그 안의 `/home/agent-admin`이다
2. 전체 동작
   - 두 폴더의 내용을 차례로 보여 준다. 비어 있으면 폴더 이름만 나온다.

**`ps -eo user,pid,args`**

1. 구성 요소별 상세 분석
   - `ps` (Process Status): 실행 중인 프로세스를 보여 준다
   - `-e` (Every): 모든 프로세스를 본다
   - `-o` (Output): 보여 줄 항목을 고른다
     - `user`: 실행한 계정
     - `pid`: Process ID. 프로세스 번호
     - `args`: Arguments. 실행한 명령 전체
2. 전체 동작
   - 컨테이너에서 실행 중인 모든 프로그램을 보여 준다.

</details>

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
root           7 bash
root          17 ps -eo user,pid,args
```

| 명령 | 결과의 뜻 |
|---|---|
| `id agent-admin` | 계정이 아직 없다 |
| `ufw status` | 방화벽이 꺼져 있다 |
| `ls /etc/ssh/sshd_config.d/ /home` | 두 폴더가 모두 비어 있다. SSH 설정 파일도, 계정의 홈 폴더도 없다 |
| `ps -eo user,pid,args` | `sleep`으로 대기만 하고 있다. cron, 앱, sshd는 없다. 직접 들어가서 실행하면 지금 쓰는 `bash`도 함께 보인다 |

`docker-init`은 `docker-compose.yml`의 `init: true`로 Docker가 실행한 것이다.

</details>

<details>
<summary><b>📂 작업 준비: umask와 AGENT_HOME 설정 (2절을 시작하기 전에 반드시 실행)</b></summary>

들어간 뒤 **가장 먼저** 다음을 실행하고, 같은 터미널에서 2.1부터 순서대로 진행한다.

```bash
umask 022
export AGENT_HOME=/home/agent-admin/agent-app
```

`umask 022`는 새로 만드는 파일과 폴더를 소유자만 수정할 수 있게 한다. OrbStack의 `docker exec` 셸은 umask가 `0000`이어서, 이 설정이 없으면 2.1에서 `/run/sshd must be owned by root and not group or world-writable` 오류로 sshd가 실행되지 않는다.

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`umask 022`**

1. 구성 요소별 상세 분석
   - `umask` (User File-Creation Mask): 새로 만드는 파일에서 뺄 권한을 정한다
   - `022`: 소유자, 그룹, 그 외 순서로 뺄 권한이다
     - `0`: 소유자에게서는 아무것도 빼지 않는다
     - `2`: 그룹에게서 쓰기(w)를 뺀다
     - `2`: 그 외 사용자에게서 쓰기(w)를 뺀다
2. 전체 동작
   - 셸에 "앞으로 만드는 파일은 소유자만 고칠 수 있게 하라"고 정해 둔다. 이후 이 셸에서 만드는 모든 파일과 폴더에 적용된다.

**`export AGENT_HOME=/home/agent-admin/agent-app`**

1. 구성 요소별 상세 분석
   - `export` (내보내다): 변수를 이 셸이 실행하는 프로그램에도 전달한다
   - `AGENT_HOME`: 변수의 이름이다
   - `=`: 값을 넣는다. 양쪽에 공백을 두면 안 된다
   - `/home/agent-admin/agent-app`: 변수에 넣을 값이다
2. 전체 동작
   - 이후 명령의 `$AGENT_HOME`을 셸이 실행 직전에 이 경로로 바꿔 준다.

| umask | 새 폴더(기본 777) | 새 파일(기본 666) | 다른 계정이 고칠 수 있는가 |
|---|---|---|---|
| `000` | 777 | 666 | **있다** |
| `022` | 755 | 644 | 없다 |

두 설정은 **지금 쓰는 터미널에만** 적용된다. `exit`로 나갔다 다시 들어오면 다시 실행해야 한다.

</details>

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

</details>

<details>
<summary><b>📂 처음부터 다시 하고 싶을 때</b></summary>

처음부터 다시 하려면 `exit`로 나온 뒤 호스트에서 컨테이너를 지우고 새로 만든다. **`-v`는 볼륨에 쌓인 로그까지 지우므로** 남길 로그가 있으면 빼고 실행한다. 로그를 남기면 2.9와 3.1의 줄 수와 통계가 아래 결과와 다르게 나온다.

```bash
docker-compose down -v
docker-compose up -d
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`docker-compose down -v`**

1. 구성 요소별 상세 분석
   - `docker-compose`: `docker-compose.yml`에 적은 대로 컨테이너를 관리한다
   - `down`: 컨테이너와 네트워크를 지운다
   - `-v` (--volumes): 로그를 저장한 볼륨까지 지운다
2. 전체 동작
   - 컨테이너를 멈추고 지운 다음 볼륨도 지운다. 쌓인 로그까지 사라지며 되돌릴 수 없다.

**`docker-compose up -d`**

1. 구성 요소별 상세 분석
   - `docker-compose`: `docker-compose.yml`에 적은 대로 컨테이너를 관리한다
   - `up`: 네트워크, 볼륨, 컨테이너를 만들고 시작한다
   - `-d` (--detach): 백그라운드로 실행하고 터미널을 돌려준다
2. 전체 동작
   - 이미 만들어 둔 이미지로 새 컨테이너를 시작한다. 파일을 고치지 않았다면 `--build`는 필요 없다.

</details>

</details>

### 1.3 한 번에 구성하는 방법(선택)

<details>
<summary><b>📂 start.sh로 한 번에 구성하기, 재시작 후 복구하기</b></summary>

직접 입력하지 않고 완성된 상태를 만들려면 호스트에서 다음을 실행한다.

```bash
docker exec agent-server /opt/agent-src/server/start.sh
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`docker exec agent-server /opt/agent-src/server/start.sh`**

1. 구성 요소별 상세 분석
   - `docker`: 컨테이너를 관리하는 명령이다
   - `exec` (Execute): 이미 실행 중인 컨테이너 안에서 명령을 실행한다
   - `agent-server`: 대상 컨테이너의 이름이다
   - `/opt/agent-src/server/start.sh`: 컨테이너 안에 있는 스크립트의 경로다
2. 전체 동작
   - 컨테이너 안에서 `start.sh`를 실행한다. 이 스크립트가 설정 스크립트 4개를 차례로 실행하고, 끝나면 내 터미널로 돌아온다. 대화할 필요가 없어 `-it`를 붙이지 않는다.

</details>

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

</details>

### 1.4 과제 문서와 제공 앱의 차이

<details>
<summary><b>📂 키 파일 경로와 프로세스 이름의 차이</b></summary>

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

</details>

### 1.5 명령 이름의 뜻

이 문서에 나오는 명령의 이름이 무엇의 줄임말인지 모았다. 자세한 뜻과 동작은 명령이 나올 때마다 그 자리에서 설명한다.

<details>
<summary><b>명령 이름 풀이</b> (눌러서 펼치기)</summary>

| 명령 | 이름의 뜻 | 처음 나오는 곳 |
|---|---|---|
| `awk` | 만든 세 사람의 성 Aho, Weinberger, Kernighan | 5.3 로그가 급증할 때의 대응 |
| `cat` | Concatenate | 2.1 SSH 설정 |
| `cd` | Change Directory | 1.2 컨테이너 준비 |
| `chmod` | Change Mode | 2.1 SSH 설정 |
| `chown` | Change Owner | 2.5 환경 변수와 키 파일 |
| `cron` | 그리스어 chronos(시간) | 2.10 cron 자동 실행 |
| `crontab` | Cron Table | 2.10 cron 자동 실행 |
| `cut` | 자르다 | 2.1 SSH 설정 |
| `date` | - | 2.10 cron 자동 실행 |
| `docker` | - | 1.2 컨테이너 준비 |
| `docker-compose` | - | 1.2 컨테이너 준비 |
| `du` | Disk Usage | 5.3 로그가 급증할 때의 대응 |
| `echo` | - | 2.1 SSH 설정 |
| `env` | Environment | 2.5 환경 변수와 키 파일 |
| `export` | 내보내다 | 1.2 컨테이너 준비 |
| `find` | 찾다 | 3.2 log_retention.sh – 로그 보존 정책 |
| `fuser` | File User | 3.2 log_retention.sh – 로그 보존 정책 |
| `getent` | Get Entries | 2.1 SSH 설정 |
| `getfacl` | Get File Access Control Lists | 2.4 디렉토리 구조와 접근 권한 |
| `git` | - | 1.2 컨테이너 준비 |
| `grep` | Global Regular Expression Print | 2.1 SSH 설정 |
| `groupadd` | Group Add | 2.3 계정과 그룹 |
| `gzip` | GNU Zip | 3.2 log_retention.sh – 로그 보존 정책 |
| `head` | 머리 | 2.6 앱 실행 |
| `id` | Identity | 1.2 컨테이너 준비 |
| `install` | - | 2.1 SSH 설정 |
| `ln` | Link | 2.5 환경 변수와 키 파일 |
| `logrotate` | Log Rotate | 2.9 로그 기록과 용량 관리 |
| `ls` | List | 1.2 컨테이너 준비 |
| `mkdir` | Make Directory | 2.1 SSH 설정 |
| `pgrep` | Process Grep | 5. 자동화 스크립트 소스코드 |
| `pkill` | Process Kill | 2.2 방화벽 설정 |
| `ps` | Process Status | 1.2 컨테이너 준비 |
| `rm` | Remove | 2.1 SSH 설정 |
| `runuser` | Run as User | 2.6 앱 실행 |
| `sed` | Stream Editor | 2.9 로그 기록과 용량 관리 |
| `seq` | Sequence | 2.9 로그 기록과 용량 관리 |
| `setfacl` | Set File Access Control Lists | 2.4 디렉토리 구조와 접근 권한 |
| `sleep` | - | 2.2 방화벽 설정 |
| `sort` | - | 5.3 로그가 급증할 때의 대응 |
| `ss` | Socket Statistics | 2.1 SSH 설정 |
| `ssh` | Secure Shell | 2.1 SSH 설정 |
| `ssh-keygen` | SSH Key Generation | 2.1 SSH 설정 |
| `sshd` | Secure Shell Daemon | 2.1 SSH 설정 |
| `su` | Substitute User | 2.4 디렉토리 구조와 접근 권한 |
| `sudo` | Substitute User, Do | 2.7 monitor.sh 설치와 권한 |
| `tail` | 꼬리 | 2.9 로그 기록과 용량 관리 |
| `timeout` | - | 2.2 방화벽 설정 |
| `touch` | 만지다 | 2.4 디렉토리 구조와 접근 권한 |
| `truncate` | 잘라 내다 | 2.9 로그 기록과 용량 관리 |
| `ufw` | Uncomplicated Firewall | 1.2 컨테이너 준비 |
| `umask` | User File-Creation Mask | 1.2 컨테이너 준비 |
| `useradd` | User Add | 2.3 계정과 그룹 |
| `usermod` | User Modify | 2.3 계정과 그룹 |
| `visudo` | Vi + Sudo | 2.7 monitor.sh 설치와 권한 |
| `wc` | Word Count | 2.5 환경 변수와 키 파일 |

</details>

### 1.6 Windows와 macOS에서 같은 결과로 빌드하기

이 저장소는 Windows와 macOS 어디서 받아 빌드해도 같은 이미지가 만들어지도록 `.gitattributes`로 줄 끝을 LF로 고정했다. 이 설정이 없으면 Windows에서 빌드한 컨테이너는 `start.sh`부터 실행되지 않는다.

<details>
<summary><b>📂 Windows에서 빌드하면 왜 실패했나</b></summary>

**증상** (`.gitattributes`가 없을 때 Windows에서 받아 빌드한 컨테이너)

```text
$ docker exec agent-server /opt/agent-src/server/start.sh
/usr/bin/env: 'bash\r': No such file or directory
```

**원인: 운영체제마다 줄 끝 글자가 다르다**

| 운영체제 | 줄 끝 | 글자 |
|---|---|---|
| 리눅스, macOS | LF (Line Feed) | `\n` 한 글자 |
| Windows | CRLF (Carriage Return + Line Feed) | `\r\n` 두 글자 |

1. **Windows용 git은 설치할 때 기본으로 `core.autocrlf=true`가 켜진다.** 저장소 안에는 LF로 저장되어 있어도, 파일을 꺼낼 때(clone, checkout) 줄 끝을 CRLF로 바꾼다. Windows 편집기에서 보기 좋게 하려는 설정이다.
2. **`docker-compose up --build`는 git 저장소가 아니라 작업 폴더의 파일을 이미지에 복사한다.** 그래서 CRLF로 바뀐 스크립트가 그대로 리눅스 컨테이너에 들어간다.
3. **리눅스는 `\r`을 줄 끝이 아니라 보통 글자로 읽는다.** 스크립트 첫 줄 `#!/usr/bin/env bash`가 실제로는 `#!/usr/bin/env bash\r`이 되고, 리눅스는 이름이 `bash\r`인 프로그램을 찾다가 실패한다. 첫 줄을 넘기더라도 `cd /tmp\r`처럼 줄마다 `\r`이 붙어 명령과 설정이 어긋난다.

macOS의 git은 기본으로 줄 끝을 바꾸지 않아 LF 그대로 꺼낸다. 그래서 같은 저장소가 macOS에서는 되고 Windows에서는 안 됐다.

**확인** (같은 저장소를 Windows 설정 `core.autocrlf=true`로 꺼낸 뒤, `server/start.sh`의 첫 줄을 `od -c`로 한 글자씩 본 결과)

```text
.gitattributes 없음:  # ! / u s r / b i n / e n v   b a s h \r \n
.gitattributes 있음:  # ! / u s r / b i n / e n v   b a s h \n
```

</details>

<details>
<summary><b>📂 해결: .gitattributes로 줄 끝 고정</b></summary>

**설정 파일** (`.gitattributes`, 저장소 최상위)

```text
* text=auto eol=lf
app/agent-app-linux-x86 binary
```

1. 구성 요소별 상세 분석
   - `.gitattributes`: git이 파일을 저장하고 꺼낼 때의 규칙을 적는 파일이다. 저장소에 함께 올라가므로 받는 사람 모두에게 같은 규칙이 적용된다
   - `*`: 모든 파일에 적용한다
   - `text=auto`: git이 글자 파일인지 스스로 판단해, 글자 파일만 줄 끝을 처리한다
   - `eol=lf` (End Of Line): 어느 운영체제에서 꺼내도 줄 끝을 LF로 둔다. 각자의 `core.autocrlf` 설정보다 우선한다
   - `app/agent-app-linux-x86 binary`: 제공 앱은 실행 파일이므로 줄 끝 변환을 포함해 내용을 절대 바꾸지 않는다
2. 전체 동작
   - Windows에서 받아도 macOS와 똑같이 LF로 꺼내지므로, 두 곳에서 빌드한 이미지의 스크립트가 같아진다.

`git config --global core.autocrlf false`처럼 각자의 git 설정을 바꿔도 해결된다. 하지만 받는 사람마다 직접 설정해야 하고, 잊으면 다시 실패한다. `.gitattributes`는 저장소에 들어 있어 따로 할 일이 없다.

실행 권한도 운영체제마다 다르게 남는 부분이다. Windows의 파일 시스템은 리눅스의 실행 권한을 기록하지 않는다. 이 차이는 이미 맞춰 두었다. `server/`의 스크립트는 Dockerfile의 `chmod 755`로, `bin/`과 앱은 설치할 때 `install -m`으로 권한을 정하므로 어디서 빌드해도 같다.

**이미 받아 둔 폴더를 고치는 방법**

`.gitattributes`가 생기기 전에 Windows에서 받은 폴더는 이미 CRLF로 꺼내져 있다. git은 바뀌지 않은 파일을 다시 꺼내지 않으므로 직접 다시 꺼내야 한다. 가장 간단한 방법은 새로 `git clone`하는 것이다. 받아 둔 폴더를 그대로 쓰려면 다음을 실행한다.

```bash
git status
git rm --cached -r -q .
git reset --hard
docker-compose up -d --build --force-recreate
```

1. 구성 요소별 상세 분석
   - `git status`: 고친 파일이 없는지 먼저 확인한다. 다음 두 명령은 커밋하지 않은 수정 내용을 지운다
   - `git rm --cached -r -q .`: 작업 폴더의 파일은 두고 git의 기록(index)에서만 모든 파일을 뺀다
     - `--cached`: 작업 폴더의 파일은 지우지 않는다
     - `-r` (Recursive): 하위 폴더까지 처리한다
     - `-q` (Quiet): 처리한 파일 목록을 출력하지 않는다
   - `git reset --hard`: 마지막 커밋의 상태로 기록과 작업 폴더를 다시 맞춘다. 이때 모든 파일을 `.gitattributes` 규칙대로 새로 꺼낸다
   - `docker-compose up -d --build --force-recreate`: LF가 된 파일로 이미지를 다시 빌드하고, 컨테이너도 새로 만든다. 새 컨테이너이므로 2절의 설정을 다시 해야 한다
2. 전체 동작
   - 작업 폴더의 글자 파일이 모두 LF로 바뀐 뒤 이미지를 다시 만든다.

**편집기 설정**

`.gitattributes`는 git이 파일을 꺼낼 때만 적용된다. Windows 편집기가 저장하면서 줄 끝을 CRLF로 바꾸면, 작업 폴더의 그 파일은 다시 CRLF가 되어 빌드에 들어간다. 커밋할 때 git이 LF로 고쳐 저장하더라도 작업 폴더의 파일은 그대로다. VS Code에서는 오른쪽 아래 상태 표시줄이 `LF`인지 확인하고, `CRLF`라면 눌러서 `LF`로 바꾼 뒤 저장한다.

</details>

<details>
<summary><b>📂 확인 방법과 결과</b></summary>

**확인 명령**

```bash
git ls-files --eol server/start.sh bin/monitor.sh app/agent-app-linux-x86
docker exec agent-server bash -c 'grep -rl $'"'"'\r'"'"' /opt/agent-src/server /opt/agent-src/bin || echo "CR 없음"'
```

1. 구성 요소별 상세 분석
   - `git ls-files --eol`: 파일마다 저장소(`i/`)와 작업 폴더(`w/`)의 줄 끝을 보여 준다. 첫 명령은 호스트의 저장소 폴더에서 실행한다
   - `grep -rl $'\r' 폴더`: 폴더 아래에서 `\r`이 들어 있는 파일의 이름만 출력한다
     - `-r` (Recursive): 하위 폴더까지 찾는다
     - `-l` (Files with matches): 찾은 줄 대신 파일 이름만 출력한다
     - `$'\r'`: bash가 `\r`을 실제 CR 글자 하나로 바꿔 넘긴다. 바깥의 작은따옴표 안에 넣으려고 `'"'"'`로 감쌌다
   - `|| echo "CR 없음"`: 찾은 파일이 없어 `grep`이 실패하면 `CR 없음`을 출력한다
2. 전체 동작
   - 저장소 폴더와 이미지 안의 스크립트 모두 줄 끝이 LF인지 확인한다.

**결과** (Windows에서 빌드)

```text
$ git ls-files --eol server/start.sh bin/monitor.sh app/agent-app-linux-x86
i/-text w/-text attr/-text            	app/agent-app-linux-x86
i/lf    w/lf    attr/text=auto eol=lf 	bin/monitor.sh
i/lf    w/lf    attr/text=auto eol=lf 	server/start.sh

$ docker exec agent-server bash -c 'grep -rl $'"'"'\r'"'"' /opt/agent-src/server /opt/agent-src/bin || echo "CR 없음"'
CR 없음

$ docker exec agent-server /opt/agent-src/server/start.sh
[1/4] 계정, 권한, 방화벽 설정
Default incoming policy changed to 'deny'
(be sure to update your rules accordingly)
Default outgoing policy changed to 'allow'
(be sure to update your rules accordingly)
Rules updated
Rules updated (v6)
Rules updated
Rules updated (v6)
Firewall is active and enabled on system startup
[2/4] logrotate 설정, crontab 등록, cron 실행
[3/4] SSH 설정, sshd 실행
[4/4] agent-app-linux-x86 실행
[INFO] 완료: 앱의 시작 과정은 호스트에서 docker logs agent-server 로 확인한다
```

- `w/lf`: 작업 폴더의 파일이 LF다. `w/crlf`라면 위의 "이미 받아 둔 폴더를 고치는 방법"을 실행한다.
- `attr/text=auto eol=lf`: `.gitattributes`의 규칙이 적용되었다는 뜻이다.
- `-text`: 앱은 글자 파일이 아니므로 줄 끝을 처리하지 않는다.

</details>

**판정: 정상.** Windows에서 빌드한 이미지 안의 스크립트에 `\r`이 없고 `start.sh`가 끝까지 실행된다. macOS는 원래 LF로 꺼내므로 결과가 같다.

## 2. 수행 내역

### 2.1 SSH 설정

**요구사항**

- SSH 접속 포트를 20022로 변경한다.
- root 원격 로그인을 차단한다.

<details>
<summary><b>📂 설정 방법</b></summary>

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
<summary><b>SSH 설정 파일 만들기 상세 설명</b> (눌러서 펼치기)</summary>

```bash
cat > /etc/ssh/sshd_config.d/00-agent.conf <<'EOF'
Port 20022
PermitRootLogin no
EOF
```

1. 구성 요소별 상세 분석
   - `cat` (Concatenate): 입력받은 내용을 그대로 출력한다
   - `>`: 화면 대신 파일에 저장한다. 파일이 있으면 덮어쓴다
   - `/etc/ssh/sshd_config.d/00-agent.conf`: 만들 파일이다
     - `sshd_config.d`: SSH 서버의 추가 설정을 모아 두는 폴더
     - `00-`: 이름순으로 읽으므로 가장 먼저 읽히게 하는 번호
   - `<<'EOF'` (End Of File): 다음에 `EOF`만 적힌 줄이 나올 때까지를 입력으로 쓴다. 작은따옴표로 감싸면 내용의 `$`를 변수로 바꾸지 않는다
   - `Port 20022`: SSH가 사용할 포트다. 22번을 노리는 자동 스캔을 줄인다
   - `PermitRootLogin no`: 비밀번호든 키든 root 로그인을 모두 거부한다
2. 전체 동작
   - 두 줄짜리 설정 파일을 만든다. Ubuntu의 `sshd_config`는 이 폴더를 먼저 읽고 먼저 읽은 값을 쓰므로, 원본을 고치지 않고 설정을 바꿀 수 있다. 아직 파일만 만든 상태이고, 실제 적용은 sshd를 실행할 때 된다.

**`chmod 644 /etc/ssh/sshd_config.d/00-agent.conf`**

1. 구성 요소별 상세 분석
   - `chmod` (Change Mode): 파일의 권한(mode)을 바꾼다
   - `644`: 소유자, 그룹, 그 외 순서의 권한이다
     - `6`: 소유자는 읽기(4) + 쓰기(2)
     - `4`: 그룹은 읽기
     - `4`: 그 외도 읽기
   - `/etc/ssh/sshd_config.d/00-agent.conf`: 권한을 바꿀 파일이다
2. 전체 동작
   - 설정 파일을 root만 고칠 수 있게 한다.

</details>

<details>
<summary><b>서버 키와 폴더 준비 상세 설명</b> (눌러서 펼치기)</summary>

**`ssh-keygen -A`**

1. 구성 요소별 상세 분석
   - `ssh-keygen` (SSH Key Generation): SSH 키를 만든다
   - `-A` (All): 모든 종류의 서버 키 중 없는 것을 만든다
2. 전체 동작
   - `/etc/ssh/`에 서버 키가 있는지 보고 없는 것만 만든다. 서버 키는 접속하는 쪽이 진짜 서버인지 확인할 때 쓰며, 하나도 없으면 sshd가 실행되지 않는다.

**`mkdir -p /run/sshd`**

1. 구성 요소별 상세 분석
   - `mkdir` (Make Directory): 폴더를 만든다
   - `-p` (--parents): 중간 폴더까지 만들고, 이미 있어도 오류를 내지 않는다
   - `/run/sshd`: sshd가 실행될 때 필요로 하는 폴더다
2. 전체 동작
   - 폴더가 없으면 만들고 있으면 그대로 둔다. 이 폴더가 없거나 다른 사용자가 고칠 수 있으면 sshd가 실행을 거부한다.

</details>

<details>
<summary><b>설정 검사와 sshd 실행 상세 설명</b> (눌러서 펼치기)</summary>

**`sshd -t && echo "sshd config OK"`**

1. 구성 요소별 상세 분석
   - `sshd` (Secure Shell Daemon): SSH 접속을 받는 서버다. daemon은 뒤에서 계속 실행되는 프로그램이다
   - `-t` (Test): 서버를 실행하지 않고 설정 문법만 검사한다
   - `&&` (And): 앞 명령이 성공했을 때만 뒤 명령을 실행한다
   - `echo "sshd config OK"`: 글자를 화면에 출력한다
2. 전체 동작
   - 설정에 오류가 없으면 `sshd config OK`가 나온다. 오류가 있으면 원인이 출력되고 `OK`는 나오지 않는다.

**`/usr/sbin/sshd`**

1. 구성 요소별 상세 분석
   - `/usr/sbin/sshd` (Secure Shell Daemon): SSH 접속을 받는 서버다
   - `/usr/sbin/` (System Binaries): 시스템 관리용 프로그램이 있는 폴더다
2. 전체 동작
   - 설정을 읽고 20022번 포트를 연 뒤, 백그라운드에서 접속을 기다린다. sshd는 자신을 다시 실행해야 하므로 전체 경로로 실행해야 한다.

</details>

</details>

<details>
<summary><b>📂 확인 방법과 결과</b></summary>

**확인 명령**

```bash
sshd -T | grep -E '^(port|permitrootlogin) '
ss -tulnp | grep sshd
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`sshd -T | grep -E '^(port|permitrootlogin) '`**

1. 구성 요소별 상세 분석
   - `sshd -T` (Extended Test): 모든 설정 파일을 합쳐 실제로 적용될 값을 출력한다
   - `|` (Pipe): 앞 명령의 출력을 뒤 명령의 입력으로 넘긴다
   - `grep` (Global Regular Expression Print): 조건에 맞는 줄만 출력한다
   - `-E` (--extended-regexp): `(A|B)` 같은 확장 문법을 쓰게 한다
   - `'^(port|permitrootlogin) '`: 찾을 조건이다
     - `^`: 줄의 맨 앞
     - `(A|B)`: A 또는 B
     - 끝의 공백: 이름이 비슷한 다른 설정을 뺀다
2. 전체 동작
   - sshd가 설정 전체를 출력하면, grep이 그중 포트와 root 로그인 두 줄만 남긴다.

**`ss -tulnp | grep sshd`**

1. 구성 요소별 상세 분석
   - `ss` (Socket Statistics): 열린 포트와 연결을 보여 준다
   - `-t` (--tcp): TCP 포트를 본다
   - `-u` (--udp): UDP 포트를 본다
   - `-l` (--listening): 접속을 기다리는 것만 본다
   - `-n` (--numeric): 포트를 이름이 아닌 숫자로 보여 준다
   - `-p` (--processes): 포트를 쓰는 프로세스를 보여 준다
   - `|` (Pipe): 앞 명령의 출력을 뒤 명령의 입력으로 넘긴다
   - `grep` (Global Regular Expression Print): 조건에 맞는 줄만 출력한다
   - `sshd`: 찾을 글자다. sshd가 연 포트만 남긴다
2. 전체 동작
   - 서버에서 기다리고 있는 포트를 모두 구한 뒤 sshd가 연 것만 보여 준다. 20022번만 나와야 한다.

**결과 읽는 법:** `0.0.0.0:20022`는 모든 IPv4 주소의 20022번 포트에서, `[::]:20022`는 모든 IPv6 주소에서 접속을 기다린다는 뜻이다. `LISTEN`은 접속을 기다리는 상태다.

`sshd -T`는 **설정값**을, `ss`는 **실제로 열린 포트**를 보여 준다. 설정을 바꾸고 sshd를 다시 실행하지 않으면 둘이 다를 수 있으므로 함께 확인한다.

</details>

**결과**

```text
$ sshd -T | grep -E '^(port|permitrootlogin) '
port 20022
permitrootlogin no

$ ss -tulnp | grep sshd
tcp   LISTEN 0      128          0.0.0.0:20022      0.0.0.0:*    users:(("sshd",pid=24,fd=3))
tcp   LISTEN 0      128             [::]:20022         [::]:*    users:(("sshd",pid=24,fd=4))
```

앱까지 실행한 뒤(2.6) `ss -tuln`의 전체 출력은 다음과 같다. 기본 포트 22번은 없고, 허용할 두 포트만 열려 있다.

```text
$ ss -tuln
Netid State  Recv-Q Send-Q Local Address:Port  Peer Address:PortProcess
udp   UNCONN 0      0         127.0.0.11:36885      0.0.0.0:*
tcp   LISTEN 0      128          0.0.0.0:20022      0.0.0.0:*
tcp   LISTEN 0      4096      127.0.0.11:39087      0.0.0.0:*
tcp   LISTEN 0      1            0.0.0.0:15034      0.0.0.0:*
tcp   LISTEN 0      128             [::]:20022         [::]:*
```

`127.0.0.11`은 Docker가 컨테이너에 넣어 주는 내부 DNS다. 직접 연 포트가 아니며 컨테이너 안에서만 쓰인다.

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
<summary><b>1단계: 시험용 키 만들기 상세 설명</b> (눌러서 펼치기)</summary>

**`ssh-keygen -q -t ed25519 -N '' -f /tmp/k`**

1. 구성 요소별 상세 분석
   - `ssh-keygen` (SSH Key Generation): SSH 키를 만든다
   - `-q` (Quiet): 진행 메시지를 출력하지 않는다
   - `-t ed25519` (Type): 키의 종류다. 짧고 안전해 요즘 권장되는 방식이다
   - `-N ''` (New Passphrase): 키의 암호를 비워 둔다. 만들 때도 접속할 때도 키의 암호를 묻지 않는다
   - `-f /tmp/k` (File): 저장할 위치다
2. 전체 동작
   - 개인 키 `/tmp/k`(열쇠)와 공개 키 `/tmp/k.pub`(자물쇠)을 만든다. 공개 키는 서버에 등록하고, 개인 키는 접속하는 사람이 가진다.

키의 암호와 계정 비밀번호는 다르다.

- **키의 암호(passphrase):** 내 컴퓨터에 있는 개인 키 파일을 잠근다. 서버로 보내지 않는다.
- **계정 비밀번호:** 서버에 있는 계정의 비밀번호다. 키로 로그인되면 묻지 않는다.

키의 암호가 없어도 개인 키 파일을 가진 사람만 접속할 수 있다. 대신 파일을 도난당하면 바로 쓰일 수 있으므로, 계속 쓸 키에는 암호를 넣고 `ssh-agent`에 등록해 입력 횟수를 줄인다.

서버가 키를 받아 주지 않으면(공개 키 미등록, `.ssh` 권한 오류 등) SSH는 계정 비밀번호를 물을 수 있다. 이 시험에서는 `BatchMode=yes` 때문에 묻지 않고 바로 실패한다.

</details>

<details>
<summary><b>2단계: 두 계정에 공개 키 등록 상세 설명</b> (눌러서 펼치기)</summary>

```bash
for u in agent-admin root; do
    h=$(getent passwd $u | cut -d: -f6)
    install -d -o $u -g $u -m 700 $h/.ssh
    install -o $u -g $u -m 600 /tmp/k.pub $h/.ssh/authorized_keys
done
```

1. 구성 요소별 상세 분석
   - `for u in A B`: 변수 `u`에 A와 B를 차례로 넣는다
   - `do`, `done`: 값을 넣을 때마다 `do`와 `done` 사이의 명령을 실행한다
2. 전체 동작
   - 안쪽의 세 줄을 `agent-admin`으로 한 번, `root`로 한 번 실행한다. 두 계정에 같은 공개 키가 등록된다.

**`h=$(getent passwd $u | cut -d: -f6)`**

1. 구성 요소별 상세 분석
   - `h=$(getent passwd $u | cut -d: -f6)`: 괄호 안 명령의 출력을 변수 `h`에 넣는다
   - `getent` (Get Entries): 시스템의 목록에서 항목을 찾는다. 누구나 실행할 수 있다
   - `passwd`: 계정 목록에서 찾는다. 비밀번호는 들어 있지 않다
   - `$u`: 찾을 계정이다. 반복문의 값으로 바뀐다
   - `|` (Pipe): 앞 명령의 출력을 뒤 명령의 입력으로 넘긴다
   - `cut` (자르다): 줄에서 필요한 칸만 잘라 낸다
   - `-d:` (--delimiter): 콜론(`:`)을 기준으로 칸을 나눈다
   - `-f6` (--fields): 6번째 칸만 꺼낸다
2. 전체 동작
   - `root:x:0:0:root:/root:/bin/bash` 같은 줄에서 6번째 칸인 홈 폴더만 꺼낸다. `root`의 홈은 `/home/root`가 아니라 `/root`이므로 이렇게 찾는다.

**`install -d -o $u -g $u -m 700 $h/.ssh`**

1. 구성 요소별 상세 분석
   - `install`: 파일을 복사하거나 폴더를 만들면서 소유자와 권한까지 지정한다
   - `-d` (--directory): 파일 복사가 아니라 폴더를 만든다
   - `-o $u` (--owner): 소유자다
   - `-g $u` (--group): 그룹이다
   - `-m 700` (--mode): 권한이다. 소유자, 그룹, 그 외 순서이며 읽기 4, 쓰기 2, 실행(폴더는 들어가기) 1을 더한 값이다
     - `7`: 소유자는 4 + 2 + 1, 즉 모두 가능
     - `0`: 그룹과 그 외는 없음
   - `$h/.ssh`: 만들 폴더다. `$h`는 앞에서 구한 홈 폴더(`/home/agent-admin` 또는 `/root`)로 바뀐다
2. 전체 동작
   - 각 계정의 홈 폴더 안에 본인만 들어갈 수 있는 `.ssh` 폴더를 만든다. `agent-admin`은 `/home/agent-admin/.ssh`, `root`는 `/root/.ssh`다. `mkdir`, `chown`, `chmod`를 차례로 실행한 것과 같다.

**`install -o $u -g $u -m 600 /tmp/k.pub $h/.ssh/authorized_keys`**

1. 구성 요소별 상세 분석
   - `install`: 파일을 복사하거나 폴더를 만들면서 소유자와 권한까지 지정한다
   - `-o $u` (--owner): 소유자를 지정한다
   - `-g $u` (--group): 그룹을 지정한다
   - `-m 600` (--mode): 소유자만 읽고 쓸 수 있다
   - `/tmp/k.pub`: 복사할 원본, 즉 공개 키다
   - `authorized_keys` (Authorized Keys): 이 계정에 접속을 허용할 공개 키의 목록이다
2. 전체 동작
   - 공개 키를 접속 허용 목록으로 복사한다. 다른 사용자가 고칠 수 있는 `.ssh`나 목록은 sshd가 믿지 않고 무시하므로 권한까지 지정한다.

**root가 필요한 부분:** 계정 정보를 읽는 것은 누구나 할 수 있지만, 다른 계정의 홈 폴더(예: `/home/agent-admin`)에 쓰는 것은 root만 할 수 있다.

- **`getent passwd`는 누구나 실행할 수 있다.** 읽는 파일인 `/etc/passwd`가 모든 사용자에게 공개되어 있다. 비밀번호 칸에는 `x`만 있고, 실제 비밀번호 해시는 일반 사용자가 읽을 수 없는 `/etc/shadow`에 있다.
- **`install`은 root로 실행해야 한다.** `/root`는 root만 들어갈 수 있고, `-o`로 소유자를 다른 계정으로 지정하는 것도 root만 할 수 있다. 일반 사용자는 자기 홈 폴더에 자기 소유의 `.ssh`만 만들 수 있다. 예를 들어 `agent-dev`는 `/home/agent-dev/.ssh`만 만들 수 있다.

</details>

<details>
<summary><b>3단계: 접속 시험 상세 설명</b> (눌러서 펼치기)</summary>

**`S="ssh -i /tmp/k -p 20022 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o BatchMode=yes"`**

1. 구성 요소별 상세 분석
   - `S="명령"`: 두 번 쓸 긴 명령을 큰따옴표로 감싸 변수 `S`에 담는다
   - `ssh` (Secure Shell): 암호화된 연결로 다른 컴퓨터에 접속한다
   - `-i /tmp/k` (Identity File): 접속에 쓸 개인 키다
   - `-p 20022` (Port): 접속할 포트다. 없으면 22번으로 접속한다
   - `-o 이름=값` (Option): 설정을 이번 접속에만 적용한다
     - `StrictHostKeyChecking=no`: 처음 접속하는 서버를 믿을지 묻지 않는다. 자기 자신에게 접속하는 시험이라 쓰며, 실제 서버에는 쓰지 않는다
     - `UserKnownHostsFile=/dev/null`: 서버 정보를 저장하지 않는다
     - `LogLevel=ERROR`: 안내 문구는 숨기고 오류만 보여 준다
     - `BatchMode=yes`: 비밀번호를 묻지 않고 바로 실패한다
2. 전체 동작
   - 명령을 저장만 하고 실행하지는 않는다.

**`$S agent-admin@127.0.0.1 id`**

1. 구성 요소별 상세 분석
   - `$S`: 저장한 `ssh -i /tmp/k -p 20022 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o BatchMode=yes` 명령으로 바뀐다
   - `agent-admin@127.0.0.1`: `계정@주소`이다. `127.0.0.1`은 자기 자신, 즉 이 컨테이너다
   - 끝의 `id`: 접속한 서버에서 실행할 명령이다
2. 전체 동작
   - 키로 접속해 `id`를 실행하고 바로 끊는다. 계정 정보가 나오면 접속에 성공한 것이다. 다음 줄은 같은 키로 `root`에 접속하며, `Permission denied`가 나와야 정상이다.

</details>

<details>
<summary><b>4단계: 정리 상세 설명</b> (눌러서 펼치기)</summary>

**`rm -r /tmp/k /tmp/k.pub /root/.ssh /home/agent-admin/.ssh`**

1. 구성 요소별 상세 분석
   - `rm` (Remove): 파일을 지운다
   - `-r` (--recursive): 폴더와 그 안의 내용까지 지운다
   - `/tmp/k`: 지울 파일이다
   - `/tmp/k.pub`: 지울 파일이다
   - `/root/.ssh`: 지울 폴더다
   - `/home/agent-admin/.ssh`: 지울 폴더다
2. 전체 동작
   - 시험용 키와 두 계정의 `.ssh` 폴더를 지운다. 여기서는 방금 만든 폴더라 괜찮지만, **이미 쓰던 SSH 키가 있는 서버라면 `.ssh`를 통째로 지우면 안 된다.**

</details>

**결과**

```text
$ $S agent-admin@127.0.0.1 id
uid=1000(agent-admin) gid=1002(agent-admin) groups=1002(agent-admin),1000(agent-common),1001(agent-core)

$ $S root@127.0.0.1 id
root@127.0.0.1: Permission denied (publickey,password).
```

**결과가 위와 다르면 어디가 빠졌는지 다음 표로 찾는다.** 모두 컨테이너 안에서 확인한다.

| 나온 결과 | 원인 | 확인 명령 | 해결 |
|---|---|---|---|
| 두 계정 모두 `Connection refused` | sshd가 실행되고 있지 않다. 컨테이너를 재시작하면 sshd가 사라진다 | `ss -tlnp \| grep 20022` (아무것도 안 나옴) | `/usr/sbin/sshd`를 실행하거나, 호스트에서 `docker exec agent-server /opt/agent-src/server/start.sh` |
| 두 계정 모두 `Permission denied`, 키 등록 때 `invalid user 'agent-admin'` | 2.3을 하지 않아 `agent-admin` 계정이 없다. 없는 계정도 sshd는 똑같이 거부한다 | `id agent-admin` (`no such user`) | 2.3을 실행한 뒤 시험을 처음부터 다시 한다 |
| 계정은 있는데 `agent-admin`이 `Permission denied`, 앞에 `Warning: Identity file /tmp/k not accessible`이 나오기도 함 | 키가 없거나 등록되지 않았다. 키 등록 반복문을 건너뛰었거나, 정리 줄(`rm -r /tmp/k /tmp/k.pub /root/.ssh /home/agent-admin/.ssh`)을 이미 실행한 뒤 접속만 다시 한 경우다 | `ls -l /tmp/k /home/agent-admin/.ssh/authorized_keys` (파일이 없음) | `ssh-keygen -q -t ed25519 -N '' -f /tmp/k`부터 시험 전체를 다시 실행한다 |
| `root`도 `uid=0(root)`가 나옴 | `PermitRootLogin no`가 적용되지 않았다. 설정 파일이 없거나, 설정을 만들기 전에 띄운 sshd가 그대로 실행 중인 경우다 | `sshd -T \| grep permitrootlogin`: 설정 파일의 값을 보여 준다. `no`가 아니면 파일 문제이고, `no`인데 root가 접속되면 실행 중인 sshd가 예전 설정을 쓰고 있다 | 파일 문제면 2.1의 설정 명령을 다시 실행한다. 그 뒤 `pkill -x sshd; /usr/sbin/sshd`로 sshd를 다시 시작한다 |

두 계정이 **모두** 거부될 때는 root 차단이 동작한다는 증거가 되지 않는다. `agent-admin`이 접속되고 `root`만 거부되어야, 거부된 이유가 키가 아니라 root 차단 설정임을 확인할 수 있다.

</details>

**판정: 정상.** sshd가 20022번에서만 대기한다. 같은 키로 `agent-admin`은 접속되고 `root`는 거부됐다. 증거: [01_ssh.txt](docs/evidence/01_ssh.txt)

<details>
<summary><b>📂 참고: 무차별 대입 공격을 막는 흐름</b></summary>

**무차별 대입(brute force) 공격을 막는 흐름:** 공격자는 포트를 찾고, 계정 이름을 정하고, 비밀번호를 반복해 넣는다. 단계마다 막는 수단이 다르므로 함께 써야 한다.

| 공격 단계 | 막는 수단 | 효과와 한계 |
|---|---|---|
| 22번 포트를 자동으로 스캔 | 포트를 20022로 변경 | 자동 공격이 크게 준다. 전체 포트를 스캔하면 찾을 수 있다 |
| 어느 서버에나 있는 `root`로 시도 | `PermitRootLogin no` | 계정 이름부터 알아내야 한다. 뚫려도 바로 최고 권한을 얻지 못한다 |
| 비밀번호를 반복해 입력 | 키 인증 | 추측할 비밀번호가 없다 |

이 구성의 세 계정은 비밀번호를 만들지 않아 비밀번호로는 로그인할 수 없고, 키를 등록해야만 접속된다. 실제 서버라면 `PasswordAuthentication no`로 비밀번호 인증 자체를 끄는 것이 더 확실하다.

</details>

### 2.2 방화벽 설정

**요구사항**

- UFW와 firewalld 중 하나를 활성화한다. → **UFW**를 선택했다. Ubuntu의 기본 방화벽 도구이고, 포트 두 개만 여는 단순한 정책이라 명령이 짧은 UFW로 충분하다. firewalld는 RHEL 계열의 기본 도구로, 네트워크 구역(zone)마다 정책을 다르게 할 때 유리하다. firewalld를 쓸 때의 명령은 이 절 끝에 있다.
- 들어오는 연결은 TCP 20022(SSH)와 TCP 15034(APP)만 허용한다.

<details>
<summary><b>📂 설정 방법</b></summary>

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
<summary><b>초기화와 기본 정책 상세 설명</b> (눌러서 펼치기)</summary>

**`ufw --force reset`**

1. 구성 요소별 상세 분석
   - `ufw` (Uncomplicated Firewall): "복잡하지 않은 방화벽"이라는 뜻의 방화벽 설정 도구다
   - `--force`: 계속할지 묻지 않고 바로 실행한다
   - `reset`: 방화벽을 끄고 규칙을 모두 지운다
2. 전체 동작
   - 이전 규칙을 지우고 처음 상태로 돌린다. 그래서 여기에 적은 규칙만 남는다.

**`ufw default deny incoming`**

1. 구성 요소별 상세 분석
   - `ufw` (Uncomplicated Firewall): "복잡하지 않은 방화벽"이라는 뜻의 방화벽 설정 도구다
   - `default`: 규칙에 없는 접속을 어떻게 할지 정한다
   - `deny`: 막는다
   - `incoming`: 밖에서 들어오는 접속이다
2. 전체 동작
   - 들어오는 접속은 따로 허용하지 않는 한 모두 막는다.

**`ufw default allow outgoing`**

1. 구성 요소별 상세 분석
   - `ufw` (Uncomplicated Firewall): "복잡하지 않은 방화벽"이라는 뜻의 방화벽 설정 도구다
   - `default`: 규칙에 없는 접속을 어떻게 할지 정한다
   - `allow`: 허용한다
   - `outgoing`: 서버에서 밖으로 나가는 접속이다
2. 전체 동작
   - 서버가 밖으로 접속하는 것은 막지 않는다. 패키지 설치 같은 작업에 필요하다.

</details>

<details>
<summary><b>포트 허용 상세 설명</b> (눌러서 펼치기)</summary>

**`ufw allow 20022/tcp comment 'SSH'`**

1. 구성 요소별 상세 분석
   - `ufw` (Uncomplicated Firewall): "복잡하지 않은 방화벽"이라는 뜻의 방화벽 설정 도구다
   - `allow`: 허용한다
   - `20022/tcp` (Transmission Control Protocol): `포트/프로토콜`이다. `/tcp`를 빼면 UDP까지 열린다
   - `comment 'SSH'`: 규칙에 붙이는 메모다. 동작에는 영향이 없다
2. 전체 동작
   - 20022번으로 들어오는 TCP 접속을 허용한다. 다음 줄의 `15034/tcp`도 같은 방법으로 앱의 포트를 허용한다.

</details>

<details>
<summary><b>방화벽 켜기 상세 설명</b> (눌러서 펼치기)</summary>

**`ufw --force enable`**

1. 구성 요소별 상세 분석
   - `ufw` (Uncomplicated Firewall): "복잡하지 않은 방화벽"이라는 뜻의 방화벽 설정 도구다
   - `--force`: 계속할지 묻지 않고 바로 실행한다
   - `enable`: 방화벽을 켠다
2. 전체 동작
   - 지금까지 등록한 정책과 규칙을 실제로 적용한다. 허용 규칙보다 먼저 켜면 원격 서버에서는 내 SSH 접속이 막힐 수 있어 마지막에 실행한다.

</details>

</details>

<details>
<summary><b>📂 확인 방법과 결과</b></summary>

**확인 명령**

```bash
ufw status verbose
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`ufw status verbose`**

1. 구성 요소별 상세 분석
   - `ufw` (Uncomplicated Firewall): "복잡하지 않은 방화벽"이라는 뜻의 방화벽 설정 도구다
   - `status`: 현재 상태와 규칙을 보여 준다
   - `verbose` (자세한): 기본 정책과 로그 설정까지 보여 준다
2. 전체 동작
   - 방화벽이 켜져 있는지, 기본 정책이 차단인지, 어떤 포트를 열었는지 한 번에 확인한다. 설정은 바꾸지 않는다.

**결과 읽는 법**

| 출력 | 뜻 |
|---|---|
| `Status: active` | 방화벽이 켜져 있다 |
| `deny (incoming)` | 들어오는 접속은 규칙에 없으면 막는다 |
| `allow (outgoing)` | 나가는 접속은 허용한다 |
| `deny (routed)` | 이 서버를 거쳐 다른 곳으로 가는 접속은 막는다 |
| `20022/tcp ALLOW IN Anywhere` | 어디서든(`Anywhere`) 20022번으로 들어오는 TCP 접속을 허용한다 |
| `# SSH` | 규칙에 붙인 메모(`comment`) |

</details>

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

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`/usr/sbin/sshd -p 8080`**

1. 구성 요소별 상세 분석
   - `/usr/sbin/sshd` (Secure Shell Daemon): SSH 접속을 받는 서버다
   - `-p 8080` (Port): 설정 파일의 20022 대신 8080번을 쓴다
2. 전체 동작
   - SSH 서버를 하나 더 띄워 8080번에서 기다리게 한다. 원래 있던 20022번 sshd에는 영향이 없다.

</details>

**호스트의 다른 터미널에서** 별도의 컨테이너로 접속해 본다.

```bash
IP=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' agent-server)
docker run --rm --platform linux/amd64 agent-server:b4-1 bash -c "
for p in 20022 15034 8080; do
  timeout 3 bash -c \"</dev/tcp/$IP/\$p\" 2>/dev/null && echo \"\$p open\" || echo \"\$p blocked\"
done"
```

<details>
<summary><b>IP 확인과 임시 컨테이너 상세 설명</b> (눌러서 펼치기)</summary>

**`IP=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' agent-server)`**

1. 구성 요소별 상세 분석
   - `IP=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' agent-server)`: 괄호 안 명령의 출력을 변수 `IP`에 넣는다
   - `docker inspect` (검사하다): 컨테이너의 상세 정보를 출력한다
   - `-f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}'` (--format): 그중 필요한 값만 꺼낸다
     - `{{range .NetworkSettings.Networks}}`, `{{end}}`: 연결된 네트워크를 하나씩 살펴보며 그 사이의 내용을 실행한다
     - `{{.IPAddress}}`: 그 네트워크에서 쓰는 IP 주소다
   - `agent-server`: 대상 컨테이너의 이름이다
2. 전체 동작
   - `agent-server`의 IP 주소를 알아내 변수 `IP`에 넣는다.

```bash
docker run --rm --platform linux/amd64 agent-server:b4-1 bash -c "
for p in 20022 15034 8080; do
  timeout 3 bash -c \"</dev/tcp/$IP/\$p\" 2>/dev/null && echo \"\$p open\" || echo \"\$p blocked\"
done"
```

1. 구성 요소별 상세 분석
   - `docker run`: 새 컨테이너를 만들어 실행한다
   - `--rm` (Remove): 끝나면 컨테이너를 자동으로 지운다
   - `--platform linux/amd64`: 이미지와 같은 CPU 종류로 실행한다
   - `agent-server:b4-1`: 사용할 이미지다. 이미 만들어 둔 것을 다시 쓴다
   - `bash -c` (Command): bash를 띄워 큰따옴표 안의 반복문을 실행한다
2. 전체 동작
   - 임시 컨테이너를 하나 띄워 안쪽의 반복문을 실행하고 지운다. `agent-server`의 **바깥에서** 접속하기 위해서다.

**왜 다른 컨테이너에서 접속하는가?** UFW는 자기 자신에게 보내는 접속(`127.0.0.1`)을 막지 않는다. `agent-server` 안에서 시험하면 8080도 열린 것으로 나오므로, 바깥에서 접속해야 방화벽을 시험할 수 있다.

</details>

<details>
<summary><b>포트 접속 시험 상세 설명</b> (눌러서 펼치기)</summary>

**`timeout 3 bash -c "</dev/tcp/$IP/$p" 2>/dev/null && echo "$p open" || echo "$p blocked"`**

1. 구성 요소별 상세 분석
   - `timeout 3`: 3초 안에 끝나지 않으면 중단한다. UFW의 `deny`는 거절 응답 없이 버리므로, 없으면 오래 기다린다
   - `bash -c "</dev/tcp/$IP/$p"` (Command): bash를 하나 띄워 따옴표 안의 명령을 실행한다
   - `</dev/tcp/주소/포트`: 그 주소와 포트로 TCP 접속을 시도한다(아래 설명). bash의 기능이라 `bash -c`로 실행한다
   - `2>/dev/null`: 오류 출력(2)을 버린다. `/dev/null`은 쓴 내용을 모두 버리는 특수 파일이다
   - `&&` (And): 앞이 성공했을 때만 뒤를 실행한다
   - `echo "$p open"`, `echo "$p blocked"`: 글자를 화면에 출력한다. `$p`는 지금 시험하는 포트 번호로 바뀐다
   - `||` (Or): 앞이 실패했을 때만 뒤를 실행한다
2. 전체 동작
   - 포트마다 접속해 보고, 성공하면 `open`을, 실패하거나 3초가 지나면 `blocked`를 출력한다. `blocked`는 "접속되지 않았다"는 뜻이라 서비스가 꺼져 있어도 나온다. 그래서 앞에서 8080에 시험용 서비스를 먼저 띄웠다.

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

`<`를 빠뜨리면 bash가 `/dev/tcp/$IP/$p`라는 프로그램을 실행하려다 실패하므로, 포트가 열려 있어도 항상 `blocked`가 나온다. 또 bash의 기능이므로 Mac의 기본 셸인 zsh에서는 동작하지 않는다.

**`\"`와 `\$p`에 `\`를 붙이는 이유:** 큰따옴표 안의 변수는 호스트의 셸이 먼저 값으로 바꾼다. `$IP`는 호스트에서 구한 값이라 그대로 두고, `$p`는 컨테이너 안에서 정해지므로 `\`를 붙여 호스트가 바꾸지 않게 한다. `\"`는 바깥쪽 큰따옴표가 중간에 끝나지 않게 한다.

</details>

**결과**

```text
20022 open
15034 open
8080 blocked
```

**결과가 위와 다르면 어디가 빠졌는지 다음 표로 찾는다.** `blocked`가 **바로** 나오면 방화벽은 통과했지만 서비스가 없다는 뜻이고(거절), **3초 뒤에** 나오면 방화벽이 버렸다는 뜻이다(위의 표). 확인 명령은 따로 적지 않았으면 컨테이너 안에서 실행한다.

| 나온 결과 | 원인 | 확인 명령 | 해결 |
|---|---|---|---|
| 15034가 바로 `blocked` | `agent-app-linux-x86`이 실행되고 있지 않다. `start.sh`나 2.6을 하지 않았거나, 컨테이너를 재시작해 앱이 꺼진 경우다 | `ss -tlnp \| grep 15034` (아무것도 안 나옴) | 2.6을 실행하거나, 호스트에서 `docker exec agent-server /opt/agent-src/server/start.sh`를 실행한 뒤 다시 시험한다 |
| 앱은 실행 중인데 15034가 3초 뒤 `blocked` | 이 시험을 세 번 이상 반복해 앱의 대기열이 가득 찼다(아래 "두 번까지만 정확하다") | `ss -tlnp \| grep 15034` (앱이 나옴), 이 시험을 이미 두 번 이상 했는지 | 아래의 앱 재시작 명령을 실행한 뒤 다시 시험한다 |
| 20022가 바로 `blocked` | sshd가 실행되고 있지 않다. 컨테이너를 재시작하면 sshd가 사라진다 | `ss -tlnp \| grep 20022` (아무것도 안 나옴) | `/usr/sbin/sshd`를 실행하거나, 호스트에서 `docker exec agent-server /opt/agent-src/server/start.sh`를 실행한다 |
| 서비스는 실행 중인데 20022나 15034가 처음부터 3초 뒤 `blocked` | 그 포트의 허용 규칙이 없다 | `ufw status` (해당 포트의 `ALLOW IN` 줄이 없음) | 2.2의 설정 명령을 다시 실행한다 |
| 8080이 `open` | 방화벽이 꺼져 있어 허용하지 않은 포트도 통과한다 | `ufw status` (`Status: inactive`) | 2.2의 설정 명령을 다시 실행한다. 마지막 줄 `ufw --force enable`이 방화벽을 켠다 |
| 8080이 바로 `blocked` | 방화벽이 꺼져 있고 8080의 시험용 서비스도 없다. 결과는 맞아 보이지만 방화벽이 막은 것이 아니다 | `ufw status` (`Status: inactive`), `ss -tlnp \| grep 8080` (아무것도 안 나옴) | 방화벽을 켜고 `/usr/sbin/sshd -p 8080`을 실행한 뒤 다시 시험한다 |
| 세 포트 모두 바로 `blocked` | 변수 `IP`가 비어 있다. `agent-server`가 꺼져 있거나, `IP=` 줄을 다른 터미널에서 실행한 경우다 | 호스트에서 `echo $IP` (아무것도 안 나옴), `docker ps` (`agent-server`가 없음) | 컨테이너를 켜고 같은 터미널에서 `IP=` 줄부터 다시 실행한다 |

8080은 `blocked`가 **3초 뒤에** 나와야 방화벽이 막았다는 증거가 된다. 바로 나오면 방화벽과 관계없이 서비스가 없어서 실패한 것이다.

시험이 끝나면 **컨테이너 안에서** 시험용 서비스를 끈다.

```bash
pkill -f 'sshd.*-p 8080'
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`pkill -f 'sshd.*-p 8080'`**

1. 구성 요소별 상세 분석
   - `pkill` (Process Kill): 조건에 맞는 프로세스를 찾아 종료 신호를 보낸다
   - `-f` (--full): 프로그램 이름만이 아니라 실행한 명령 전체에서 찾는다
   - `'sshd.*-p 8080'`: 찾을 조건이다
     - `.*`: 사이에 무엇이 있어도 된다
2. 전체 동작
   - 실행한 명령에 `sshd`와 `-p 8080`이 함께 있는 프로세스만 종료한다. 20022번 sshd에는 `-p 8080`이 없으므로 남는다.

</details>

**이 시험은 앱을 실행한 뒤 두 번까지만 정확하다.** 제공된 앱은 들어온 접속을 꺼내 처리하지 않아 두 번 접속하면 대기열이 가득 찬다. 세 번째부터는 방화벽과 관계없이 `15034 blocked`로 나온다. 이때는 컨테이너 안에서 앱을 재시작한 뒤 다시 시험한다.

```bash
pkill -INT -n -x agent-app-linux; sleep 4
/opt/agent-src/server/4_app.sh
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`pkill -INT -n -x agent-app-linux; sleep 4`**

1. 구성 요소별 상세 분석
   - `pkill` (Process Kill): 조건에 맞는 프로세스를 찾아 신호를 보낸다
   - `-INT` (Interrupt): 보낼 신호다. Ctrl+C를 누른 것과 같다
   - `-n` (--newest): 가장 나중에 시작된 것, 즉 앱의 자식 프로세스를 고른다
   - `-x` (--exact): 이름이 정확히 같은 것만 찾는다
   - `agent-app-linux`: 찾을 이름이다. 리눅스는 프로세스 이름을 15자까지만 기억하므로 뒤의 `-x86`을 뺀다
   - `;`: 앞 명령의 성공과 관계없이 다음 명령을 실행한다
   - `sleep 4`: 4초 동안 기다린다
2. 전체 동작
   - 앱에 정상 종료를 요청하고, 종료될 시간을 준다.

**`/opt/agent-src/server/4_app.sh`**

1. 구성 요소별 상세 분석
   - `4_app.sh`: 2.6의 실행 명령을 담은 스크립트다
   - `/opt/agent-src/server/` (Optional, Source): 이미지에 넣어 둔 원본 스크립트 폴더다
2. 전체 동작
   - 앱을 다시 실행한다. 접속 대기열이 비워져 다시 시험할 수 있다.

</details>

</details>

**판정: 정상.** `Status: active`이고 기본 정책이 `deny (incoming)`이며, 허용 규칙은 두 포트뿐이다. 8080은 서비스가 떠 있는데도 차단됐다. 증거: [02_firewall.txt](docs/evidence/02_firewall.txt)

<details>
<summary><b>📂 참고: firewalld를 쓴다면</b></summary>

**firewalld를 쓴다면:** 같은 정책을 다음 명령으로 설정하고 확인한다. 이 과제에서는 UFW를 선택했으므로 실행하지 않았다. 두 도구를 함께 켜면 규칙이 충돌하므로 하나만 쓴다.

| 할 일 | UFW(사용) | firewalld(참고) |
|---|---|---|
| 포트 허용 | `ufw allow 20022/tcp` | `firewall-cmd --permanent --add-port=20022/tcp` |
| 적용 | `ufw --force enable` | `firewall-cmd --reload` |
| 활성 상태 확인 | `ufw status` | `firewall-cmd --state` |
| 허용 목록 확인 | `ufw status verbose` | `firewall-cmd --list-all` |

참고로 UFW의 기본 규칙(`/etc/ufw/before.rules`)에는 로컬 네트워크 탐색용 UDP 멀티캐스트(5353, 1900) 허용이 들어 있다. 직접 연 포트가 아니며, TCP로 허용된 포트는 위의 두 개뿐이다.

</details>

### 2.3 계정과 그룹

**요구사항**

| 계정 | 역할 | `agent-common` | `agent-core` | 권한을 주는 목적 |
|---|---|---|---|---|
| `agent-admin` | 운영/관리, cron 실행자 | ○ | ○ | 앱과 관제를 실행하고 키와 로그를 관리한다 |
| `agent-dev` | 개발/운영, monitor.sh 작성자 | ○ | ○ | 스크립트를 고치고 로그로 장애를 분석한다 |
| `agent-test` | QA/테스트 | ○ | ✕ | 공유 파일로 시험만 한다. 키와 로그는 필요 없다 |

- **`agent-common`:** 협업 그룹. 공유 폴더 `upload_files`를 함께 읽고 쓴다.
- **`agent-core`:** 운영 그룹. 키와 로그에 접근하고 관제 스크립트를 실행한다.

<details>
<summary><b>📂 설정 방법</b></summary>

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
<summary><b>그룹 만들기 상세 설명</b> (눌러서 펼치기)</summary>

**`groupadd -f agent-common`**

1. 구성 요소별 상세 분석
   - `groupadd` (Group Add): 그룹을 만든다
   - `-f` (--force): 이미 있어도 오류로 처리하지 않는다
   - `agent-common`: 만들 그룹의 이름이다
2. 전체 동작
   - `/etc/group`에 그룹을 추가한다. `agent-core`도 같은 방법으로 만든다.

</details>

<details>
<summary><b>계정 만들기 상세 설명</b> (눌러서 펼치기)</summary>

**`useradd -m -s /bin/bash agent-admin`**

1. 구성 요소별 상세 분석
   - `useradd` (User Add): 계정을 만든다
   - `-m` (--create-home): 홈 폴더(`/home/agent-admin`)도 만든다
   - `-s /bin/bash` (--shell): 로그인했을 때 쓸 셸이다. 빼면 기능이 적은 `/bin/sh`가 된다
   - `agent-admin`: 만들 계정의 이름이다
2. 전체 동작
   - `/etc/passwd`에 계정을 추가하고 홈 폴더 `/home/agent-admin`을 만든다. 계정과 이름이 같은 기본 그룹도 함께 생긴다. 비밀번호는 만들지 않으므로 비밀번호로는 로그인할 수 없다. 나머지 두 계정도 같다.

</details>

<details>
<summary><b>그룹에 계정 넣기 상세 설명</b> (눌러서 펼치기)</summary>

**`usermod -aG agent-common,agent-core agent-admin`**

1. 구성 요소별 상세 분석
   - `usermod` (User Modify): 계정의 설정을 바꾼다
   - `-a` (--append): 기존 보조 그룹에 더한다. 빼면 목록에 없는 기존 보조 그룹에서 빠진다
   - `-G` (--groups): 보조 그룹을 지정한다
   - `agent-common,agent-core`: 추가할 그룹이다. 쉼표로 잇고 공백은 넣지 않는다
   - `agent-admin`: 그룹에 넣을 계정이다
2. 전체 동작
   - 계정을 두 그룹에 넣는다. 그룹에 허용된 폴더와 파일에 접근할 수 있게 된다. `agent-test`는 `agent-common`에만 넣어 키와 로그에서 제외한다.

**순서:** 없는 그룹에는 계정을 넣을 수 없으므로 그룹 → 계정 → 소속 순으로 실행한다.

**기본 그룹과 보조 그룹:** `useradd`는 계정과 이름이 같은 기본 그룹을 함께 만든다(예: `agent-dev`). 새 파일은 보통 기본 그룹의 것이 된다. 보조 그룹은 추가로 소속된 그룹이며, 그 그룹에 허용된 파일에 접근할 수 있게 한다. 이미 로그인한 세션에는 다시 로그인해야 적용된다.

</details>

</details>

<details>
<summary><b>📂 확인 방법과 결과</b></summary>

**확인 명령**

```bash
id agent-admin; id agent-dev; id agent-test
getent group agent-common agent-core
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`id agent-admin; id agent-dev; id agent-test`**

1. 구성 요소별 상세 분석
   - `id` (Identity): 계정의 번호와 소속 그룹을 보여 준다
   - `agent-admin`: 확인할 계정이다
   - `;`: 앞 명령의 성공과 관계없이 다음 명령을 실행한다
   - `agent-dev`: 확인할 계정이다
   - `agent-test`: 확인할 계정이다
2. 전체 동작
   - 세 계정의 소속 그룹을 차례로 출력한다.

**`getent group agent-common agent-core`**

1. 구성 요소별 상세 분석
   - `getent` (Get Entries): 시스템의 목록에서 항목을 찾는다
   - `group`: 그룹 목록에서 찾는다. 계정 목록은 `passwd`이다
   - `agent-common agent-core`: 찾을 그룹이다
2. 전체 동작
   - 두 그룹의 정보와 소속 계정을 출력한다.

**결과 읽는 법**

- `uid`는 계정 번호, `gid`는 기본 그룹, `groups`는 소속된 모든 그룹이다.
- `agent-core:x:1001:agent-admin,agent-dev`는 `그룹 이름:비밀번호 자리:그룹 번호:소속 계정`이다.

`id`는 계정을 기준으로, `getent group`은 그룹을 기준으로 같은 관계를 확인한다. `agent-test`가 `agent-core`에 **없는지**는 두 번째가 한눈에 보인다.

</details>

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

</details>

**판정: 정상.** `agent-common`에는 세 계정이 모두 있고, `agent-core`에는 `agent-test`가 없다. 증거: [03_accounts.txt](docs/evidence/03_accounts.txt)

> **이제 2.1로 돌아가 SSH 로그인 시험을 한다.** `agent-admin` 계정이 생겼으므로 [2.1 SSH 설정](#21-ssh-설정)의 "실제 접속 시험" 명령(`ssh-keygen -q -t ed25519 -N '' -f /tmp/k`부터)을 실행한다. `agent-admin`은 접속되고 `root`는 거부되어야 한다. 끝나면 2.4로 넘어간다.

### 2.4 디렉토리 구조와 접근 권한

**요구사항**

| 경로 | 그룹 | 접근 |
|---|---|---|
| `$AGENT_HOME/upload_files` | `agent-common` | admin, dev, test 읽기/쓰기 |
| `$AGENT_HOME/api_keys` | `agent-core`만 | admin, dev 읽기/쓰기 |
| `/var/log/agent-app` | `agent-core`만 | admin, dev 읽기/쓰기 |

<details>
<summary><b>📂 설정 방법</b></summary>

**설정 명령**

```bash
# $AGENT_HOME = /home/agent-admin/agent-app (1.2에서 설정)

# 홈 디렉토리(/home/agent-admin) 통과 허용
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
<summary><b>홈 디렉토리(/home/agent-admin) 통과 허용 상세 설명</b> (눌러서 펼치기)</summary>

**`setfacl -m g:agent-common:--x /home/agent-admin`**

1. 구성 요소별 상세 분석
   - `setfacl` (Set File Access Control Lists): 파일이나 폴더의 확장 접근 권한(ACL)을 설정한다
   - `-m` (--modify): 기존 ACL을 모두 바꾸지 않고, 규칙을 추가하거나 수정한다
   - `g:agent-common:--x`: 권한을 줄 대상과 수준이다. 콜론(`:`)으로 세 부분을 나눈다
     - `g`: 대상이 그룹(Group)이다. 사용자는 u, 그 외는 o이다
     - `agent-common`: 권한을 받을 그룹의 이름이다
     - `--x`: 읽기(r)와 쓰기(w)는 주지 않고, 지나가기(x)만 준다
   - `/home/agent-admin`: 적용할 폴더다. 그 안의 `agent-app` 같은 폴더에는 적용되지 않는다
2. 전체 동작
   - `/home/agent-admin` 폴더에 "`agent-common` 그룹은 지나갈 수 있다"는 규칙을 하나 더한다. 이후 `agent-dev`가 `/home/agent-admin/agent-app/upload_files/a.txt`를 열면 리눅스는 경로의 폴더를 차례로 검사한다. `/home/agent-admin`에서 이 규칙을 찾아 통과시키고, 그 안의 `agent-app`과 `upload_files`는 각 폴더의 권한으로 다시 검사한다. `/home/agent-admin`의 목록을 보거나 그곳에 파일을 만드는 것은 여전히 거부된다.

**`/home/agent-admin`에 ACL이 왜 필요한가?** 공유 폴더 `upload_files`는 `/home/agent-admin` 안에 있다. 파일을 열려면 경로에 있는 **모든 폴더를 지나갈 권한**이 있어야 한다.

이 명령을 실행하기 전에 `agent-dev`가 `/home/agent-admin/agent-app/upload_files/a.txt`를 열려고 하면 다음과 같이 된다.

| 순서 | 지나갈 폴더 | 소유자 : 그룹 | 권한 | `agent-dev`에게 적용되는 권한 | 통과 |
|---|---|---|---|---|---|
| 1 | `/home` | `root` : `root` | `drwxr-xr-x` (755) | 그 외 사용자 `r-x` | ○ |
| 2 | **`/home/agent-admin`** | `agent-admin` : `agent-admin` | `drwxr-x---` (750) | 그 외 사용자 `---` | **✕ 막힘** |
| 3 | `/home/agent-admin/agent-app` | `agent-admin` : `agent-common` | `drwxr-x---` (750) | 그룹 `r-x` | 2번에서 막혀 오지 못함 |
| 4 | `/home/agent-admin/agent-app/upload_files` | `agent-admin` : `agent-common` | `drwxrws---` (2770) | 그룹 `rwx` | 2번에서 막혀 오지 못함 |

2번과 3번은 권한이 똑같이 750이지만 **그룹이 다르다.** `agent-dev`는 `agent-common` 그룹이라 3번에는 들어갈 수 있지만, 2번의 그룹 `agent-admin`에는 속하지 않아 막힌다. `agent-test`도 같다.

**명령을 실행하면 무엇이 달라지는가?** 2번 `/home/agent-admin`의 ACL에 `agent-common` 그룹의 통과 권한(`--x`)이 추가되어, `agent-dev`가 `a.txt`까지 갈 수 있다.

| 순서 | 지나갈 곳 | 실행 전 | 실행 후 |
|---|---|---|---|
| 1 | `/home` | ○ | ○ |
| 2 | **`/home/agent-admin`** | **✕** 그 외 사용자 `---` | **○** `agent-common` 그룹 `--x` |
| 3 | `/home/agent-admin/agent-app` | 오지 못함 | ○ 그룹 `r-x` |
| 4 | `/home/agent-admin/agent-app/upload_files` | 오지 못함 | ○ 그룹 `rwx` |
| 5 | `a.txt` | `Permission denied` | **내용이 보임** |

- **2번 폴더의 소유 그룹이 바뀐 것은 아니다.** 그룹은 여전히 `agent-admin`이고, "`agent-common` 그룹은 지나갈 수 있다"는 규칙 한 줄만 추가되었다.
- **2번은 길만 열어 준다.** `a.txt`를 실제로 읽을 수 있는 것은 3번, 4번과 `a.txt` 자체의 권한도 `agent-common` 그룹에 허용되어 있기 때문이다.

**왜 `chmod`가 아니라 ACL인가?** `chmod`는 소유자, 그룹 하나, 그 외 사용자에게만 권한을 줄 수 있다. 기존 권한은 그대로 두고 **다른 그룹을 하나 더** 추가하려면 ACL(접근 제어 목록)이 필요하다. `chmod o+x`로도 지나갈 수는 있지만, 그러면 서버의 모든 계정에 열린다.

**폴더에서 `r`, `w`, `x`의 뜻은 파일과 다르다.** 읽기와 쓰기는 주지 않고 `x`만 준 이유다.

| 권한 | 폴더에서의 뜻 | 여기서는 |
|---|---|---|
| `r` | 안에 무엇이 있는지 목록을 본다 | 주지 않음 |
| `w` | 안에 파일을 만들거나 지운다 | 주지 않음 |
| `x` | 안으로 지나간다 | **줌** |

**적용한 결과**를 `agent-dev`로 확인하면 다음과 같다. `agent-test`도 같다.

| 명령 | 적용 전 | 적용 후 |
|---|---|---|
| `cat /home/agent-admin/agent-app/upload_files/a.txt` | `Permission denied` | 읽을 수 있다 |
| `ls /home/agent-admin` | `Permission denied` | `Permission denied` |
| `touch /home/agent-admin/x` | `Permission denied` | `Permission denied` |

**지나갈 수 있는지 어떻게 확인하는가?** `ls -ld`로는 알 수 없다. 권한 끝에 ACL 규칙이 더 있다는 표시인 `+`만 붙고, 누구에게 무엇을 허용했는지는 나오지 않는다.

```text
실행 전: drwxr-x---  agent-admin agent-admin /home/agent-admin
실행 후: drwxr-x---+ agent-admin agent-admin /home/agent-admin
```

그래서 다음 세 명령을 쓴다.

**① 통과할 수 있는지 바로 묻기**

```bash
su - agent-dev -c "test -x /home/agent-admin && echo 통과 가능 || echo 통과 불가"
```

- `su - agent-dev -c "test -x /home/agent-admin && echo 통과 가능 || echo 통과 불가"` (Substitute User): `agent-dev` 계정으로 바꿔 따옴표 안의 명령만 실행한다. root는 항상 통과하므로 root로 확인하면 의미가 없다
- `test` (시험하다): 조건이 맞는지 검사한다. 맞으면 성공, 아니면 실패로 끝난다
- `-x` (Execute): 지금 계정에 `x` 권한이 있는지 본다. 폴더에서는 지나갈 수 있다는 뜻이다. ACL까지 계산한 결과다
- `&&` (And): 앞 명령이 성공했을 때만 뒤를 실행한다
- `||` (Or): 앞이 실패했을 때만 뒤를 실행한다
- 결과: `setfacl` 실행 전에는 `통과 불가`, 실행 후에는 `통과 가능`이 나온다

**② 어떤 규칙이 허용했는지 보기**

```bash
getfacl -p /home/agent-admin
```

- `getfacl` (Get File Access Control Lists): 파일이나 폴더의 ACL을 보여 준다
- `-p` (--absolute-names): 경로 맨 앞의 `/`를 빼지 않고 보여 준다
- 결과: `group:agent-common:--x` 줄이 통과를 허용한 규칙이다. 실행 전에는 이 줄이 없다

**③ 어느 폴더에서 막히는지 찾기**

```bash
su - agent-dev -c "namei -l /home/agent-admin/agent-app/upload_files/a.txt"
```

- `namei` (Name to Inode): 경로에 있는 폴더를 처음부터 하나씩 따라가며 보여 준다
- `-l` (--long): 폴더마다 권한, 소유자, 그룹을 함께 보여 준다
- 결과: 실행 전에는 아래처럼 `agent-admin` 폴더 안으로 들어가지 못해 그다음 `agent-app`에서 거부된다. 실행 후에는 `upload_files`까지 거부 없이 나온다. `a.txt`는 뒤의 접근 시험에서 만드는 파일이라, 아직 만들지 않았다면 마지막 줄에 `No such file or directory`가 나온다

```text
drwxr-xr-x root        root        /
drwxr-xr-x root        root        home
drwxr-x--- agent-admin agent-admin agent-admin
                                   agent-app - Permission denied
```

추가한 규칙을 없애려면 `setfacl -x g:agent-common /home/agent-admin`을 실행한다.

**주의:** 지나갈 수 있으면, 목록은 못 봐도 **이름을 아는 파일**은 그 파일의 권한에 따라 열 수 있다. 예를 들어 누구나 읽을 수 있는(`644`) `.bashrc`는 `agent-dev`도 읽을 수 있다. 그래서 `/home/agent-admin`에 비밀 파일을 둔다면 `600`으로 만들어야 한다. `.ssh`를 `700`으로 만드는 것도 같은 이유다.

</details>

<details>
<summary><b>디렉토리 생성 상세 설명</b> (눌러서 펼치기)</summary>

**`install -d -o agent-admin -g agent-common -m 750 $AGENT_HOME`**

1. 구성 요소별 상세 분석
   - `install`: 파일을 복사하거나 폴더를 만들면서 소유자와 권한까지 지정한다
   - `-d` (--directory): 파일 복사가 아니라 폴더를 만든다
   - `-o agent-admin` (--owner): 소유자를 지정한다
   - `-g agent-common` (--group): 그룹을 지정한다
   - `-m 750` (--mode): 권한이다
     - `7`: 소유자는 읽기(4) + 쓰기(2) + 들어가기(1)
     - `5`: 그룹은 읽기(4) + 들어가기(1)
     - `0`: 그 외는 없음
   - `$AGENT_HOME`: 만들 폴더다
2. 전체 동작
   - `mkdir`, `chown`, `chmod`를 차례로 실행한 것과 같다. 앱의 폴더인 `/home/agent-admin/agent-app`을 만들고, `agent-common` 그룹은 들어와 볼 수만 있게 한다. `bin`도 같은 방법으로 만들되 소유자는 `agent-dev`, 그룹은 `agent-core`이다.

**`install -d -o agent-admin -g agent-common -m 2770 $AGENT_HOME/upload_files`**

1. 구성 요소별 상세 분석
   - `install`: 파일을 복사하거나 폴더를 만들면서 소유자와 권한까지 지정한다
   - `-d` (--directory): 파일 복사가 아니라 폴더를 만든다
   - `-o agent-admin` (--owner): 소유자를 지정한다
   - `-g agent-common` (--group): 그룹을 지정한다
   - `-m 2770` (--mode): 앞에 숫자가 하나 더 있다
     - `2`: setgid(Set Group ID). 안에 만든 파일이 이 폴더의 그룹을 물려받는다
     - `770`: 소유자와 그룹은 모두, 그 외는 없음
   - `$AGENT_HOME/upload_files`: 만들 폴더다
2. 전체 동작
   - 공유 폴더를 만든다. `agent-dev`가 만든 파일의 그룹이 `agent-dev`가 아니라 `agent-common`이 되어 다른 계정도 함께 쓸 수 있다. `api_keys`와 로그 폴더는 그룹만 `agent-core`로 바꾼 것이다.

</details>

<details>
<summary><b>공유 폴더 ACL: agent-common 상세 설명</b> (눌러서 펼치기)</summary>

**`ACL=u::rwx,g::rwx,g:agent-common:rwx,m::rwx,o::---`**

1. 구성 요소별 상세 분석
   - `ACL=` (Access Control List): 같은 권한을 여러 번 쓰려고 만든 변수다
   - `u::rwx` (User): 폴더의 소유자는 모두 가능하다. 가운데가 비어 있으면 소유자라는 뜻이다
   - `g::rwx` (Group): 폴더의 소유 그룹은 모두 가능하다
   - `g:agent-common:rwx` (Group): 이름을 지정한 그룹도 모두 가능하다
   - `m::rwx` (Mask): 그룹과 ACL 항목에 줄 수 있는 권한의 최대치다
   - `o::---` (Other): 그 외 사용자는 아무것도 할 수 없다
2. 전체 동작
   - 권한 규칙 다섯 개를 쉼표로 이어 변수에 저장만 한다. 실제 적용은 다음 명령이 한다.

**`setfacl -m $ACL $AGENT_HOME/upload_files`**

1. 구성 요소별 상세 분석
   - `setfacl` (Set File Access Control Lists): 파일이나 폴더의 확장 접근 권한(ACL)을 설정한다
   - `-m` (--modify): 기존 ACL을 모두 바꾸지 않고, 규칙을 추가하거나 수정한다
   - `$ACL`: 위에서 저장한 규칙 다섯 개로 바뀐다
   - `$AGENT_HOME/upload_files`: 적용할 폴더다
2. 전체 동작
   - 공유 폴더 자체에 규칙을 적용한다. 누가 이 폴더에 들어와 파일을 만들고 지울 수 있는지 정해진다.

**`setfacl -d -m $ACL $AGENT_HOME/upload_files`**

1. 구성 요소별 상세 분석
   - `setfacl` (Set File Access Control Lists): 파일이나 폴더의 확장 접근 권한(ACL)을 설정한다
   - `-d` (--default): 폴더 자체가 아니라, 앞으로 안에 만들 파일이 물려받을 기본 규칙을 설정한다
   - `-m` (--modify): 기존 ACL을 모두 바꾸지 않고, 규칙을 추가하거나 수정한다
   - `$ACL`: 앞에서 변수에 저장한 규칙 다섯 개로 바뀐다
   - `$AGENT_HOME/upload_files`: 적용할 폴더다
2. 전체 동작
   - 이후 폴더 안에 파일이 생길 때마다 이 규칙이 자동으로 붙는다. 만든 사람의 `umask`가 그룹의 쓰기를 빼는 값이어도 다른 계정이 수정할 수 있다.

</details>

<details>
<summary><b>보안 폴더 ACL: agent-core 상세 설명</b> (눌러서 펼치기)</summary>

**`ACL=u::rwx,g::rwx,g:agent-core:rwx,m::rwx,o::---`**

1. 구성 요소별 상세 분석
   - `ACL=` (Access Control List): 같은 권한을 여러 번 쓰려고 만든 변수다
   - `u::rwx` (User): 폴더의 소유자는 모두 가능하다. 가운데가 비어 있으면 소유자라는 뜻이다
   - `g::rwx` (Group): 폴더의 소유 그룹은 모두 가능하다
   - `g:agent-core:rwx` (Group): 이름을 지정한 그룹도 모두 가능하다. 공유 폴더와 달리 `agent-core`다
   - `m::rwx` (Mask): 그룹과 ACL 항목에 줄 수 있는 권한의 최대치다
   - `o::---` (Other): 그 외 사용자는 아무것도 할 수 없다
2. 전체 동작
   - 변수 `ACL`의 값을 보안 폴더용 규칙으로 바꾼다. 앞에서 공유 폴더에 이미 적용한 ACL은 바뀌지 않는다.

**`setfacl -m $ACL $AGENT_HOME/api_keys /var/log/agent-app`**

1. 구성 요소별 상세 분석
   - `setfacl` (Set File Access Control Lists): 파일이나 폴더의 확장 접근 권한(ACL)을 설정한다
   - `-m` (--modify): 기존 ACL을 모두 바꾸지 않고, 규칙을 추가하거나 수정한다
   - `$ACL`: 앞에서 변수에 저장한 규칙 다섯 개로 바뀐다
   - `$AGENT_HOME/api_keys /var/log/agent-app`: 적용할 폴더 두 개다. 공백으로 나눠 적으면 한 번에 처리한다
2. 전체 동작
   - 키 폴더와 로그 폴더를 소유자와 `agent-core` 그룹만 쓸 수 있게 한다. `agent-test`는 `agent-core`가 아니므로 "그 외 사용자"(`o::---`)로 취급되어 거부된다.

**`setfacl -d -m $ACL $AGENT_HOME/api_keys /var/log/agent-app`**

1. 구성 요소별 상세 분석
   - `setfacl` (Set File Access Control Lists): 파일이나 폴더의 확장 접근 권한(ACL)을 설정한다
   - `-d` (--default): 폴더 자체가 아니라, 앞으로 안에 만들 파일이 물려받을 기본 규칙을 설정한다
   - `-m` (--modify): 기존 ACL을 모두 바꾸지 않고, 규칙을 추가하거나 수정한다
   - `$ACL`: 앞에서 변수에 저장한 규칙 다섯 개로 바뀐다
   - `$AGENT_HOME/api_keys`: 적용할 첫 번째 폴더다
   - `/var/log/agent-app`: 적용할 두 번째 폴더다
2. 전체 동작
   - 앞으로 두 폴더 안에 만들 키와 로그 파일도 같은 규칙을 물려받게 한다. 그래서 `agent-admin`이 만든 로그를 `agent-dev`도 읽고 쓸 수 있다.

</details>

디렉토리마다 접근 목적과 피해가 다르므로 나누어 관리한다.

| 디렉토리 | 접근 목적 | 잘못 열려 있을 때의 피해 |
|---|---|---|
| `upload_files` | 세 계정의 협업 | 작다. 모두가 쓰는 파일이다 |
| `api_keys` | 앱 인증. 거의 바뀌지 않고 읽기만 한다 | **유출**: 다른 사람이 키로 서비스를 쓴다 |
| `/var/log/agent-app` | 장애 분석. 계속 추가로 쓴다 | **변조**: 장애나 침입의 흔적을 지울 수 있다 |

키와 로그는 허용 그룹이 같지만 폴더를 분리했다. 로그를 압축·삭제하는 작업이 키 파일을 건드리지 않고, 나중에 로그만 다른 팀에 열어 주더라도 키는 그대로 보호된다.

</details>

<details>
<summary><b>📂 확인 방법과 결과</b></summary>

**확인 명령**

```bash
ls -ld $AGENT_HOME $AGENT_HOME/* /var/log/agent-app
getfacl -p $AGENT_HOME/api_keys
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`ls -ld $AGENT_HOME $AGENT_HOME/* /var/log/agent-app`**

1. 구성 요소별 상세 분석
   - `ls` (List): 파일 목록을 보여 준다
   - `-l` (Long): 권한, 소유자, 그룹까지 자세히 보여 준다
   - `-d` (--directory): 폴더 안이 아니라 폴더 자체의 정보를 보여 준다
   - `$AGENT_HOME`: 확인할 폴더다
   - `$AGENT_HOME/*`: `$AGENT_HOME` 안의 모든 항목이다. 셸이 실제 이름들로 바꿔 준다
   - `/var/log/agent-app`: 확인할 폴더다
2. 전체 동작
   - 설정한 폴더들의 권한, 소유자, 그룹을 한 줄씩 보여 준다.

**`getfacl -p $AGENT_HOME/api_keys`**

1. 구성 요소별 상세 분석
   - `getfacl` (Get File Access Control Lists): ACL의 내용을 보여 준다
   - `-p` (--absolute-names): 경로 맨 앞의 `/`를 빼지 않고 출력한다
   - `$AGENT_HOME/api_keys`: 확인할 폴더다
2. 전체 동작
   - `ls`에는 `+`로만 표시되는 ACL 규칙을 모두 펼쳐 보여 준다.

**`drwxrws---+` 읽는 법**

| 글자 | 뜻 |
|---|---|
| `d` | 폴더 |
| `rwx` | 소유자: 읽기, 쓰기, 들어가기 |
| `rws` | 그룹: 읽기, 쓰기, 들어가기. `s`는 setgid로, 안에 만든 파일이 이 폴더의 그룹을 물려받는다 |
| `---` | 그 외 사용자: 아무것도 할 수 없다 |
| `+` | ACL이 더 설정되어 있다 |

**`s`(setgid, Set Group ID)의 뜻:** 그룹 칸의 `x` 자리에 `s`가 있으면 setgid가 켜진 것이다. 폴더에 setgid가 있으면 그 안에 새로 만드는 파일의 그룹이 **만든 사람의 기본 그룹이 아니라 폴더의 그룹**으로 정해진다. 설정 명령 `install -d -o agent-admin -g agent-core -m 2770 $AGENT_HOME/api_keys`의 `-m 2770`에서 맨 앞 `2`가 setgid이고, 뒤의 `770`이 `rwxrwx---`이다.

| 폴더(그룹 `agent-core`)의 setgid | `agent-dev`가 파일을 만들면 파일의 그룹은 | 결과 |
|---|---|---|
| 없음 | `agent-dev` (자기 기본 그룹) | 같은 팀의 `agent-admin`이 그룹 권한으로 고칠 수 없다 |
| 있음 (`s`) | `agent-core` (폴더의 그룹) | 누가 만들었든 `agent-core` 그룹이면 고칠 수 있다 |

소문자 `s`는 setgid와 그룹의 들어가기 권한(`x`)이 함께 켜진 상태로 정상이다. 대문자 `S`는 setgid는 켜졌지만 `x`가 없는 상태다. 그룹이 폴더 안으로 들어갈 수 없으므로 대개 설정 실수다.

**`+`(ACL, Access Control List)의 뜻:** 기본 권한(소유자, 그룹 하나, 그 외) 말고 **추가 권한 규칙**이 붙어 있다는 표시다. 이 폴더에서는 `setfacl`로 넣은 `group:agent-core:rwx`와 `default:` 규칙이다. `ls -l`은 `+`만 붙일 뿐 규칙의 내용은 보여 주지 않으므로 위의 `getfacl`로 확인한다. `+`가 있으면 `ls -l`의 그룹 칸(`rws`)은 그룹의 실제 권한이 아니라 **mask**(그룹과 ACL 항목이 받을 수 있는 권한의 최대치)를 보여 준다. 그래서 정확한 권한은 항상 `getfacl`로 본다.

**`getfacl` 결과 읽는 법:** `default:`로 시작하지 않는 줄은 **이 폴더**의 권한이고, `default:` 줄은 **앞으로 안에 만들 파일**이 물려받을 권한이다. `mask`는 그룹과 ACL에 줄 수 있는 권한의 최대치이고, `flags: -s-`는 setgid가 켜져 있다는 뜻이다.

</details>

**결과**

```text
$ ls -ld $AGENT_HOME $AGENT_HOME/* /var/log/agent-app
drwxr-x---  1 agent-admin agent-common 46 Dec 15 12:24 /home/agent-admin/agent-app
drwxrws---+ 1 agent-admin agent-core    0 Dec 15 12:24 /home/agent-admin/agent-app/api_keys
drwxr-x---  1 agent-dev   agent-core    0 Dec 15 12:24 /home/agent-admin/agent-app/bin
drwxrws---+ 1 agent-admin agent-common  0 Dec 15 12:24 /home/agent-admin/agent-app/upload_files
drwxrws---+ 1 agent-admin agent-core    0 Dec 15 12:23 /var/log/agent-app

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

<details>
<summary><b>공유 폴더 접근 시험 상세 설명</b> (눌러서 펼치기)</summary>

**`su - agent-dev -c "echo hello > $AGENT_HOME/upload_files/a.txt"`**

1. 구성 요소별 상세 분석
   - `su` (Substitute User): 다른 계정으로 바꾼다
   - `-` (--login): 그 계정으로 새로 로그인한 것처럼 환경을 준비한다. 그래야 `/etc/profile.d/`의 환경 변수가 적용된다
   - `agent-dev`: 바꿀 계정이다
   - `-c` (--command): 큰따옴표 안의 명령만 실행하고 돌아온다
   - `echo`: 뒤의 글자를 화면에 출력한다
   - `hello`: 파일에 쓸 글자다
   - `>`: 출력을 화면 대신 파일에 저장한다. 파일이 있으면 덮어쓴다
   - `$AGENT_HOME/upload_files/a.txt`: 저장할 파일이다
2. 전체 동작
   - `agent-dev`가 공유 폴더에 파일을 만들 수 있는지 본다. 성공하면 아무것도 출력되지 않는다.

**`su - agent-test -c "echo world >> $AGENT_HOME/upload_files/a.txt && cat $AGENT_HOME/upload_files/a.txt"`**

1. 구성 요소별 상세 분석
   - `su` (Substitute User): 다른 계정으로 바꾼다
   - `-` (--login): 그 계정으로 새로 로그인한 것처럼 환경을 준비한다. 그래야 `/etc/profile.d/`의 환경 변수가 적용된다
   - `agent-test`: 바꿀 계정이다. `agent-core`에 속하지 않는 시험 담당 계정이다
   - `-c` (--command): 뒤의 명령만 실행하고 돌아온다
   - `echo`: 뒤의 글자를 화면에 출력한다
   - `world`: 파일에 추가할 글자다
   - `>>`: 기존 내용을 두고 파일 끝에 추가한다
   - `$AGENT_HOME/upload_files/a.txt`: 앞에서 `agent-dev`가 만든 파일이다
   - `&&` (And): 앞 명령이 성공했을 때만 뒤 명령을 실행한다
   - `cat` (Concatenate): 파일이나 입력받은 내용을 그대로 출력한다
   - `$AGENT_HOME/upload_files/a.txt`: 출력할 파일이다
2. 전체 동작
   - `agent-test`가 **다른 계정이 만든 파일**을 고칠 수 있는지 본다. `hello`와 `world`가 모두 나오면 성공이다.

</details>

<details>
<summary><b>보안 폴더 접근 시험 상세 설명</b> (눌러서 펼치기)</summary>

**`su - agent-dev -c "touch $AGENT_HOME/api_keys/t /var/log/agent-app/t && echo dev-write-OK; rm $AGENT_HOME/api_keys/t /var/log/agent-app/t"`**

1. 구성 요소별 상세 분석
   - `su` (Substitute User): 다른 계정으로 바꾼다
   - `-` (--login): 그 계정으로 새로 로그인한 것처럼 환경을 준비한다. 그래야 `/etc/profile.d/`의 환경 변수가 적용된다
   - `agent-dev`: 바꿀 계정이다. `agent-common`과 `agent-core`에 모두 속한다
   - `-c` (--command): 뒤의 명령만 실행하고 돌아온다
   - `touch` (만지다): 파일의 수정 시각을 바꾼다. 파일이 없으면 빈 파일을 만든다
   - `$AGENT_HOME/api_keys/t`: 키 폴더에 만들 시험용 파일이다
   - `/var/log/agent-app/t`: 로그 폴더에 만들 시험용 파일이다
   - `&&` (And): 앞 명령이 성공했을 때만 뒤 명령을 실행한다
   - `echo`: 뒤의 글자를 화면에 출력한다
   - `dev-write-OK`: 성공했을 때 출력할 글자다
   - `;`: 앞 명령의 성공과 관계없이 다음 명령을 실행한다
   - `rm` (Remove): 앞에서 만든 두 시험용 파일을 지운다
2. 전체 동작
   - `agent-dev`가 키와 로그 폴더에 쓸 수 있는지 보고 흔적을 지운다.

**`su - agent-test -c "ls $AGENT_HOME/api_keys"`**

1. 구성 요소별 상세 분석
   - `su` (Substitute User): 다른 계정으로 바꾼다
   - `-` (--login): 그 계정으로 새로 로그인한 것처럼 환경을 준비한다. 그래야 `/etc/profile.d/`의 환경 변수가 적용된다
   - `agent-test`: 바꿀 계정이다. `agent-core`에 속하지 않는 시험 담당 계정이다
   - `-c` (--command): 뒤의 명령만 실행하고 돌아온다
   - `ls` (List): 파일 목록을 보여 준다
   - `$AGENT_HOME/api_keys`: 확인할 폴더다
2. 전체 동작
   - `agent-test`가 키 폴더를 볼 수 없는지 확인한다. 다음 두 줄도 로그 폴더의 목록 보기와 파일 만들기를 시험한다. 세 줄 모두 `Permission denied`가 나와야 정상이다.

</details>

<details>
<summary><b>시험 파일 정리 상세 설명</b> (눌러서 펼치기)</summary>

**`rm $AGENT_HOME/upload_files/a.txt`**

1. 구성 요소별 상세 분석
   - `rm` (Remove): 파일을 지운다
   - `$AGENT_HOME/upload_files/a.txt`: 지울 파일이다
2. 전체 동작
   - 공유 폴더에 만든 시험용 파일을 정리한다.

</details>

<details>
<summary><b>계정을 바꿔 시험하는 이유</b> (눌러서 펼치기)</summary>

**왜 계정을 바꿔서 시험하는가?** root는 대부분의 권한 검사를 받지 않는다. root로 시험하면 모두 성공하므로 설정이 맞는지 알 수 없다.

**왜 실패하는 명령도 실행하는가?** 허용할 계정이 되는 것만 보면 모두에게 열려 있어도 알아채지 못한다. `agent-test`의 명령 세 개는 `Permission denied`가 나와야 정상이다.

</details>

```text
$ su - agent-dev -c "echo hello > $AGENT_HOME/upload_files/a.txt"   (출력 없음 = 성공)

$ su - agent-test -c "echo world >> $AGENT_HOME/upload_files/a.txt && cat $AGENT_HOME/upload_files/a.txt"
hello
world

$ su - agent-dev -c "touch $AGENT_HOME/api_keys/t /var/log/agent-app/t && echo dev-write-OK; rm $AGENT_HOME/api_keys/t /var/log/agent-app/t"
dev-write-OK

$ su - agent-test -c "ls $AGENT_HOME/api_keys"
ls: cannot open directory '/home/agent-admin/agent-app/api_keys': Permission denied

$ su - agent-test -c "ls /var/log/agent-app"
ls: cannot open directory '/var/log/agent-app': Permission denied

$ su - agent-test -c "touch /var/log/agent-app/t"
touch: cannot touch '/var/log/agent-app/t': Permission denied
```

세 계정으로 모든 폴더를 확인한 결과를 정책의 이유와 함께 정리하면 다음과 같다([15_checks.txt](docs/evidence/15_checks.txt)).

| 폴더 | admin | dev | test | 이렇게 정한 이유 |
|---|---|---|---|---|
| `upload_files` | 읽기/쓰기 | 읽기/쓰기 | 읽기/쓰기 | 협업 파일이므로 모두 쓴다 |
| `api_keys` | 읽기/쓰기 | 읽기/쓰기 | **거부** | 시험에 키가 필요 없으므로 유출 경로를 줄인다 |
| `/var/log/agent-app` | 읽기/쓰기 | 읽기/쓰기 | **거부** | 운영 기록의 변조를 막는다 |

</details>

**판정: 정상.** `agent-dev`가 만든 공유 파일을 `agent-test`가 수정할 수 있다. 보안 폴더 두 곳은 `agent-dev`는 쓸 수 있고 `agent-test`는 모두 거부된다. 증거: [04_permissions.txt](docs/evidence/04_permissions.txt)(접근 시험 15개 항목)

### 2.5 환경 변수와 키 파일

**요구사항**

- 환경 변수 `AGENT_HOME`, `AGENT_PORT`, `AGENT_UPLOAD_DIR`, `AGENT_KEY_PATH`, `AGENT_LOG_DIR`을 설정한다.
- `$AGENT_HOME/api_keys/t_secret.key`에 `agent_api_key_test` 한 줄을 저장한다.

<details>
<summary><b>📂 설정 방법 1: 환경 변수</b></summary>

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

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

```bash
cat > /etc/profile.d/agent-app.sh <<'EOF'
export AGENT_HOME=/home/agent-admin/agent-app
export AGENT_PORT=15034
export AGENT_UPLOAD_DIR=$AGENT_HOME/upload_files
export AGENT_KEY_PATH=$AGENT_HOME/api_keys/t_secret.key
export AGENT_LOG_DIR=/var/log/agent-app
EOF
```

1. 구성 요소별 상세 분석
   - `cat` (Concatenate): 파일이나 입력받은 내용을 그대로 출력한다
   - `>`: 출력을 화면 대신 파일에 저장한다. 파일이 있으면 덮어쓴다
   - `/etc/profile.d/` (Profile Directory): 로그인할 때 자동으로 읽는 설정을 모아 두는 폴더다
   - `<<'EOF'` (End Of File): `EOF`만 적힌 줄이 나올 때까지를 입력으로 쓴다. 작은따옴표로 감싸면 내용의 `$`를 변수로 바꾸지 않는다
   - `export 이름=값` (내보내다): 변수를 만들고, 셸이 실행하는 프로그램에도 전달한다
2. 전체 동작
   - 변수 5개를 정하는 파일을 만든다. 만든 순간이 아니라 **다음에 로그인할 때** 이 파일이 실행되어 변수가 생긴다. 모든 계정이 읽는 위치라 세 계정에 같은 값이 적용된다.

**`chmod 644 /etc/profile.d/agent-app.sh`**

1. 구성 요소별 상세 분석
   - `chmod` (Change Mode): 파일의 권한(mode)을 바꾼다
   - `644`: 소유자, 그룹, 그 외 순서의 권한이다. 소유자는 읽기(4) + 쓰기(2), 나머지는 읽기(4)만 한다
   - `/etc/profile.d/agent-app.sh`: 권한을 바꿀 파일이다
2. 전체 동작
   - 모든 계정이 로그인할 때 읽을 수 있고, 고치는 것은 root만 할 수 있게 한다.

| 변수 | 뜻 |
|---|---|
| `AGENT_HOME` | 앱이 설치된 폴더 |
| `AGENT_PORT` | 앱이 접속을 받는 포트 |
| `AGENT_UPLOAD_DIR` | 공유 폴더(directory) |
| `AGENT_KEY_PATH` | 키 파일의 경로. 앱을 실행할 때는 폴더 경로로 바꿔 넘긴다(1.4) |
| `AGENT_LOG_DIR` | 로그 폴더 |

</details>

`/etc/profile.d/`의 `.sh` 파일은 로그인할 때 자동으로 읽히므로 모든 계정에 같은 값이 적용된다. `export`가 있어야 셸에서 실행한 프로그램에도 값이 전달된다. 경로와 포트를 코드 밖에 두면 프로그램을 고치지 않고 환경에 맞게 바꿀 수 있다.

</details>

<details>
<summary><b>📂 설정 방법 2: 키 파일</b></summary>

**설정 명령 – 키 파일**

```bash
echo 'agent_api_key_test' > $AGENT_HOME/api_keys/t_secret.key
chown agent-admin:agent-core $AGENT_HOME/api_keys/t_secret.key
chmod 660 $AGENT_HOME/api_keys/t_secret.key
ln -sfn t_secret.key $AGENT_HOME/api_keys/secret.key
chown -h agent-admin:agent-core $AGENT_HOME/api_keys/secret.key
```

<details>
<summary><b>키 파일 만들기와 권한 상세 설명</b> (눌러서 펼치기)</summary>

**`echo 'agent_api_key_test' > $AGENT_HOME/api_keys/t_secret.key`**

1. 구성 요소별 상세 분석
   - `echo`: 뒤의 글자를 화면에 출력한다
   - `'agent_api_key_test'`: 저장할 키다. 과제가 정한 값이다
   - `>`: 출력을 화면 대신 파일에 저장한다. 파일이 있으면 덮어쓴다
   - `t_secret.key`: 과제가 정한 키 파일의 이름이다
2. 전체 동작
   - 키 한 줄이 담긴 파일을 만든다. root로 실행했으므로 이 시점의 소유자는 root이다.

**`chown agent-admin:agent-core $AGENT_HOME/api_keys/t_secret.key`**

1. 구성 요소별 상세 분석
   - `chown` (Change Owner): 소유자를 바꾼다
   - `agent-admin:agent-core`: `소유자:그룹`이다
   - `$AGENT_HOME/api_keys/t_secret.key`: 소유자를 바꿀 파일이다
2. 전체 동작
   - 파일을 앱 실행 계정인 `agent-admin`과 `agent-core` 그룹에 넘긴다.

**`chmod 660 $AGENT_HOME/api_keys/t_secret.key`**

1. 구성 요소별 상세 분석
   - `chmod` (Change Mode): 파일의 권한(mode)을 바꾼다
   - `660`: 소유자와 그룹은 읽기(4) + 쓰기(2), 그 외는 없음(0)이다
   - `$AGENT_HOME/api_keys/t_secret.key`: 권한을 바꿀 파일이다
2. 전체 동작
   - 키를 `agent-admin`과 `agent-core` 그룹만 읽고 쓸 수 있게 한다.

</details>

<details>
<summary><b>링크 만들기 상세 설명</b> (눌러서 펼치기)</summary>

**`ln -sfn t_secret.key $AGENT_HOME/api_keys/secret.key`**

1. 구성 요소별 상세 분석
   - `ln` (Link): 파일을 가리키는 링크를 만든다
   - `-s` (--symbolic): 원본의 이름을 가리키는 바로가기를 만든다
   - `-f` (--force): 같은 이름이 이미 있으면 바꾼다
   - `-n` (--no-dereference): 기존 링크가 폴더를 가리켜도 그 안이 아니라 링크 자체를 바꾼다
   - `$AGENT_HOME/api_keys/secret.key`: 만들 링크다
   - `t_secret.key`: 원본이다. 링크와 같은 폴더에 있어 이름만 적는다
2. 전체 동작
   - 앱이 `secret.key`를 열면 리눅스가 `t_secret.key`로 안내한다. 과제가 정한 파일 이름과 앱이 찾는 이름이 달라서 필요하다(1.4).

**`chown -h agent-admin:agent-core $AGENT_HOME/api_keys/secret.key`**

1. 구성 요소별 상세 분석
   - `chown` (Change Owner): 파일의 소유자와 그룹을 바꾼다
   - `-h` (--no-dereference): 링크가 가리키는 원본이 아니라 링크 자체에 적용한다
   - `agent-admin:agent-core`: `소유자:그룹`이다
   - `$AGENT_HOME/api_keys/secret.key`: 소유자를 바꿀 링크다
2. 전체 동작
   - 링크의 소유자를 원본과 같게 맞춘다. `-h`가 없으면 이미 바꾼 원본이 다시 바뀌고 링크는 root 소유로 남는다.

</details>

</details>

<details>
<summary><b>📂 확인 방법과 결과</b></summary>

**확인 명령**

```bash
su - agent-admin -c 'env | grep ^AGENT_'
ls -l $AGENT_HOME/api_keys
su - agent-admin -c 'cat $AGENT_KEY_PATH; wc -l < $AGENT_KEY_PATH'
su - agent-test -c 'cat $AGENT_KEY_PATH'
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`su - agent-admin -c 'env | grep ^AGENT_'`**

1. 구성 요소별 상세 분석
   - `su` (Substitute User): 다른 계정으로 바꾼다
   - `-` (--login): 그 계정으로 새로 로그인한 것처럼 환경을 준비한다. 그래야 `/etc/profile.d/`의 환경 변수가 적용된다
   - `agent-admin`: 바꿀 계정이다. 앱과 관제를 실행하는 운영 계정이다
   - `-c` (--command): 뒤의 명령만 실행하고 돌아온다
   - `env` (Environment): 모든 환경 변수를 출력한다
   - `|` (Pipe): 앞 명령의 출력을 뒤 명령의 입력으로 넘긴다
   - `grep` (Global Regular Expression Print): 조건에 맞는 줄만 출력한다
   - `^AGENT_`: 찾을 조건이다. `^`는 줄의 맨 앞이므로 `AGENT_`로 시작하는 줄만 남긴다
2. 전체 동작
   - 환경 변수 중 `AGENT_`로 시작하는(`^`) 것만 골라, `agent-admin`이 로그인했을 때 변수 5개가 실제로 적용되는지 확인한다.

**`ls -l $AGENT_HOME/api_keys`**

1. 구성 요소별 상세 분석
   - `ls` (List): 파일 목록을 보여 준다
   - `-l` (Long): 권한, 소유자, 그룹, 크기까지 자세히 보여 준다
   - `$AGENT_HOME/api_keys`: 확인할 폴더다
2. 전체 동작
   - 키 파일의 권한과 링크를 확인한다. `secret.key -> t_secret.key`는 앞이 뒤를 가리키는 링크라는 뜻이다.

**`su - agent-admin -c 'cat $AGENT_KEY_PATH; wc -l < $AGENT_KEY_PATH'`**

1. 구성 요소별 상세 분석
   - `su` (Substitute User): 다른 계정으로 바꾼다
   - `-` (--login): 그 계정으로 새로 로그인한 것처럼 환경을 준비한다. 그래야 `/etc/profile.d/`의 환경 변수가 적용된다
   - `agent-admin`: 바꿀 계정이다. 앱과 관제를 실행하는 운영 계정이다
   - `-c` (--command): 뒤의 명령만 실행하고 돌아온다
   - `cat` (Concatenate): 파일이나 입력받은 내용을 그대로 출력한다
   - `$AGENT_KEY_PATH`: 읽을 파일이다. 키 파일의 경로로 바뀐다
   - `;`: 앞 명령의 성공과 관계없이 다음 명령을 실행한다
   - `wc` (Word Count): 줄, 단어, 글자 수를 센다
   - `-l` (--lines): 줄 수만 센다
   - `<`: 파일의 내용을 입력으로 넘긴다. 그래서 파일 이름 없이 숫자만 나온다
   - `$AGENT_KEY_PATH`: 줄 수를 셀 파일이다
2. 전체 동작
   - 키의 내용과 줄 수를 확인한다. 내용이 맞고 `1`이 나와야 한다.

**`su - agent-test -c 'cat $AGENT_KEY_PATH'`**

1. 구성 요소별 상세 분석
   - `su` (Substitute User): 다른 계정으로 바꾼다
   - `-` (--login): 그 계정으로 새로 로그인한 것처럼 환경을 준비한다. 그래야 `/etc/profile.d/`의 환경 변수가 적용된다
   - `agent-test`: 바꿀 계정이다. `agent-core`에 속하지 않는 시험 담당 계정이다
   - `-c` (--command): 뒤의 명령만 실행하고 돌아온다
   - `cat` (Concatenate): 파일이나 입력받은 내용을 그대로 출력한다
   - `$AGENT_KEY_PATH`: 읽을 파일이다. 키 파일의 경로로 바뀐다
2. 전체 동작
   - 권한 없는 계정이 키를 읽지 못하는지 확인한다. `Permission denied`가 나와야 정상이다.

**작은따옴표를 쓰는 이유:** 작은따옴표 안의 `$AGENT_KEY_PATH`는 root의 셸이 건드리지 않고 그대로 넘겨, 바꾼 계정의 셸이 값으로 바꾼다. 그래서 **그 계정에 변수가 적용됐는지**까지 확인된다. 큰따옴표를 쓰면 root의 셸이 먼저 바꾸는데, root에는 이 변수가 없어 빈 값이 된다.

</details>

**결과**

```text
$ su - agent-admin -c 'env | grep ^AGENT_'
AGENT_UPLOAD_DIR=/home/agent-admin/agent-app/upload_files
AGENT_PORT=15034
AGENT_KEY_PATH=/home/agent-admin/agent-app/api_keys/t_secret.key
AGENT_HOME=/home/agent-admin/agent-app
AGENT_LOG_DIR=/var/log/agent-app

$ ls -l $AGENT_HOME/api_keys
lrwxrwxrwx  1 agent-admin agent-core 12 Dec 15 12:24 secret.key -> t_secret.key
-rw-rw----+ 1 agent-admin agent-core 19 Dec 15 12:24 t_secret.key

$ su - agent-admin -c 'cat $AGENT_KEY_PATH; wc -l < $AGENT_KEY_PATH'
agent_api_key_test
1

$ su - agent-test -c 'cat $AGENT_KEY_PATH'
cat: /home/agent-admin/agent-app/api_keys/t_secret.key: Permission denied
```

</details>

**판정: 정상.** 변수 5개가 요구한 값과 같다. 키 파일은 지정한 내용 한 줄이며 `agent-test`는 읽을 수 없다. 증거: [05_app.txt](docs/evidence/05_app.txt)

### 2.6 앱 실행

**요구사항**

- 일반 계정으로 실행한다(root 실행 금지).
- Boot Sequence 5단계가 모두 `[OK]`이고 마지막에 `Agent READY`가 출력된다.
- 앱이 `0.0.0.0:15034`에서 LISTEN 상태가 된다.

<details>
<summary><b>📂 설정 방법</b></summary>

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

**`install -o agent-admin -g agent-core -m 750 /opt/agent-src/app/agent-app-linux-x86 $AGENT_HOME/`**

1. 구성 요소별 상세 분석
   - `install`: 파일을 복사하거나 폴더를 만들면서 소유자와 권한까지 지정한다
   - `-o agent-admin` (--owner): 소유자를 지정한다
   - `-g agent-core` (--group): 그룹을 지정한다
   - `-m 750` (--mode): 권한이다
     - `7`: 소유자는 읽기(4) + 쓰기(2) + 실행(1)
     - `5`: 그룹은 읽기(4) + 실행(1)
     - `0`: 그 외는 없음
   - `$AGENT_HOME/`: 복사할 위치다
   - `/opt/agent-src/app/agent-app-linux-x86`: 복사할 원본이다
2. 전체 동작
   - 이미지에 보관한 앱을 실제 실행할 위치로 복사하고, 실행할 수 있는 권한을 준다.

```bash
runuser -l agent-admin -c '
    cd "$AGENT_HOME" &&
    exec env --default-signal=INT,QUIT AGENT_KEY_PATH="$AGENT_HOME/api_keys" "$AGENT_HOME/agent-app-linux-x86"
' > /tmp/app.log 2>&1 &
```

1. 구성 요소별 상세 분석
   - `runuser` (Run as User): root가 다른 계정으로 명령을 실행한다
   - `-l` (--login): 로그인한 것처럼 실행해 2.5의 환경 변수를 적용한다
   - `agent-admin`: 명령을 실행할 계정이다
   - `-c` (--command): 작은따옴표 안의 명령을 실행한다
     - `cd "$AGENT_HOME" &&`: 앱 폴더로 이동하고, 성공하면 다음을 실행한다
     - `exec`: Execute. 셸을 그 명령으로 바꿔, 중간에 셸이 남지 않게 한다
     - `env --default-signal=INT,QUIT`: 백그라운드에서 무시되던 종료 신호를 다시 받게 한다(7절)
     - `AGENT_KEY_PATH="$AGENT_HOME/api_keys"`: 이 앱에만 키 폴더의 경로를 넘긴다(1.4)
     - `"$AGENT_HOME/agent-app-linux-x86"`: 실행할 앱이다
   - `>`: 출력을 화면 대신 파일에 저장한다. 파일이 있으면 덮어쓴다
   - `/tmp/app.log`: 앱의 출력을 저장할 파일이다
   - `2>&1`: 오류 출력(2)도 일반 출력(1)과 같은 곳으로 보낸다
   - `&`: 백그라운드로 실행해 터미널을 계속 쓸 수 있게 한다
2. 전체 동작
   - root가 `agent-admin`으로 바꿔 앱 폴더로 이동한 뒤, 신호와 키 경로를 준비해 앱을 실행한다. 앱의 출력은 모두 `/tmp/app.log`에 쌓인다. `start.sh`로 실행했다면 파일 대신 `docker logs`로 본다.

</details>

</details>

<details>
<summary><b>📂 확인 방법과 결과</b></summary>

**확인 명령** (10초쯤 기다린 뒤 실행)

```bash
head -n 14 /tmp/app.log
ss -tulnp | grep 15034
ps -o user:12,pid,ppid,args -C agent-app-linux-x86
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`head -n 14 /tmp/app.log`**

1. 구성 요소별 상세 분석
   - `head` (머리): 파일의 앞부분을 보여 준다
   - `-n 14` (--lines): 14줄만 보여 준다
   - `/tmp/app.log`: 읽을 파일이다. 앱의 출력이 저장되어 있다
2. 전체 동작
   - 앱 출력의 처음, 즉 부트 5단계와 `Agent READY`를 확인한다.

**`ss -tulnp | grep 15034`**

1. 구성 요소별 상세 분석
   - `ss` (Socket Statistics): 열린 포트와 연결을 보여 준다
   - `-t` (--tcp): TCP 포트를 본다
   - `-u` (--udp): UDP 포트를 본다
   - `-l` (--listening): 접속을 기다리는 것만 본다
   - `-n` (--numeric): 포트를 이름이 아닌 숫자로 보여 준다
   - `-p` (--processes): 포트를 쓰는 프로세스를 보여 준다
   - `|` (Pipe): 앞 명령의 출력을 뒤 명령의 입력으로 넘긴다
   - `grep` (Global Regular Expression Print): 조건에 맞는 줄만 출력한다
   - `15034`: 찾을 글자다. 앱의 포트 번호다
2. 전체 동작
   - 앱이 실제로 포트를 열고 접속을 기다리는지 확인한다.

**`ps -o user:12,pid,ppid,args -C agent-app-linux-x86`**

1. 구성 요소별 상세 분석
   - `ps` (Process Status): 실행 중인 프로세스를 보여 준다
   - `-o user:12,pid,ppid,args` (Output): 보여 줄 항목을 고른다
     - `user:12`: 실행한 계정. 12칸 너비로 보여 준다
     - `pid`: Process ID. 프로세스 번호
     - `ppid`: Parent Process ID. 부모 프로세스의 번호
     - `args`: Arguments. 실행한 명령 전체
   - `-C agent-app-linux-x86` (Command): 이 이름의 프로세스만 찾는다
2. 전체 동작
   - 앱을 누가 실행하고 있는지, 두 프로세스가 부모와 자식인지 확인한다.

**결과 읽는 법**

- `0.0.0.0:15034`는 모든 주소에서 접속을 받는다는 뜻이다. `127.0.0.1:15034`라면 컨테이너 안에서만 접속된다.
- `ps`의 두 번째 줄 PPID가 첫 번째 줄의 PID(358)와 같다. 첫 번째가 부모, 두 번째가 자식이다.
- `user:12`로 너비를 정한 이유는, 계정 이름이 기본 너비인 8자보다 길면 `agent-a+`처럼 잘리기 때문이다.
- sshd와 달리 `ss` 결과에 프로세스 이름이 없다. 컨테이너의 root는 권한이 제한되어 다른 계정의 프로세스가 연 포트까지는 알아내지 못한다. 그래서 `ps`로 따로 확인한다.

</details>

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
agent-admin      358     357 /home/agent-admin/agent-app/agent-app-linux-x86
agent-admin      360     358 /home/agent-admin/agent-app/agent-app-linux-x86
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

</details>

**판정: 정상.** 5단계가 모두 `[OK]`이고 `Agent READY`가 나왔다. 실행 계정은 `agent-admin`이고 `0.0.0.0:15034`에서 LISTEN 중이다. 증거: [05_app.txt](docs/evidence/05_app.txt)

<details>
<summary><b>📂 다른 창에서 su로 직접 실행하기</b> (선택)</summary>

위의 설정 명령은 root가 `runuser`로 앱을 백그라운드로 띄운다. 새 터미널 창에서 `agent-admin`으로 바꿔 앱을 눈앞에서(포그라운드로) 직접 실행해 볼 수도 있다. 이때 `runuser` 명령이 대신해 주던 두 가지를 직접 해야 한다.

1. **로그인 셸로 바꾸기.** `runuser -l`의 `-l`이 하던 일이다. `su`에 `-`를 붙이면 된다.
2. **키 경로를 폴더로 바꾸기.** `env AGENT_KEY_PATH=...`가 하던 일이다. 실행하는 줄 앞에 직접 붙인다.

**실행 명령** (컨테이너 안의 root에서)

```bash
pkill -INT -x agent-app-linux
su - agent-admin
cd "$AGENT_HOME"
AGENT_KEY_PATH="$AGENT_HOME/api_keys" ./agent-app-linux-x86
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`pkill -INT -x agent-app-linux`**

1. 구성 요소별 상세 분석
   - `pkill` (Process Kill): 조건에 맞는 프로세스를 찾아 신호를 보낸다
   - `-INT` (Interrupt): SIGINT(Ctrl+C와 같은 신호)를 보낸다. 앱이 스스로 정리하고 끝난다
   - `-x` (--exact): 이름이 정확히 같은 것만 찾는다
   - `agent-app-linux`: 찾을 이름이다. 리눅스는 프로세스 이름을 15자까지만 기억하므로 뒤의 `-x86`을 뺀다
2. 전체 동작
   - 이미 실행 중인 앱의 부모와 자식 프로세스를 모두 끈다. 끄지 않으면 15034번을 이미 쓰고 있어 새로 실행한 앱이 `[4/5]`에서 실패한다. 끈 뒤 포트가 비었는지 확인하는 방법은 아래 "앱이 이미 실행 중이라 `[4/5]`에서 실패할 때"에 있다.

**`su - agent-admin`**

1. 구성 요소별 상세 분석
   - `su` (Substitute User): 다른 계정으로 바꾼다. root에서 실행하면 비밀번호를 묻지 않는다
   - `-` (--login): 그 계정으로 새로 로그인한 것처럼 환경을 준비한다. 그래야 `/etc/profile.d/`의 환경 변수가 적용된다
   - `agent-admin`: 바꿀 계정이다
2. 전체 동작
   - `agent-admin`의 로그인 셸을 연다. 프롬프트가 `agent-admin@agent-server:~$`로 바뀐다. 끝낼 때는 `exit`로 root로 돌아간다.

**`AGENT_KEY_PATH="$AGENT_HOME/api_keys" ./agent-app-linux-x86`**

1. 구성 요소별 상세 분석
   - `AGENT_KEY_PATH="$AGENT_HOME/api_keys"`: 명령 앞에 `이름=값`을 붙이면 그 명령 하나에만 그 값이 전달된다. 셸의 `AGENT_KEY_PATH`는 바뀌지 않는다
   - `./agent-app-linux-x86`: 현재 폴더의 앱을 실행한다
2. 전체 동작
   - 앱만 키 폴더의 경로를 받아 실행된다. 화면에 부트 5단계와 `Agent READY`가 바로 나온다. Ctrl+C로 끝낸다. 창에 묶여 실행되므로 이 창을 닫으면 앱도 함께 종료될 수 있다. 계속 띄워 둘 앱은 위의 설정 명령이나 `start.sh`로 실행한다.
   - `env --default-signal=INT,QUIT`는 붙이지 않아도 된다. 이 옵션은 `&`로 띄운 백그라운드 작업이 SIGINT 무시를 물려받는 문제를 막는 것인데(7절), 여기서는 포그라운드로 실행하기 때문이다.

</details>

**`su agent-admin`과 `su - agent-admin`의 차이**

| 항목 | `su agent-admin` | `su - agent-admin` |
|---|---|---|
| 셸 종류 | 일반 셸(로그인 셸 아님) | 로그인 셸 |
| `/etc/profile.d/agent-app.sh` | **읽지 않음** | 읽음 |
| `AGENT_*` 환경 변수 | root 셸에 있던 값만 그대로 넘어옴(아래 [A]에서는 `AGENT_HOME`만) | 5개 모두 2.5의 값 |
| 시작 폴더 | root가 있던 곳 그대로(`/root`) | `agent-admin`의 홈(`/home/agent-admin`) |
| 앱 실행 결과 | `[2/5]`에서 `Missing Env`로 실패 | 키 경로를 폴더로 바꾸면 성공 |

`-` 없는 `su`는 계정만 바꾸고 root가 쓰던 환경을 거의 그대로 이어받는다. 그래서 로그인할 때만 읽는 `/etc/profile.d/`가 적용되지 않는다. root 셸에 `AGENT_HOME`이 있었던 것은 작업 준비(1.2)에서 직접 `export`했기 때문이고, 나머지 변수는 없다. `runuser -l`, `su -`, SSH 로그인은 모두 로그인 셸이라 `/etc/profile.d/`를 읽는다. 로그인 셸이 아닌 cron은 읽지 않아 crontab에 값을 따로 적었다(2.10).

**결과** (대화형 창 대신 `su -c`로 같은 명령을 실행하고, `timeout`으로 몇 초 뒤 끝냈다)

```text
[A] su agent-admin (키 경로는 폴더로 지정)
[2/5] Verifying Environment Variables     [FAIL]
   >>> Missing Env: AGENT_PORT
   >>> Missing Env: AGENT_UPLOAD_DIR

[B] su - agent-admin, 키 경로를 바꾸지 않음
[2/5] Verifying Environment Variables     [FAIL]
   >>> Key Path Mismatch. Expected: /home/agent-admin/agent-app/api_keys

[C] su - agent-admin, 키 경로를 폴더로 지정 (위의 실행 명령)
[2/5] Verifying Environment Variables     [OK]
[3/5] Checking Required Files             [OK]
   ... Verified 'secret.key' with correct key string.
[4/5] Checking Port Availability          [OK]
[5/5] Verifying Log Permission            [OK]
All Boot Checks Passed!
Agent READY

[D] 앱이 이미 실행 중일 때 [C]를 실행
[4/5] Checking Port Availability          [FAIL]
   >>> Port 15034 is already in use.
```

| 실패 단계와 메시지 | 원인 | 해결 |
|---|---|---|
| `[2/5]` `Missing Env` | `-` 없이 `su`를 실행함 | `exit` 후 `su - agent-admin`으로 다시 로그인 |
| `[2/5]` `Key Path Mismatch` | `AGENT_KEY_PATH`를 바꾸지 않고 실행함 | 실행하는 줄 앞에 `AGENT_KEY_PATH="$AGENT_HOME/api_keys"`를 붙임 |
| `[4/5]` `Port 15034 is already in use` | `runuser`나 `start.sh`로 띄운 앱이 아직 실행 중 | 아래 "앱이 이미 실행 중이라 `[4/5]`에서 실패할 때" |

<details>
<summary><b>📂 앱이 이미 실행 중이라 <code>[4/5]</code>에서 실패할 때</b></summary>

앱은 15034번 포트를 혼자 써야 하므로 한 번에 하나만 실행할 수 있다. `runuser`나 `start.sh`로 띄운 앱이 남아 있으면, 새로 실행한 앱은 다음과 같이 멈춘다.

```text
[4/5] Checking Port Availability          [FAIL]
   >>> Port 15034 is already in use.
```

**먼저 정할 것: 기존 앱을 끌 필요가 있는가**

- **앱이 정상 동작하는지만 보려는 경우에는 끄지 않는다.** 이미 실행 중인 앱의 출력을 보면 된다. `start.sh`로 띄웠다면 호스트에서 `docker logs agent-server`로, 2.6의 설정 명령으로 띄웠다면 `cat /tmp/app.log`로 본다.
- **직접 실행해 화면으로 보려는 경우에는** 아래 순서로 기존 앱을 끄고 다시 실행한다.

**프로세스 구조**

앱을 실행하면 프로세스 세 개가 부모와 자식으로 이어진다.

```text
runuser (root)                    앱을 띄우고, 앱이 끝나기를 기다린다
 └─ agent-app-linux-x86 (agent-admin)   앱의 부모 프로세스
     └─ agent-app-linux-x86 (agent-admin)   앱의 자식 프로세스
```

`runuser`는 `exec`로 셸을 앱으로 바꾸므로 그 사이에 셸 프로세스는 없다. 종료 신호는 앱에만 보낸다. `runuser`는 기다리던 앱이 끝나면 할 일이 없어 스스로 끝난다. `pkill -f agent-app-linux-x86`처럼 명령 줄 전체에서 찾으면 명령 줄에 앱 이름이 들어 있는 `runuser`까지 신호를 받으므로, 이름이 정확히 같은 앱만 고르는 `-x`를 쓴다.

**해결 명령** (컨테이너 안의 root에서)

```bash
ps -o user:12,pid,ppid,stat,args -C runuser,agent-app-linux-x86
pkill -INT -x agent-app-linux
sleep 3
ps --no-headers -o user:12,pid,ppid,stat,args -C runuser,agent-app-linux-x86 || echo "runuser와 앱 모두 종료됨"
ss -tln | grep 15034 || echo "15034 비어 있음"
```

두 확인 명령에 모두 `runuser와 앱 모두 종료됨`, `15034 비어 있음`이 나오면 `su - agent-admin`으로 바꿔 앱을 다시 실행한다.

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`ps -o user:12,pid,ppid,stat,args -C runuser,agent-app-linux-x86`**

1. 구성 요소별 상세 분석
   - `ps` (Process Status): 실행 중인 프로세스를 보여 준다
   - `-o user:12,pid,ppid,stat,args` (Output): 보여 줄 항목을 고른다
     - `user:12`: 실행한 계정. 12칸 너비로 보여 준다
     - `pid`: Process ID. 프로세스 번호
     - `ppid`: Parent Process ID. 부모 프로세스의 번호. 이 번호로 누가 누구를 실행했는지 이어 볼 수 있다
     - `stat` (Status): 프로세스 상태. `S`는 기다리는 중, `s`는 세션의 시작 프로세스, `N`은 우선순위를 낮춘 프로세스, `Z`는 끝났지만 정리되지 않은 좀비 프로세스다
     - `args` (Arguments): 실행한 명령 전체
   - `-C runuser,agent-app-linux-x86` (Command): 쉼표로 나열한 이름의 프로세스만 찾는다
2. 전체 동작
   - 앱과 앱을 띄운 `runuser`가 누구의 계정으로 실행 중인지, 어떻게 이어져 있는지 확인한다. 컨테이너의 root는 `ss -tlnp`로 다른 계정의 프로세스 이름을 보지 못하므로(2.6) `ps`로 따로 확인한다.

**`pkill -INT -x agent-app-linux`**

1. 구성 요소별 상세 분석
   - `pkill` (Process Kill): 조건에 맞는 프로세스를 찾아 신호를 보낸다
   - `-INT` (Interrupt): 보낼 신호다. Ctrl+C를 누른 것과 같다
   - `-x` (--exact): 이름이 정확히 같은 것만 찾는다. `runuser`는 이름이 다르므로 고르지 않는다
   - `agent-app-linux`: 찾을 이름이다. 리눅스는 프로세스 이름을 15자까지만 기억하므로 뒤의 `-x86`을 뺀다
2. 전체 동작
   - 앱의 부모와 자식 프로세스에 정상 종료를 요청한다. 앱이 끝나면 `runuser`도 함께 끝난다.

**`sleep 3`**

1. 구성 요소별 상세 분석
   - `sleep 3`: 3초 동안 기다린다
2. 전체 동작
   - 앱이 정리하고 포트를 닫을 시간을 준다. 시험에서는 2초 안에 포트가 비었다.

**`ps --no-headers -o user:12,pid,ppid,stat,args -C runuser,agent-app-linux-x86 || echo "runuser와 앱 모두 종료됨"`**

1. 구성 요소별 상세 분석
   - `--no-headers`: 맨 위의 제목 줄(`USER PID ...`)을 출력하지 않는다. 남은 프로세스가 없으면 아무것도 출력되지 않는다
   - `-o ...`, `-C ...`: 첫 번째 `ps`와 같다
   - `||`: 앞 명령이 실패하면 뒤 명령을 실행한다. `ps`는 찾은 프로세스가 없으면 실패를 돌려준다
   - `echo "runuser와 앱 모두 종료됨"`: 글자를 출력한다
2. 전체 동작
   - 앱뿐 아니라 앱을 띄운 `runuser`까지 남았는지 확인한다. 남은 것이 있으면 그 줄이, 모두 끝났으면 `runuser와 앱 모두 종료됨`이 나온다.

**`ss -tln | grep 15034 || echo "15034 비어 있음"`**

1. 구성 요소별 상세 분석
   - `ss` (Socket Statistics): 열린 포트를 보여 준다
   - `-t` (--tcp): TCP 포트를 본다
   - `-l` (--listening): 접속을 기다리는 것만 본다
   - `-n` (--numeric): 포트를 숫자로 보여 준다
   - `grep 15034`: 15034가 들어 있는 줄만 출력한다
   - `|| echo "15034 비어 있음"`: 찾은 줄이 없으면 이 글자를 출력한다
2. 전체 동작
   - 15034번을 쓰는 프로그램이 없는지 확인한다.

</details>

**결과**

```text
$ ps -o user:12,pid,ppid,stat,args -C runuser,agent-app-linux-x86
USER             PID    PPID STAT COMMAND
root            1142       1 S    runuser -l agent-admin -c          cd "$AGENT_HOME" &&         exec env --default-signal=INT,QUIT AGENT_KEY_PATH="$AGENT_HOME/api_keys" "$AGENT_HOME/agent-app-linux-x86"
agent-admin     1143    1142 Ss   /home/agent-admin/agent-app/agent-app-linux-x86
agent-admin     1145    1143 SN   /home/agent-admin/agent-app/agent-app-linux-x86

$ pkill -INT -x agent-app-linux

$ sleep 3

$ ps --no-headers -o user:12,pid,ppid,stat,args -C runuser,agent-app-linux-x86 || echo "runuser와 앱 모두 종료됨"
runuser와 앱 모두 종료됨

$ ss -tln | grep 15034 || echo "15034 비어 있음"
15034 비어 있음
```

- `runuser`(1142)가 앱의 부모(1143)를 실행했고, 앱의 부모가 자식(1145)을 실행했다. PPID를 따라가면 이어진 관계를 알 수 있다.
- 앱에만 SIGINT를 보냈는데 3초 뒤에는 `runuser`까지 모두 없어졌다.
- 앱은 없는데 `runuser`만 남는 경우는 비정상이다. 이때는 그 줄의 PID를 확인해 `kill PID`로 그 프로세스만 끈다. 시험에서는 이런 경우가 생기지 않았다.

**SIGINT로 끝나지 않을 때**

`pgrep`에 앱이 계속 나오면, 앱이 SIGINT를 무시하도록 실행된 것이다. `env --default-signal=INT,QUIT` 없이 `&`로 띄운 경우가 그렇다(7절). 이때는 SIGTERM으로 종료를 요청한다.

```bash
grep SigIgn /proc/$(pgrep -n -x agent-app-linux)/status
pkill -TERM -x agent-app-linux
sleep 3
pgrep -l -x agent-app-linux || echo "앱 종료됨"
```

1. 구성 요소별 상세 분석
   - `grep SigIgn /proc/번호/status`: 프로세스가 무시하는 신호의 목록(16진수)을 본다
     - `$(pgrep -n -x agent-app-linux)`: 가장 나중에 시작된 앱 프로세스(자식)의 번호로 바꾼다
     - 끝자리 `6`(이진수 `110`)은 SIGINT(2번)와 SIGQUIT(3번)를 무시한다는 뜻이다. `0`이면 무시하지 않는다
   - `pkill -TERM -x agent-app-linux`: SIGTERM(Terminate)을 보낸다. `kill`의 기본 신호다. 셸은 `&`로 띄운 작업에 SIGINT와 SIGQUIT만 무시시키고 SIGTERM은 그대로 두므로 이 신호로는 끝난다
2. 전체 동작
   - SIGINT를 무시하고 있는지 확인하고, SIGTERM으로 앱을 끝낸 뒤 남은 프로세스가 없는지 본다.

**결과** (`--default-signal` 없이 일부러 `&`로 띄운 앱)

```text
$ grep SigIgn /proc/$(pgrep -n -x agent-app-linux)/status
SigIgn:	0000000001001006

$ pkill -INT -x agent-app-linux

$ sleep 3

$ pgrep -l -x agent-app-linux || echo "앱 종료됨"
531 agent-app-linux
533 agent-app-linux

$ pkill -TERM -x agent-app-linux

$ sleep 3

$ pgrep -l -x agent-app-linux || echo "앱 종료됨"
앱 종료됨

$ ss -tln | grep 15034 || echo "15034 비어 있음"
15034 비어 있음
```

SIGINT를 보낸 뒤에도 두 프로세스(531, 533)가 남았고, SIGTERM을 보내자 모두 끝났다. 2.6의 설정 명령이나 `4_app.sh`로 띄운 앱은 `SigIgn`이 `0000000001001000`으로 끝자리가 `0`이므로 SIGINT로 끝난다.

SIGTERM으로도 끝나지 않으면 마지막 방법으로 `pkill -KILL -x agent-app-linux`를 쓴다. SIGKILL은 앱이 정리할 기회 없이 즉시 끝내므로, 다른 방법이 안 될 때만 쓴다.

**기존 앱을 다시 띄워 두려면**

직접 실행을 마친 뒤에는 Ctrl+C로 앱을 끝내고, root에서 원래 방식으로 다시 띄운다.

```bash
/opt/agent-src/server/4_app.sh
```

`4_app.sh`는 2.6의 실행 명령을 담은 스크립트다. 앱이 이미 실행 중이면 아무것도 하지 않으므로 여러 번 실행해도 앱이 두 개가 되지 않는다.

증거: [17_su.txt](docs/evidence/17_su.txt)의 [E], [F], [G]

</details>

**왜 시스템 환경 변수에는 폴더가 아니라 파일 경로를 적었나**

앱은 폴더만 받으면 되므로 `/etc/profile.d/`에 처음부터 `AGENT_KEY_PATH=$AGENT_HOME/api_keys`라고 적으면 덮어쓸 필요가 없다. 그래도 파일 경로를 적은 이유는 다음과 같다.

- **과제 문서가 정한 값이 파일 경로다.** 환경 변수 설정은 과제의 요구사항이고, 문서는 `AGENT_KEY_PATH=$AGENT_HOME/api_keys/t_secret.key`를 요구한다. `/etc/profile.d/agent-app.sh`는 채점자가 문서와 비교해 볼 설정이므로 문서의 값을 그대로 둔다.
- **앱의 요구는 앱을 실행하는 곳에서만 맞춘다.** 폴더를 요구하는 것은 제공된 앱 하나의 사정이다(1.4). 그래서 시스템 값은 건드리지 않고, 앱 프로세스에만 폴더 값을 넘긴다. 이렇게 하면 문서와 다른 부분이 실행 명령 한 줄로 모인다.
- **시스템 값이 실제 파일을 가리킨다.** `t_secret.key`를 실제로 만들어 두었으므로 `ls -l "$AGENT_KEY_PATH"`처럼 시스템 값으로 확인하면 키 파일이 나온다. 앱이 찾는 이름 `secret.key`는 이 파일을 가리키는 링크다(2.5).

반대로 시스템 값을 폴더로 바꾸고 키 파일 이름도 `secret.key`로 바꾸면, 링크와 실행할 때의 덮어쓰기가 모두 필요 없어진다. 대신 과제 문서와 두 군데(환경 변수 값, 키 파일 이름)가 달라진다.

증거: [17_su.txt](docs/evidence/17_su.txt)

</details>

> **이제 2.2로 돌아가 방화벽 차단 시험을 한다.** 앱이 15034에서 대기 중이므로 [2.2 방화벽 설정](#22-방화벽-설정)의 시험(컨테이너 안에서 `/usr/sbin/sshd -p 8080` 실행 → 호스트의 다른 터미널에서 포트 확인)을 실행한다. `20022 open`, `15034 open`, `8080 blocked`가 나와야 한다. 시험용 서비스를 끄는 `pkill -f 'sshd.*-p 8080'`까지 실행한 뒤 2.7로 넘어간다.

### 2.7 monitor.sh 설치와 권한

**요구사항**

- 경로 `$AGENT_HOME/bin/monitor.sh`, 소유자 `agent-dev`, 그룹 `agent-core`, 권한 750
- cron 실행 계정인 `agent-admin`이 실행할 수 있어야 한다.

<details>
<summary><b>📂 설정 방법</b></summary>

**설정 명령**

```bash
install -o agent-dev -g agent-core -m 750 /opt/agent-src/bin/*.sh $AGENT_HOME/bin/
echo '%agent-core ALL=(root) NOPASSWD: /usr/sbin/ufw status' > /etc/sudoers.d/agent-monitor
chmod 440 /etc/sudoers.d/agent-monitor
visudo -cf /etc/sudoers.d/agent-monitor
```

<details>
<summary><b>스크립트 설치 상세 설명</b> (눌러서 펼치기)</summary>

**`install -o agent-dev -g agent-core -m 750 /opt/agent-src/bin/*.sh $AGENT_HOME/bin/`**

1. 구성 요소별 상세 분석
   - `install`: 파일을 복사하거나 폴더를 만들면서 소유자와 권한까지 지정한다
   - `-o agent-dev` (--owner): 소유자를 지정한다
   - `-g agent-core` (--group): 그룹을 지정한다
   - `-m 750` (--mode): 권한이다
     - `7`: 소유자는 읽기(4) + 쓰기(2) + 실행(1)
     - `5`: 그룹은 읽기(4) + 실행(1)
     - `0`: 그 외는 없음
   - `*.sh`: `.sh`로 끝나는 모든 파일이다. 스크립트 3개가 해당한다
   - `$AGENT_HOME/bin/`: 복사할 위치다
2. 전체 동작
   - 스크립트 3개를 운영 위치로 복사한다. `agent-dev`는 고칠 수 있고, `agent-admin`은 그룹 권한으로 실행만 한다.

</details>

<details>
<summary><b>sudo 권한 설정 상세 설명</b> (눌러서 펼치기)</summary>

**`echo '%agent-core ALL=(root) NOPASSWD: /usr/sbin/ufw status' > /etc/sudoers.d/agent-monitor`**

1. 구성 요소별 상세 분석
   - `echo`: 뒤의 글자를 화면에 출력한다
   - `'%agent-core ALL=(root) NOPASSWD: /usr/sbin/ufw status'`: 저장할 sudo 규칙이다. 부분별 뜻은 아래에 있다
   - `>`: 출력을 화면 대신 파일에 저장한다. 파일이 있으면 덮어쓴다
   - `/etc/sudoers.d/`: sudo를 쓸 사람(sudoers)의 규칙을 나눠 두는 폴더다
2. 전체 동작
   - `agent-core` 그룹이 방화벽 상태 조회 **하나만** root 권한으로, 비밀번호 없이 실행할 수 있게 한다. 방화벽 조회에는 root 권한이 필요한데, cron은 비밀번호를 입력할 수 없기 때문이다.

**`chmod 440 /etc/sudoers.d/agent-monitor`**

1. 구성 요소별 상세 분석
   - `chmod` (Change Mode): 파일의 권한(mode)을 바꾼다
   - `440`: 소유자와 그룹은 읽기만, 그 외는 없음이다
   - `/etc/sudoers.d/agent-monitor`: 권한을 바꿀 파일이다
2. 전체 동작
   - 권한을 정하는 중요한 파일이므로 실수로 고치지 못하게 한다.

**`visudo -cf /etc/sudoers.d/agent-monitor`**

1. 구성 요소별 상세 분석
   - `visudo` (Vi + Sudo): sudo 설정을 안전하게 편집하거나 검사한다. vi는 편집기 이름이다
   - `-c` (--check): 편집하지 않고 문법만 검사한다
   - `-f 파일` (--file): 검사할 파일이다
2. 전체 동작
   - 규칙의 문법을 검사해 `parsed OK`가 나오는지 본다. 잘못된 파일이 있으면 sudo 전체를 못 쓰게 될 수 있다.

**sudo 규칙 읽는 법:** `%agent-core ALL=(root) NOPASSWD: /usr/sbin/ufw status`

| 부분 | 뜻 |
|---|---|
| `%agent-core` | 누가. `%`는 그룹이라는 표시다 |
| `ALL=` | 어느 서버에서. 모든 서버 |
| `(root)` | 누구의 권한으로. root |
| `NOPASSWD:` | 비밀번호를 묻지 않는다(no password). cron은 비밀번호를 입력할 수 없어 필요하다 |
| `/usr/sbin/ufw status` | 어떤 명령을. 전체 경로와 인자까지 같아야 하므로 `ufw disable`은 거부된다 |

</details>

</details>

<details>
<summary><b>📂 확인 방법과 결과</b></summary>

**확인 명령**

```bash
ls -l $AGENT_HOME/bin
su - agent-test -c '$AGENT_HOME/bin/monitor.sh'
su - agent-dev -c 'sudo -n /usr/sbin/ufw disable'
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`ls -l $AGENT_HOME/bin`**

1. 구성 요소별 상세 분석
   - `ls` (List): 파일 목록을 보여 준다
   - `-l` (Long): 권한, 소유자, 그룹, 크기까지 자세히 보여 준다
   - `$AGENT_HOME/bin`: 확인할 폴더다
2. 전체 동작
   - 스크립트의 권한이 750이고 소유자와 그룹이 맞는지 확인한다.

**`su - agent-test -c '$AGENT_HOME/bin/monitor.sh'`**

1. 구성 요소별 상세 분석
   - `su` (Substitute User): 다른 계정으로 바꾼다
   - `-` (--login): 그 계정으로 새로 로그인한 것처럼 환경을 준비한다. 그래야 `/etc/profile.d/`의 환경 변수가 적용된다
   - `agent-test`: 바꿀 계정이다. `agent-core`에 속하지 않는 시험 담당 계정이다
   - `-c` (--command): 뒤의 명령만 실행하고 돌아온다
   - `$AGENT_HOME/bin/monitor.sh`: 앱과 서버의 상태를 점검하는 관제 스크립트다
2. 전체 동작
   - 허용하지 않은 계정이 실행하지 못하는지 본다. `Permission denied`가 정상이다.

**`su - agent-dev -c 'sudo -n /usr/sbin/ufw disable'`**

1. 구성 요소별 상세 분석
   - `su` (Substitute User): 다른 계정으로 바꾼다
   - `-` (--login): 그 계정으로 새로 로그인한 것처럼 환경을 준비한다. 그래야 `/etc/profile.d/`의 환경 변수가 적용된다
   - `agent-dev`: 바꿀 계정이다. `agent-common`과 `agent-core`에 모두 속한다
   - `-c` (--command): 뒤의 명령만 실행하고 돌아온다
   - `sudo` (Substitute User, Do): 다른 계정(기본은 root)의 권한으로 명령을 실행한다
   - `-n` (--non-interactive): 비밀번호를 묻지 않는다. 필요하면 기다리지 않고 바로 실패한다
   - `/usr/sbin/ufw` (Uncomplicated Firewall): "복잡하지 않은 방화벽"이라는 뜻의 방화벽 설정 도구다
   - `disable`: 방화벽을 끈다
2. 전체 동작
   - 허용하지 않은 명령인 방화벽 끄기를 시도한다. 허용한 것은 `ufw status`뿐이므로 거부되어야 한다. 거부되므로 방화벽은 꺼지지 않는다.

`sudo: a password is required`는 "비밀번호 없이 허용한 명령이 아니다"라는 뜻이다. 허용한 것은 `ufw status` 하나뿐이다.

</details>

**결과**

```text
$ ls -l $AGENT_HOME/bin
-rwxr-x--- 1 agent-dev agent-core  5892 Dec 15 12:24 log_retention.sh
-rwxr-x--- 1 agent-dev agent-core 12559 Dec 15 12:24 monitor.sh
-rwxr-x--- 1 agent-dev agent-core  7609 Dec 15 12:24 report.sh

$ su - agent-test -c '$AGENT_HOME/bin/monitor.sh'
-bash: line 1: /home/agent-admin/agent-app/bin/monitor.sh: Permission denied

$ su - agent-dev -c 'sudo -n /usr/sbin/ufw disable'
sudo: a password is required
```

파일 크기는 실행 당시의 값이며, 이후 주석을 보완해 지금과 다르다.

</details>

**판정: 정상.** `-rwxr-x---`는 750이고 소유자와 그룹이 요구사항과 같다. `agent-core`가 아닌 `agent-test`는 실행할 수 없고, 허용하지 않은 `ufw disable`은 거부된다. `agent-admin`의 실행은 2.8에서 확인한다. 증거: [04_permissions.txt](docs/evidence/04_permissions.txt)

<details>
<summary><b>📂 참고: 만든 사람과 실행하는 사람의 분리</b></summary>

| 계정 | `monitor.sh`와의 관계 | 적용되는 권한(750) | 실행 | 수정 |
|---|---|---|---|---|
| `agent-dev` | 소유자. 스크립트 작성자 | 7 = `rwx` | 가능 | 가능 |
| `agent-admin` | `agent-core` 그룹. **cron 실행 계정** | 5 = `r-x` | 가능 | 불가 |
| `agent-test` | 그 외 | 0 = `---` | 불가 | 불가 |

계정마다 직접 확인한 결과다([15_checks.txt](docs/evidence/15_checks.txt)).

**만든 사람과 실행하는 사람의 분리:** 소유자 `agent-dev`만 스크립트를 고칠 수 있다(`rwx`). cron 실행 계정 `agent-admin`은 `agent-core` 그룹의 권한(`r-x`)으로 **실행만 하고 고치지는 못한다.** `agent-admin`으로 파일을 수정하거나 지우려고 하면 `Permission denied`로 거부된다. 실수나 무단 수정을 막는 장치이며 완전한 차단은 아니다. `agent-admin`은 `bin`을 담고 있는 폴더 `$AGENT_HOME`(`/home/agent-admin/agent-app`)의 소유자여서 `bin` 폴더 자체의 이름은 바꿀 수 있다.

</details>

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

<details>
<summary><b>📂 확인 1: 정상 실행 → exit=0</b></summary>

**(1) 정상 실행**

```bash
su - agent-admin -c '$AGENT_HOME/bin/monitor.sh; echo exit=$?'
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`su - agent-admin -c '$AGENT_HOME/bin/monitor.sh; echo exit=$?'`**

1. 구성 요소별 상세 분석
   - `su` (Substitute User): 다른 계정으로 바꾼다
   - `-` (--login): 그 계정으로 새로 로그인한 것처럼 환경을 준비한다. 그래야 `/etc/profile.d/`의 환경 변수가 적용된다
   - `agent-admin`: 바꿀 계정이다. 앱과 관제를 실행하는 운영 계정이다
   - `-c` (--command): 뒤의 명령만 실행하고 돌아온다
   - `$AGENT_HOME/bin/monitor.sh`: 실행할 관제 스크립트다
   - `;`: 앞 명령의 성공과 관계없이 다음 명령을 실행한다
   - `echo`: 뒤의 글자를 화면에 출력한다
   - `exit=$?`: `$?`는 바로 앞 명령의 종료 코드로 바뀐다. 0은 성공, 0이 아니면 실패다
2. 전체 동작
   - cron에서 실행할 계정과 같은 `agent-admin`으로 관제를 한 번 실행하고, 화면에 나오지 않는 종료 코드를 출력한다. 작은따옴표로 감싸야 `$?`를 `agent-admin`의 셸이 처리한다.

</details>

```text
====== SYSTEM MONITOR RESULT ======

[HEALTH CHECK]
Checking process 'agent-app-linux-x86'... [OK] (PID: 360)
Checking port 15034... [OK]
Checking firewall... [OK] (active)

[RESOURCE MONITORING]
CPU Usage : 3.4%
MEM Usage : 4.3%
DISK Used : 1%


====== STATISTICS REPORT ======
[CPU]
Average : 3.4%
Maximum : 3.4% at 2026-12-15 12:24:14
Minimum : 3.4% at 2026-12-15 12:24:14
[Memory]
Average : 4.3%
Maximum : 4.3% at 2026-12-15 12:24:14
Minimum : 4.3% at 2026-12-15 12:24:14
[Disk]
Average : 1.0%
Maximum : 1.0% at 2026-12-15 12:24:14
Minimum : 1.0% at 2026-12-15 12:24:14
[Samples]
Data Points: 1 samples
Period     : 2026-12-15 12:24:14 ~ 2026-12-15 12:24:14

[INFO] Log appended: /var/log/agent-app/monitor.log
exit=0
```

`STATISTICS REPORT` 부분은 `report.sh`의 누적 통계다(3.1).

</details>

<details>
<summary><b>📂 확인 2: 임계값 경고 → [WARNING], exit=0</b></summary>

**(2) 임계값 경고** – 기준을 0%로 낮춰 세 경고가 모두 나오는지 본다.

```bash
su - agent-admin -c 'CPU_LIMIT=0 MEM_LIMIT=0 DISK_LIMIT=0 $AGENT_HOME/bin/monitor.sh | grep WARNING; echo exit=${PIPESTATUS[0]}'
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`su - agent-admin -c 'CPU_LIMIT=0 MEM_LIMIT=0 DISK_LIMIT=0 $AGENT_HOME/bin/monitor.sh | grep WARNING; echo exit=${PIPESTATUS[0]}'`**

1. 구성 요소별 상세 분석
   - `su` (Substitute User): 다른 계정으로 바꾼다
   - `-` (--login): 그 계정으로 새로 로그인한 것처럼 환경을 준비한다. 그래야 `/etc/profile.d/`의 환경 변수가 적용된다
   - `agent-admin`: 바꿀 계정이다. 앱과 관제를 실행하는 운영 계정이다
   - `-c` (--command): 뒤의 명령만 실행하고 돌아온다
   - `이름=값 명령`: 명령 앞에 적은 변수는 그 명령을 실행할 때만 적용된다
   - `$AGENT_HOME/bin/monitor.sh`: 앱과 서버의 상태를 점검하는 관제 스크립트다
   - `|` (Pipe): 앞 명령의 출력을 뒤 명령의 입력으로 넘긴다
   - `grep` (Global Regular Expression Print): 조건에 맞는 줄만 출력한다
   - `WARNING`: 찾을 글자다. 경고 줄만 남긴다
   - `;`: 앞 명령의 성공과 관계없이 다음 명령을 실행한다
   - `echo`: 뒤의 글자를 화면에 출력한다
   - `${PIPESTATUS[0]}` (Pipe Status): 파이프로 이은 명령 중 첫 번째의 종료 코드다
2. 전체 동작
   - 경고 기준을 이번 실행에서만 0%로 낮춰 세 경고가 모두 나오게 하고, 경고 줄만 보여 준다. `$?`를 쓰면 마지막 명령인 `grep`의 종료 코드가 나오므로 `PIPESTATUS`로 `monitor.sh`의 것을 본다.

</details>

```text
[WARNING] CPU threshold exceeded (0.2% > 0%)
[WARNING] MEM threshold exceeded (4.3% > 0%)
[WARNING] DISK threshold exceeded (1% > 0%)
exit=0
```

**실제 부하로 확인** – 기준(CPU 20%, MEM 10%)을 바꾸지 않고, CPU와 메모리를 실제로 많이 쓰게 한 뒤 점검한다. Docker에 여유 메모리가 2GB 이상 있어야 한다.

```bash
for i in 1 2 3; do yes > /dev/null & done
(head -c 2G /dev/zero; sleep 20) | tail -c 2G > /dev/null &
sleep 8
ps -eo pid,rss,args | grep -E '[y]es$|[t]ail -c'
su - agent-admin -c 'AGENT_LOG_DIR=/tmp $AGENT_HOME/bin/monitor.sh | grep -E "Usage|WARNING|appended"'
pkill -x yes
rm /tmp/monitor.log
```

<details>
<summary><b>부하 주기 상세 설명</b> (눌러서 펼치기)</summary>

**`for i in 1 2 3; do yes > /dev/null & done`**

1. 구성 요소별 상세 분석
   - `for i in 1 2 3; do yes > /dev/null & done`: `do`와 `done` 사이의 명령을 3번 반복한다
   - `yes` (예): 글자 `y`를 끝없이 출력하는 명령이다. 쉬지 않으므로 하나가 CPU 코어 하나를 거의 다 쓴다
   - `> /dev/null`: 출력을 버린다. 화면과 디스크는 쓰지 않고 CPU만 쓰게 된다
   - `&`: 백그라운드로 실행해 끝나기를 기다리지 않는다
2. 전체 동작
   - CPU 코어 3개를 바쁘게 만든다. CPU 사용률은 모든 코어의 평균이므로, 코어가 15개 이상이면 20%를 넘지 않을 수 있다. 이때는 반복 횟수를 늘린다.

**`(head -c 2G /dev/zero; sleep 20) | tail -c 2G > /dev/null &`**

1. 구성 요소별 상세 분석
   - `(head -c 2G /dev/zero; sleep 20)`: 두 명령을 묶어 출력을 하나로 잇는다
   - `head` (머리): 앞부분만 출력한다
   - `-c 2G` (--bytes): 줄이 아니라 크기로 정한다. 2GB다
   - `/dev/zero`: 읽으면 0이 끝없이 나오는 특수 파일이다
   - `sleep 20`: 20초 동안 기다린다. 그동안 `tail`의 입력이 끝나지 않는다
   - `|` (Pipe): 앞의 출력을 `tail`의 입력으로 넘긴다
   - `tail -c 2G` (꼬리): 마지막 2GB를 출력한다
   - `> /dev/null &`: 출력을 버리고 백그라운드로 실행한다
2. 전체 동작
   - `tail`은 입력이 끝나야 어디가 마지막 2GB인지 알 수 있어, 그때까지 2GB를 **메모리에 담고 기다린다.** 20초쯤 뒤 입력이 끝나면 저절로 종료되고 메모리도 돌아온다.

</details>

<details>
<summary><b>점검과 정리 상세 설명</b> (눌러서 펼치기)</summary>

**`sleep 8`**

1. 구성 요소별 상세 분석
   - `sleep` (잠자다): 정한 시간 동안 기다린다
   - `8`: 8초다
2. 전체 동작
   - `tail`이 2GB를 모두 담을 때까지 기다린다.

**`ps -eo pid,rss,args | grep -E '[y]es$|[t]ail -c'`**

1. 구성 요소별 상세 분석
   - `ps` (Process Status): 실행 중인 프로세스를 보여 준다
   - `-e` (Every): 모든 프로세스를 본다
   - `-o pid,rss,args` (Output): 번호, 사용 중인 메모리(kB), 실행한 명령만 출력한다
   - `grep -E` (Extended): 확장 정규식으로 줄을 고른다. `|`는 "또는"이다
   - `[y]es$`: `yes`로 끝나는 줄이다. 한 글자를 대괄호로 감싸면 `grep` 자신은 결과에 나오지 않는다
   - `[t]ail -c`: `tail -c`가 들어 있는 줄이다
2. 전체 동작
   - 부하를 주는 프로세스가 떠 있고 `tail`이 약 2GB를 쓰는지 확인한다.

**`su - agent-admin -c 'AGENT_LOG_DIR=/tmp $AGENT_HOME/bin/monitor.sh | grep -E "Usage|WARNING|appended"'`**

1. 구성 요소별 상세 분석
   - `su - agent-admin -c` (Substitute User): `agent-admin`으로 로그인한 환경에서 뒤의 명령을 실행한다
   - `AGENT_LOG_DIR=/tmp`: 이번 실행에서만 기록할 폴더를 바꾼다. 부하 시험의 수치가 실제 `monitor.log`와 3.1의 통계에 섞이지 않게 한다
   - `$AGENT_HOME/bin/monitor.sh`: 앱과 서버의 상태를 점검하는 관제 스크립트다
   - `grep -E "Usage|WARNING|appended"`: 사용률, 경고, 기록한 파일을 보여 주는 줄만 남긴다
2. 전체 동작
   - 부하가 걸린 상태에서 점검한다. CPU와 MEM 경고가 나와야 한다. 마지막 줄까지 나오면 경고 뒤에도 멈추지 않고 기록한 것이다.

**`pkill -x yes`**

1. 구성 요소별 상세 분석
   - `pkill` (Process Kill): 이름으로 찾아 종료 신호를 보낸다
   - `-x` (--exact): 이름이 정확히 같은 것만 대상으로 한다
   - `yes`: 종료할 프로그램의 이름이다
2. 전체 동작
   - CPU 부하를 멈춘다. **`yes`는 저절로 끝나지 않으므로 반드시 실행한다.**

**`rm /tmp/monitor.log`**

1. 구성 요소별 상세 분석
   - `rm` (Remove): 파일을 지운다
   - `/tmp/monitor.log`: 지울 시험용 로그다
2. 전체 동작
   - 시험에서 만든 로그를 지운다.

</details>

```text
$ ps -eo pid,rss,args | grep -E '[y]es$|[t]ail -c'
    366  1496 yes
    367  1560 yes
    368  1512 yes
    371 2107396 tail -c 2G

$ su - agent-admin -c 'AGENT_LOG_DIR=/tmp $AGENT_HOME/bin/monitor.sh | grep -E "Usage|WARNING|appended"'
CPU Usage : 51.0%
MEM Usage : 17.5%
[WARNING] CPU threshold exceeded (51.0% > 20%)
[WARNING] MEM threshold exceeded (17.5% > 10%)
[INFO] Log appended: /tmp/monitor.log
```

`ps` 결과의 두 번째 칸이 사용 중인 메모리(kB)다. `tail`이 약 2GB를 쓰고 있다. 직접 입력하면 `[1] 366`처럼 백그라운드 작업의 번호를 알리는 줄도 함께 나온다. 디스크는 실제로 80%까지 채우면 컴퓨터에 부담이 크므로, 위의 방법으로 기준을 낮춰서만 확인했다. 증거: [16_hands_on.txt](docs/evidence/16_hands_on.txt)

</details>

<details>
<summary><b>📂 확인 3: 방화벽 비활성 → [WARNING], exit=0</b></summary>

**(3) 방화벽 비활성** – 방화벽을 껐다가 시험 후 반드시 다시 켠다.

```bash
ufw disable
su - agent-admin -c '$AGENT_HOME/bin/monitor.sh > /tmp/fw.txt; echo exit=$?; grep firewall /tmp/fw.txt'
ufw --force enable
ufw status | head -n 1
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`ufw disable`**

1. 구성 요소별 상세 분석
   - `ufw` (Uncomplicated Firewall): "복잡하지 않은 방화벽"이라는 뜻의 방화벽 설정 도구다
   - `disable`: 방화벽을 끈다. 등록한 규칙은 남는다
2. 전체 동작
   - 방화벽이 꺼진 상황을 만든다.

**`su - agent-admin -c '$AGENT_HOME/bin/monitor.sh > /tmp/fw.txt; echo exit=$?; grep firewall /tmp/fw.txt'`**

1. 구성 요소별 상세 분석
   - `su` (Substitute User): 다른 계정으로 바꾼다
   - `-` (--login): 그 계정으로 새로 로그인한 것처럼 환경을 준비한다. 그래야 `/etc/profile.d/`의 환경 변수가 적용된다
   - `agent-admin`: 바꿀 계정이다. 앱과 관제를 실행하는 운영 계정이다
   - `-c` (--command): 뒤의 명령만 실행하고 돌아온다
   - `$AGENT_HOME/bin/monitor.sh`: 앱과 서버의 상태를 점검하는 관제 스크립트다
   - `>`: 출력을 화면 대신 파일에 저장한다. 파일이 있으면 덮어쓴다
   - `/tmp/fw.txt`: 결과를 저장할 파일이다
   - `;`: 앞 명령의 성공과 관계없이 다음 명령을 실행한다
   - `echo`: 뒤의 글자를 화면에 출력한다
   - `exit=$?`: `$?`는 바로 앞 명령의 종료 코드로 바뀐다. 0은 성공, 0이 아니면 실패다
   - `grep` (Global Regular Expression Print): 조건에 맞는 줄만 출력한다
   - `firewall`: 찾을 글자다. 방화벽 점검 줄만 남긴다
   - `/tmp/fw.txt`: 찾을 파일이다
2. 전체 동작
   - 결과를 파일에 저장하고, 종료 코드를 출력한 뒤, 방화벽 점검 줄만 보여 준다. 파이프를 쓰지 않았으므로 `$?`로 바로 확인할 수 있다.

**`ufw --force enable`**

1. 구성 요소별 상세 분석
   - `ufw` (Uncomplicated Firewall): "복잡하지 않은 방화벽"이라는 뜻의 방화벽 설정 도구다
   - `--force`: 계속할지 묻지 않고 바로 실행한다
   - `enable`: 방화벽을 켠다
2. 전체 동작
   - 방화벽을 다시 켠다. 규칙이 남아 있어 다시 등록할 필요가 없다.

**`ufw status | head -n 1`**

1. 구성 요소별 상세 분석
   - `ufw` (Uncomplicated Firewall): "복잡하지 않은 방화벽"이라는 뜻의 방화벽 설정 도구다
   - `status`: 현재 상태와 규칙을 보여 준다
   - `|` (Pipe): 앞 명령의 출력을 뒤 명령의 입력으로 넘긴다
   - `head` (머리): 앞부분만 출력한다
   - `-n 1` (--lines): 첫 번째 줄만 보여 준다
2. 전체 동작
   - 방화벽이 다시 켜졌는지 확인한다. `Status: active`가 나와야 한다. `Status: inactive`가 나오면 `ufw --force enable`을 다시 실행한다.

</details>

```text
$ su - agent-admin -c '$AGENT_HOME/bin/monitor.sh > /tmp/fw.txt; echo exit=$?; grep firewall /tmp/fw.txt'
exit=0
Checking firewall... [WARNING] firewall is not active

$ ufw status | head -n 1
Status: active
```

</details>

<details>
<summary><b>📂 확인 4: 포트 이상 → exit=1</b></summary>

**(4) 포트 이상** – 아무도 쓰지 않는 15999번을 점검하게 한다.

```bash
su - agent-admin -c 'AGENT_PORT=15999 $AGENT_HOME/bin/monitor.sh; echo exit=$?'
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`su - agent-admin -c 'AGENT_PORT=15999 $AGENT_HOME/bin/monitor.sh; echo exit=$?'`**

1. 구성 요소별 상세 분석
   - `su` (Substitute User): 다른 계정으로 바꾼다
   - `-` (--login): 그 계정으로 새로 로그인한 것처럼 환경을 준비한다. 그래야 `/etc/profile.d/`의 환경 변수가 적용된다
   - `agent-admin`: 바꿀 계정이다. 앱과 관제를 실행하는 운영 계정이다
   - `-c` (--command): 뒤의 명령만 실행하고 돌아온다
   - `AGENT_PORT=15999`: 이번 실행에서만 점검할 포트를 바꾼다
   - `$AGENT_HOME/bin/monitor.sh`: 앱과 서버의 상태를 점검하는 관제 스크립트다
   - `;`: 앞 명령의 성공과 관계없이 다음 명령을 실행한다
   - `echo`: 뒤의 글자를 화면에 출력한다
   - `exit=$?`: `$?`는 바로 앞 명령의 종료 코드로 바뀐다. 0은 성공, 0이 아니면 실패다
2. 전체 동작
   - 앱을 끄지 않고 포트 점검이 실패하는 상황을 만든다. 치명적 이상이므로 `exit=1`이 나와야 한다.

</details>

```text
Checking process 'agent-app-linux-x86'... [OK] (PID: 360)
Checking port 15999... [FAIL]
[2026-12-15 12:24:16] [ERROR] TCP port 15999 is not listening
exit=1
```

프로세스가 살아 있어도 포트 점검이 따로 필요한 이유다. 다음은 앱을 끄고 이름만 같고 포트를 열지 않는 시험용 프로세스를 띄운 결과다([14_review.txt](docs/evidence/14_review.txt)). 프로세스만 봤다면 정상으로 판단했을 것이다.

```text
Checking process 'agent-app-linux-x86'... [OK] (PID: 349)
Checking port 15034... [FAIL]
[2026-12-15 12:38:09] [ERROR] TCP port 15034 is not listening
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

</details>

<details>
<summary><b>📂 확인 5: 프로세스 이상 → exit=1 (앱을 끄므로 3절까지 마친 뒤 마지막에 실행)</b></summary>

**(5) 프로세스 이상** – 앱을 종료해야 하므로 **3절까지 마친 뒤 마지막에** 실행한다. `SIGINT`는 Ctrl+C와 같은 신호다.

```bash
pkill -INT -n -x agent-app-linux; sleep 3
su - agent-admin -c '$AGENT_HOME/bin/monitor.sh; echo exit=$?'
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`pkill -INT -n -x agent-app-linux; sleep 3`**

1. 구성 요소별 상세 분석
   - `pkill` (Process Kill): 조건에 맞는 프로세스를 찾아 신호를 보낸다
   - `-INT` (Interrupt): 보낼 신호다. Ctrl+C를 누른 것과 같다
   - `-n` (--newest): 가장 나중에 시작된 것, 즉 앱의 자식 프로세스를 고른다
   - `-x` (--exact): 이름이 정확히 같은 것만 찾는다
   - `agent-app-linux`: 찾을 이름이다. 리눅스는 프로세스 이름을 15자까지만 기억하므로 뒤의 `-x86`을 뺀다
   - `;`: 앞 명령의 성공과 관계없이 다음 명령을 실행한다
   - `sleep`: 뒤에 적은 초만큼 기다린다
   - `3`: 기다릴 시간이다. 3초다
2. 전체 동작
   - 앱을 종료하고 3초 기다린다.

**`su - agent-admin -c '$AGENT_HOME/bin/monitor.sh; echo exit=$?'`**

1. 구성 요소별 상세 분석
   - `su` (Substitute User): 다른 계정으로 바꾼다
   - `-` (--login): 그 계정으로 새로 로그인한 것처럼 환경을 준비한다. 그래야 `/etc/profile.d/`의 환경 변수가 적용된다
   - `agent-admin`: 바꿀 계정이다. 앱과 관제를 실행하는 운영 계정이다
   - `-c` (--command): 뒤의 명령만 실행하고 돌아온다
   - `$AGENT_HOME/bin/monitor.sh`: 앱과 서버의 상태를 점검하는 관제 스크립트다
   - `;`: 앞 명령의 성공과 관계없이 다음 명령을 실행한다
   - `echo`: 뒤의 글자를 화면에 출력한다
   - `exit=$?`: `$?`는 바로 앞 명령의 종료 코드로 바뀐다. 0은 성공, 0이 아니면 실패다
2. 전체 동작
   - 앱이 없는 상태에서 점검한다. `exit=1`이 나와야 한다. 앱을 다시 켜려면 `/opt/agent-src/server/4_app.sh`를 실행한다.

</details>

```text
Checking process 'agent-app-linux-x86'... [FAIL]
[2026-12-15 12:26:46] [ERROR] process 'agent-app-linux-x86' is not running
exit=1
```

</details>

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

- `/var/log/agent-app/monitor.log`에 `[YYYY-MM-DD HH:MM:SS] PID:<PID> CPU:<값>% MEM:<값>% DISK_USED:<값>%` 형식으로 기록한다. 예: `[2026-12-15 12:24:14] PID:360 CPU:3.4% MEM:4.3% DISK_USED:1%`
- 로그는 최대 10MB, 10개 파일을 유지한다.

기록은 `monitor.sh`가, 용량 관리는 리눅스의 표준 회전 도구인 **logrotate**가 맡는다.

<details>
<summary><b>📂 설정 방법</b></summary>

**설정 명령**

```bash
install -o root -g root -m 644 /opt/agent-src/server/logrotate-agent-app.conf /etc/logrotate.d/agent-app
cat > /etc/cron.d/agent-logrotate <<'EOF'
*/5 * * * * root /usr/sbin/logrotate /etc/logrotate.d/agent-app 2>>/var/log/agent-app/monitor_error.log
EOF
chmod 644 /etc/cron.d/agent-logrotate
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`install -o root -g root -m 644 /opt/agent-src/server/logrotate-agent-app.conf /etc/logrotate.d/agent-app`**

1. 구성 요소별 상세 분석
   - `install`: 파일을 복사하거나 폴더를 만들면서 소유자와 권한까지 지정한다
   - `-o root` (--owner): 소유자를 지정한다
   - `-g root` (--group): 그룹을 지정한다
   - `-m 644` (--mode): 권한이다
     - `6`: 소유자는 읽기(4) + 쓰기(2)
     - `4`: 그룹은 읽기
     - `4`: 그 외도 읽기
   - `/opt/agent-src/server/logrotate-agent-app.conf`: 복사할 원본이다
   - `/etc/logrotate.d/` (Directory): 프로그램별 logrotate 설정을 모아 두는 폴더다. 끝의 `.d`는 폴더를 뜻하는 관례다
2. 전체 동작
   - 설정 파일을 복사하면서 root만 고칠 수 있게 한다. 다른 사용자가 고칠 수 있는 설정은 logrotate가 무시하기 때문이다.

```bash
cat > /etc/cron.d/agent-logrotate <<'EOF'
*/5 * * * * root /usr/sbin/logrotate /etc/logrotate.d/agent-app 2>>/var/log/agent-app/monitor_error.log
EOF
```

1. 구성 요소별 상세 분석
   - `cat` (Concatenate): 파일이나 입력받은 내용을 그대로 출력한다
   - `>`: 출력을 화면 대신 파일에 저장한다. 파일이 있으면 덮어쓴다
   - `/etc/cron.d/` (Cron Directory): 시스템 작업의 예약을 파일로 두는 폴더다. 개인 crontab과 달리 실행할 계정을 함께 적는다
   - `<<'EOF'` (End Of File): `EOF`만 적힌 줄이 나올 때까지를 입력으로 쓴다. 작은따옴표로 감싸면 내용의 `$`를 변수로 바꾸지 않는다
   - `*/5 * * * *`: 5분마다 실행한다. 읽는 법은 2.10에 있다
   - `root`: 실행할 계정이다
   - `logrotate` (Log Rotate): 커진 로그를 나눠 보관하고 오래된 것을 지운다
   - `2>>파일`: 오류 출력(2)을 파일 끝에 추가한다
2. 전체 동작
   - cron에게 "5분마다 이 설정으로 logrotate를 실행하라"고 예약한다. logrotate는 스스로 실행되지 않고, 기본 예약은 하루 한 번이라 로그가 급증하면 늦기 때문이다. logrotate는 실행될 때마다 로그 크기를 확인하고, 10MB가 안 되면 아무것도 하지 않는다.

**`chmod 644 /etc/cron.d/agent-logrotate`**

1. 구성 요소별 상세 분석
   - `chmod` (Change Mode): 파일의 권한(mode)을 바꾼다
   - `644`: 소유자, 그룹, 그 외 순서의 권한이다. 소유자는 읽기(4) + 쓰기(2), 나머지는 읽기(4)만 한다
   - `/etc/cron.d/agent-logrotate`: 권한을 바꿀 파일이다
2. 전체 동작
   - 예약 파일도 root만 고칠 수 있게 한다.

</details>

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

1. 구성 요소별 상세 분석
   - `/var/log/agent-app/monitor.log {`부터 `}`까지: 중괄호 안의 규칙을 이 로그에 적용한다
   - `su agent-admin agent-core` (Substitute User): root 대신 이 계정과 그룹의 권한으로 처리한다. 로그 폴더에 그룹 쓰기 권한이 있어 이 설정이 필요하다
   - `size 10M`: 파일이 10MB에 이르면 회전한다. 날짜와 관계없이 크기로만 판단한다
   - `rotate 9`: 회전된 파일을 9개 남긴다. 현재 파일을 더해 **최대 10개**다
   - `missingok` (Missing OK): 로그가 없어도 오류로 처리하지 않는다
   - `notifempty` (Not If Empty): 비어 있으면 회전하지 않는다
   - `nocompress` (No Compress): 압축하지 않는다. 회전된 로그도 `report.sh`가 읽어야 하며, 압축은 보존 정책이 한다
   - `dateext` (Date Extension): 회전된 파일의 이름에 번호 대신 날짜를 붙인다
   - `dateformat .%Y%m%d-%H%M%S`: 붙일 날짜의 모양이다. 연월일-시분초 순서다
   - `extension .log`: 날짜 뒤에 `.log`를 남긴다. 보존 정책의 `*.log` 대상에도 포함된다
   - `create 0660 agent-admin agent-core`: 이름을 바꾼 뒤 이 권한, 소유자, 그룹으로 새 파일을 만든다
2. 전체 동작
   - logrotate가 실행될 때마다 로그의 크기를 본다. 10MB 이상이면 `monitor.log`를 `monitor.<날짜-시각>.log`로 바꾸고 빈 `monitor.log`를 만든다. 회전된 파일이 9개를 넘으면 가장 오래된 것부터 지운다.

</details>

앱 로그 `agent_app.log`에도 같은 한도를 적용하되 `create` 대신 **`copytruncate`** 를 쓴다. 앱은 파일을 계속 열어 두므로 이름을 바꾸면 옛 파일에 계속 쓴다. `copytruncate`는 복사본을 만들고 원본을 비우므로 앱을 재시작하지 않아도 된다. 복사와 비우기 사이에 쓴 줄은 유실될 수 있다.

**회전 순서:** 크기 확인 → `monitor.log`의 이름을 변경 → 새 `monitor.log` 생성 → 9개를 넘는 오래된 파일 삭제. `monitor.sh`는 실행할 때마다 파일을 새로 열므로 다음 기록부터 새 파일에 남는다.

5분마다 확인하므로 10MB를 조금 넘을 수 있다. `monitor.log`는 1분에 약 60바이트씩 늘어 초과분은 수백 바이트 정도다.

</details>

<details>
<summary><b>📂 확인 1: 로그 형식</b></summary>

**확인 명령 – 형식**

```bash
tail -n 3 /var/log/agent-app/monitor.log
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`tail -n 3 /var/log/agent-app/monitor.log`**

1. 구성 요소별 상세 분석
   - `tail` (꼬리): 파일의 끝부분을 보여 준다
   - `-n 3` (--lines): 마지막 3줄만 보여 준다
   - `/var/log/agent-app/monitor.log`: 읽을 파일이다
2. 전체 동작
   - 새 기록은 파일 끝에 붙으므로 가장 최근 기록 3개를 확인한다.

</details>

```text
[2026-12-15 12:24:14] PID:360 CPU:3.4% MEM:4.3% DISK_USED:1%
[2026-12-15 12:24:15] PID:360 CPU:0.2% MEM:4.3% DISK_USED:1%
[2026-12-15 12:24:16] PID:360 CPU:2.6% MEM:4.6% DISK_USED:1%
```

한 줄은 다음과 같이 나뉜다.

| 부분 | 뜻 | 장애를 추적할 때 |
|---|---|---|
| `[2026-12-15 12:24:14]` | 기록 시각. 연-월-일 시:분:초(한국 시간) | 줄이 빠진 시각이 중단된 시각이다 |
| `PID:360` | 앱의 프로세스 번호 | 바뀌었으면 그사이 재시작된 것이다 |
| `CPU:3.4%` | 최근 1초 동안의 전체 CPU 사용률 | 갑자기 오르면 부하나 무한 반복을 의심한다 |
| `MEM:4.3%` | 전체 메모리 사용률 | 내려오지 않고 계속 오르면 누수를 의심한다 |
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

</details>

<details>
<summary><b>📂 확인 2: logrotate 설정 검사</b></summary>

**확인 명령 – 설정 검사.** `-d`는 실제로 회전하지 않고 어떻게 처리할지만 보여 준다.

```bash
logrotate -d /etc/logrotate.d/agent-app 2>&1 | grep -E 'rotating pattern|error|does not need'
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`logrotate -d /etc/logrotate.d/agent-app 2>&1 | grep -E 'rotating pattern|error|does not need'`**

1. 구성 요소별 상세 분석
   - `logrotate` (Log Rotate): 커진 로그를 나눠 보관하고 오래된 것을 지운다
   - `-d` (--debug): 무엇을 할지 출력만 하고 로그를 건드리지 않는다
   - `/etc/logrotate.d/agent-app`: 읽을 설정 파일이다
   - `2>&1`: 오류 출력(2)을 일반 출력(1)과 같은 곳으로 보낸다
   - `|` (Pipe): 앞 명령의 출력을 뒤 명령의 입력으로 넘긴다
   - `grep` (Global Regular Expression Print): 조건에 맞는 줄만 출력한다
   - `-E` (--extended-regexp): `A|B`(A 또는 B) 같은 확장 문법을 쓰게 한다
   - `'rotating pattern|error|does not need'`: 세 문구 중 하나라도 있는 줄을 고른다
2. 전체 동작
   - 설정을 읽어 처리 계획을 출력하고, 필요한 줄만 남긴다. `error`도 조건에 넣어 설정 오류가 있으면 보이게 했다. `logrotate -d`의 내용은 오류 출력으로 나오므로 `2>&1`로 합쳐야 `grep`이 고를 수 있다.

**결과 읽는 법:** `10485760 bytes (9 rotations)`는 10MB(10 × 1024 × 1024바이트)에서 회전하고 9개를 보관한다는 뜻이다. `does not need rotating`은 아직 10MB가 안 되어 회전할 필요가 없다는 뜻이다.

</details>

```text
rotating pattern: /var/log/agent-app/monitor.log  10485760 bytes (9 rotations)
  log does not need rotating (log size is below the 'size' threshold)
rotating pattern: /var/log/agent-app/agent_app.log  10485760 bytes (9 rotations)
  log does not need rotating (log size is below the 'size' threshold)
```

</details>

<details>
<summary><b>📂 확인 3: 10MB 회전과 10개 유지 (시험 폴더)</b></summary>

**실험:** 실제 로그를 건드리지 않도록, 실제 설정에서 경로만 `/tmp/rot`으로 바꾼 사본으로 시험한다. 내용 없이 크기만 정한 `monitor.log`를 만들어 ① 10MB보다 1바이트 작을 때, ② 정확히 10MB일 때 회전시켜 보고, ③ 12번 더 회전시켜 파일 수를 센다(약 15초).

**확인 기준**

| 단계 | 확인할 것 | 근거가 되는 설정 |
|---|---|---|
| ① 10,485,759바이트 | 회전하지 **않는다**. `monitor.log` 하나만 있다 | `size 10M` |
| ② 10,485,760바이트(10MB) | 회전한다. `monitor.<날짜-시각>.log`(10,485,760바이트)와 빈 `monitor.log`(`-rw-rw----`, `agent-admin agent-core`)가 있다 | `size 10M`, `dateext`, `create 0660 agent-admin agent-core` |
| ③ 12번 더 회전(총 13번) | 파일이 **10개**다. 회전된 파일은 가장 최근 9개만 남고, 현재 `monitor.log` 1개를 더해 10개다 | `rotate 9` |

**단계 1: 시험 준비**

```bash
install -d -o agent-admin -g agent-core -m 2770 /tmp/rot
sed 's#/var/log/agent-app#/tmp/rot#' /etc/logrotate.d/agent-app > /tmp/rot.conf
truncate -s 10485759 /tmp/rot/monitor.log
chown agent-admin:agent-core /tmp/rot/monitor.log
chmod 660 /tmp/rot/monitor.log
```

<details>
<summary><b>시험 준비 상세 설명</b> (눌러서 펼치기)</summary>

**`install -d -o agent-admin -g agent-core -m 2770 /tmp/rot`**

1. 구성 요소별 상세 분석
   - `install`: 파일을 복사하거나 폴더를 만들면서 소유자와 권한까지 지정한다
   - `-d` (--directory): 파일 복사가 아니라 폴더를 만든다
   - `-o agent-admin` (--owner): 소유자를 지정한다
   - `-g agent-core` (--group): 그룹을 지정한다
   - `-m 2770` (--mode): 권한이다. 맨 앞의 숫자는 특수 권한이다
     - `2`: setgid(Set Group ID). 안에 만든 파일이 이 폴더의 그룹을 물려받는다
     - `7`: 소유자는 읽기(4) + 쓰기(2) + 들어가기(1)
     - `7`: 그룹도 같다
     - `0`: 그 외는 없음
   - `/tmp/rot`: 만들 폴더다
2. 전체 동작
   - 실제 로그 폴더와 소유자, 그룹, 기본 권한이 같은 시험용 폴더를 만든다.

**`sed 's#/var/log/agent-app#/tmp/rot#' /etc/logrotate.d/agent-app > /tmp/rot.conf`**

1. 구성 요소별 상세 분석
   - `sed` (Stream Editor): 흘러가는 글을 규칙대로 바꾼다
   - `'s#A#B#'` (Substitute): 줄마다 A를 B로 바꾼다. 보통 `s/A/B/`로 쓰지만 경로에 `/`가 있어 `#`으로 구분했다
   - `/etc/logrotate.d/agent-app`: 읽을 원본 설정이다
   - `>`: 출력을 화면 대신 파일에 저장한다. 파일이 있으면 덮어쓴다
   - `/tmp/rot.conf`: 저장할 사본이다
2. 전체 동작
   - 실제 설정에서 로그 경로만 시험용 폴더로 바꾼 사본을 만든다. 회전 규칙(`size 10M`, `rotate 9` 등)은 그대로이고 원본 설정도 그대로다. 사본에는 `agent_app.log` 규칙도 들어 있지만, 시험 폴더에 그 파일이 없으므로 `missingok`에 따라 건너뛴다.

**`truncate -s 10485759 /tmp/rot/monitor.log`**

1. 구성 요소별 상세 분석
   - `truncate` (잘라 내다): 파일을 지정한 크기로 맞춘다. 파일이 없으면 만든다
   - `-s 10485759` (--size): 크기다. 10MB(10 × 1024 × 1024 = 10,485,760바이트)보다 1바이트 작다
   - `/tmp/rot/monitor.log`: 크기를 맞출 파일이다
2. 전체 동작
   - 내용을 쓰지 않고도 회전 기준 바로 아래 크기의 파일을 만든다.

**`chown agent-admin:agent-core /tmp/rot/monitor.log`**

1. 구성 요소별 상세 분석
   - `chown` (Change Owner): 파일의 소유자와 그룹을 바꾼다
   - `agent-admin:agent-core`: `소유자:그룹`이다
   - `/tmp/rot/monitor.log`: 소유자를 바꿀 파일이다
2. 전체 동작
   - root가 만든 시험용 파일의 소유자를 실제 로그와 같게 바꾼다.

**`chmod 660 /tmp/rot/monitor.log`**

1. 구성 요소별 상세 분석
   - `chmod` (Change Mode): 파일의 권한을 바꾼다
   - `660`: 소유자와 그룹은 읽기(4) + 쓰기(2), 그 외는 없음이다
   - `/tmp/rot/monitor.log`: 권한을 바꿀 파일이다
2. 전체 동작
   - 권한도 실제 로그(`-rw-rw----`)와 같게 맞춘다. 이 줄이 없으면 root가 만든 파일의 기본 권한(644)이 회전된 파일에 그대로 남아, 설정이 잘못된 것처럼 보인다.

</details>

**단계 2: 10MB보다 1바이트 작을 때 → 회전하지 않아야 한다**

```bash
logrotate -s /tmp/rot.state /tmp/rot.conf
ls -l /tmp/rot
```

**단계 3: 정확히 10MB일 때 → 회전해야 한다**

```bash
truncate -s 10M /tmp/rot/monitor.log
logrotate -s /tmp/rot.state /tmp/rot.conf
ls -l /tmp/rot
```

<details>
<summary><b>회전 실행 상세 설명</b> (눌러서 펼치기)</summary>

**`logrotate -s /tmp/rot.state /tmp/rot.conf`**

1. 구성 요소별 상세 분석
   - `logrotate` (Log Rotate): 커진 로그를 나눠 보관하고 오래된 것을 지운다
   - `-s /tmp/rot.state` (--state): 마지막 회전 시각을 적어 두는 상태 파일이다. 없으면 logrotate가 만든다
   - `/tmp/rot.conf`: 읽을 설정 파일이다
2. 전체 동작
   - 시험용 설정대로 실제로 회전한다. 상태 파일을 따로 써서 진짜 회전 기록(`/var/lib/logrotate/status`)과 섞이지 않게 한다.

**`truncate -s 10M /tmp/rot/monitor.log`**

1. 구성 요소별 상세 분석
   - `truncate` (잘라 내다): 파일을 지정한 크기로 맞춘다
   - `-s 10M` (--size): 크기다. 10MB(10,485,760바이트)이다
   - `/tmp/rot/monitor.log`: 크기를 맞출 파일이다
2. 전체 동작
   - 1바이트를 더해 회전 기준에 정확히 맞춘다.

**`ls -l /tmp/rot`**

1. 구성 요소별 상세 분석
   - `ls` (List): 파일 목록을 보여 준다
   - `-l` (Long): 권한, 소유자, 그룹, 크기까지 자세히 보여 준다
   - `/tmp/rot`: 확인할 폴더다
2. 전체 동작
   - 회전 전후의 파일 이름, 크기, 권한을 비교한다.

</details>

**단계 4: 12번 더 회전 → 10개만 남아야 한다**

```bash
for i in $(seq 12); do truncate -s 10M /tmp/rot/monitor.log; sleep 1; logrotate -s /tmp/rot.state /tmp/rot.conf; done
ls /tmp/rot
ls /tmp/rot | wc -l
```

<details>
<summary><b>12번 반복과 개수 확인 상세 설명</b> (눌러서 펼치기)</summary>

**`for i in $(seq 12); do truncate -s 10M /tmp/rot/monitor.log; sleep 1; logrotate -s /tmp/rot.state /tmp/rot.conf; done`**

1. 구성 요소별 상세 분석
   - `for`: 뒤에 적은 값을 하나씩 변수에 넣고, `do`와 `done` 사이를 반복한다
   - `i`: 반복할 때마다 값이 들어가는 변수다. 여기서는 횟수를 세는 데만 쓴다
   - `$(seq 12)`: 괄호 안 명령의 출력으로 바뀐다
   - `seq` (Sequence): 연속된 숫자를 출력한다. `seq 12`는 1부터 12까지다
   - `do`, `done`: 반복할 명령의 시작과 끝이다
   - `truncate -s 10M /tmp/rot/monitor.log`: 회전 뒤 새로 생긴 빈 `monitor.log`를 다시 10MB로 키운다
   - `sleep 1`: 1초 기다린다
   - `logrotate -s /tmp/rot.state /tmp/rot.conf`: 회전한다
2. 전체 동작
   - "10MB로 키우기 → 1초 쉬기 → 회전"을 12번 반복한다. 회전된 파일 이름에 초까지 들어가므로(`dateformat .%Y%m%d-%H%M%S`), 1초 쉬지 않으면 같은 이름이 생겨 회전이 실패한다.

**`ls /tmp/rot | wc -l`**

1. 구성 요소별 상세 분석
   - `ls` (List): 파일 목록을 보여 준다
   - `/tmp/rot`: 확인할 폴더다
   - `|` (Pipe): 앞 명령의 출력을 뒤 명령의 입력으로 넘긴다
   - `wc` (Word Count): 줄, 단어, 글자 수를 센다
   - `-l` (--lines): 줄 수만 센다
2. 전체 동작
   - 파일 목록의 줄 수, 즉 파일 개수를 센다.

</details>

**단계 5: 정리**

```bash
rm -r /tmp/rot /tmp/rot.conf /tmp/rot.state
```

<details>
<summary><b>시험 파일 정리 상세 설명</b> (눌러서 펼치기)</summary>

**`rm -r /tmp/rot /tmp/rot.conf /tmp/rot.state`**

1. 구성 요소별 상세 분석
   - `rm` (Remove): 파일을 지운다
   - `-r` (--recursive): 폴더와 그 안의 내용까지 지운다
   - `/tmp/rot`: 지울 폴더다
   - `/tmp/rot.conf`: 지울 파일이다
   - `/tmp/rot.state`: 지울 파일이다
2. 전체 동작
   - 시험용 폴더와 파일을 지운다. 회전된 파일이 하나에 10MB씩이라 남겨 두면 약 90MB를 차지한다.

</details>

**결과**

```text
$ ls -l /tmp/rot                (단계 2: 10,485,759바이트에서 logrotate 실행 후)
total 0
-rw-rw---- 1 agent-admin agent-core 10485759 Dec 18 18:44 monitor.log

$ ls -l /tmp/rot                (단계 3: 10,485,760바이트에서 logrotate 실행 후)
total 4
-rw-rw---- 1 agent-admin agent-core 10485760 Dec 18 18:44 monitor.20261218-184422.log
-rw-rw---- 1 agent-admin agent-core        0 Dec 18 18:44 monitor.log

$ ls /tmp/rot                   (단계 4: 12번 더 회전한 뒤)
monitor.20261218-184426.log
monitor.20261218-184427.log
monitor.20261218-184428.log
monitor.20261218-184429.log
monitor.20261218-184430.log
monitor.20261218-184431.log
monitor.20261218-184432.log
monitor.20261218-184433.log
monitor.20261218-184434.log
monitor.log

$ ls /tmp/rot | wc -l
10
```

**결과 읽는 법**

| 단계 | 결과 | 판정 |
|---|---|---|
| ② | 10,485,759바이트에서는 `monitor.log` 하나뿐이다 | 기준 미만은 회전하지 않음 |
| ③ | 10,485,760바이트에서 `monitor.20261218-184422.log`로 이름이 바뀌고, 빈 `monitor.log`가 `-rw-rw---- agent-admin agent-core`로 새로 생겼다 | 10MB에서 회전, 새 파일의 주인과 권한이 설정과 같음 |
| ④ | 13번 회전했는데 회전된 파일은 18:44:26 ~ 18:44:34의 9개뿐이다. 처음 회전된 `184422`를 포함한 오래된 4개는 지워졌다 | 현재 파일을 더해 **10개** 유지 |

증거: [08_rotation.txt](docs/evidence/08_rotation.txt)의 (6)

</details>

<details>
<summary><b>📂 확인 4: 실제 로그 폴더에서 회전 (직접 실행과 cron 자동 실행)</b></summary>

**실험:** 확인 3은 내용이 없는 파일로 시험했다. 여기서는 실제 `/var/log/agent-app/monitor.log`에 실제 형식의 로그 줄을 덧붙여 10MB를 넘긴 뒤, ① logrotate를 직접 실행해 회전시키고, ② 한 번 더 채운 뒤 아무것도 하지 않고 cron이 5분마다 실행하는 logrotate가 회전시키는지 본다.

**실제 로그를 쓰므로 3절까지 마친 뒤에 실행한다.** 시험 줄이 섞이면 3.1 `report.sh`의 통계와 줄 수가 달라지기 때문이다. 원래 내용은 먼저 복사해 두고 마지막에 되돌린다.

**확인 기준**

| 단계 | 확인할 것 |
|---|---|
| ① 채운 직후 | `monitor.log`가 회전 기준인 10,485,760바이트보다 크다 |
| ① logrotate 직접 실행 후 | 그 파일이 `monitor.<날짜-시각>.log`로 바뀌고, 빈 `monitor.log`가 새로 생겼다 |
| ① 다음 기록 | `monitor.sh`가 쓴 줄은 새 `monitor.log`에만 있다 |
| ② cron 자동 실행 | logrotate를 직접 실행하지 않아도 5분 단위 시각(0분, 5분, 10분처럼 5의 배수인 분) 직후에 회전된 파일이 하나 더 생기고, cron의 `monitor.sh`가 새 `monitor.log`에 기록을 이어 간다 |

**단계 1: 원래 로그 보관과 10MB 채우기**

```bash
cd /var/log/agent-app
cp -p monitor.log /tmp/monitor.bak
yes '[2026-01-01 00:00:00] PID:999 CPU:1.0% MEM:4.0% DISK_USED:1%' | head -n 171900 >> monitor.log
ls -l monitor.*
```

<details>
<summary><b>10MB 채우기 상세 설명</b> (눌러서 펼치기)</summary>

**`cd /var/log/agent-app`**

1. 구성 요소별 상세 분석
   - `cd` (Change Directory): 작업할 폴더를 바꾼다
   - `/var/log/agent-app`: 로그 폴더다
2. 전체 동작
   - 로그 폴더로 이동해 뒤의 명령에서 파일 이름만 쓸 수 있게 한다.

**`cp -p monitor.log /tmp/monitor.bak`**

1. 구성 요소별 상세 분석
   - `cp` (Copy): 파일을 복사한다
   - `-p` (--preserve): 권한과 수정 시각도 그대로 복사한다
   - `monitor.log`: 복사할 원본이다
   - `/tmp/monitor.bak` (Backup): 복사본을 둘 곳이다
2. 전체 동작
   - 지금까지의 실제 기록을 따로 보관한다.

**`yes '[2026-01-01 00:00:00] PID:999 CPU:1.0% MEM:4.0% DISK_USED:1%' | head -n 171900 >> monitor.log`**

1. 구성 요소별 상세 분석
   - `yes '글자'`: 주어진 글자를 한 줄씩 끝없이 출력한다. 여기서는 로그와 같은 형식의 한 줄이다
   - `|` (Pipe): 앞의 출력을 `head`의 입력으로 넘긴다
   - `head -n 171900` (--lines): 앞의 171900줄만 남긴다. 한 줄이 61바이트이므로 약 10.5MB(10,485,900바이트)다
   - `>> monitor.log`: 파일 끝에 덧붙인다. 원래 있던 기록은 지우지 않는다
2. 전체 동작
   - `monitor.log`를 회전 기준인 10,485,760바이트보다 크게 만든다.

**`ls -l monitor.*`**

1. 구성 요소별 상세 분석
   - `ls` (List): 파일 목록을 보여 준다
   - `-l` (Long): 권한, 소유자, 크기, 시각까지 자세히 보여 준다
   - `monitor.*`: `monitor.`으로 시작하는 파일이다. 현재 로그와 회전된 로그가 모두 해당한다
2. 전체 동작
   - `monitor.log`의 크기가 10,485,760바이트보다 큰지 확인한다.

</details>

**단계 2: logrotate 직접 실행과 다음 기록 확인**

```bash
/usr/sbin/logrotate /etc/logrotate.d/agent-app
ls -l monitor.*
su - agent-admin -c '$AGENT_HOME/bin/monitor.sh > /dev/null'
cat monitor.log
```

채운 뒤 이 단계 전에 5분 단위 시각이 지나면 cron이 먼저 회전시킨다. 그때는 직접 실행한 logrotate가 할 일이 없지만, `ls -l` 결과는 같다.

<details>
<summary><b>회전과 새 기록 확인 상세 설명</b> (눌러서 펼치기)</summary>

**`/usr/sbin/logrotate /etc/logrotate.d/agent-app`**

1. 구성 요소별 상세 분석
   - `/usr/sbin/logrotate` (Log Rotate): 로그를 회전하는 도구다
   - `/etc/logrotate.d/agent-app`: 2.9에서 설치한 설정 파일이다
2. 전체 동작
   - cron이 5분마다 실행하는 것과 같은 명령이다. 10MB를 넘었으므로 이름을 바꾸고 빈 `monitor.log`를 만든다.

**`su - agent-admin -c '$AGENT_HOME/bin/monitor.sh > /dev/null'`**

1. 구성 요소별 상세 분석
   - `su - agent-admin -c` (Substitute User): `agent-admin`으로 로그인한 환경에서 뒤의 명령을 실행한다
   - `$AGENT_HOME/bin/monitor.sh`: 로그에 한 줄을 추가하는 관제 스크립트다
   - `> /dev/null`: 화면 출력을 버린다
2. 전체 동작
   - 다음 기록을 바로 만든다. cron이 켜져 있으면 기다려도 1분 안에 기록된다.

**`cat monitor.log`**

1. 구성 요소별 상세 분석
   - `cat` (Concatenate): 파일의 내용을 그대로 출력한다
   - `monitor.log`: 회전 뒤에 새로 만들어진 파일이다
2. 전체 동작
   - 새 파일에 회전 뒤의 기록만 있는지 확인한다.

</details>

**단계 3: cron이 자동으로 회전하는지 확인**

다시 10MB를 넘긴 뒤 logrotate를 실행하지 않고 기다린다. cron의 logrotate는 5분 단위 시각에 실행되므로 최대 5분쯤 걸린다.

```bash
yes '[2026-01-01 00:00:00] PID:999 CPU:1.0% MEM:4.0% DISK_USED:1%' | head -n 171900 >> monitor.log
date '+%F %T'; ls -l monitor.*
while [ $(stat -c %s monitor.log) -ge 10485760 ]; do sleep 5; done; sleep 60
date '+%F %T'; ls -l monitor.*
cat monitor.log
```

<details>
<summary><b>자동 회전 대기 상세 설명</b> (눌러서 펼치기)</summary>

**`date '+%F %T'; ls -l monitor.*`**

1. 구성 요소별 상세 분석
   - `date` (날짜): 현재 날짜와 시각을 출력한다
   - `'+%F %T'` (Format): `연-월-일 시:분:초` 형식이다
   - `;`: 앞 명령의 성공과 관계없이 다음 명령을 실행한다
   - `ls -l monitor.*`: `monitor.`으로 시작하는 파일을 자세히 보여 준다
2. 전체 동작
   - 기다리기 전과 후의 시각과 파일을 남겨, 언제 회전됐는지 비교할 수 있게 한다.

**`while [ $(stat -c %s monitor.log) -ge 10485760 ]; do sleep 5; done; sleep 60`**

1. 구성 요소별 상세 분석
   - `while 조건; do 명령; done`: 조건이 맞는 동안 명령을 반복한다
   - `stat -c %s monitor.log` (Status): 파일 정보 중 크기(`%s`, 바이트)만 출력한다
   - `$(stat -c %s monitor.log)`: 괄호 안 명령의 출력, 즉 크기 숫자로 바뀐다
   - `[ A -ge B ]`: A가 B보다 크거나 같은지(Greater or Equal) 검사한다
   - `10485760`: 회전 기준(10MB)이다
   - `sleep 5`: 5초 기다린다
   - `sleep 60`: 회전된 뒤 1분 더 기다린다. 그동안 cron의 `monitor.sh`가 새 파일에 한 줄을 쓴다
2. 전체 동작
   - `monitor.log`가 10MB 이상인 동안 5초마다 다시 본다. cron의 logrotate가 회전시키면 새 `monitor.log`가 작아져 반복이 끝나고, 1분 뒤에 다음 명령으로 넘어간다.

</details>

**단계 4: 원래대로 되돌리기**

```bash
rm monitor.$(date +%Y%m%d)-*.log
cat /tmp/monitor.bak > monitor.log
rm /tmp/monitor.bak
cd
```

<details>
<summary><b>원래대로 되돌리기 상세 설명</b> (눌러서 펼치기)</summary>

**`rm monitor.$(date +%Y%m%d)-*.log`**

1. 구성 요소별 상세 분석
   - `rm` (Remove): 파일을 지운다
   - `$(date +%Y%m%d)`: 오늘 날짜로 바뀐다. 예를 들면 `20261215`다
   - `-*.log`: 뒤의 시각은 무엇이든 해당한다
2. 전체 동작
   - 단계 2와 3에서 만든 회전 파일을 지운다. 오늘 회전된 파일을 모두 지우므로, 시험 전에 오늘 회전된 로그가 있었다면 파일 이름을 직접 적어 지운다.

**`cat /tmp/monitor.bak > monitor.log`**

1. 구성 요소별 상세 분석
   - `cat` (Concatenate): 파일의 내용을 그대로 출력한다
   - `/tmp/monitor.bak`: 보관해 둔 원래 기록이다
   - `> monitor.log`: 내용을 이것으로 바꾼다. 파일 자체는 그대로이므로 소유자와 권한이 유지된다
2. 전체 동작
   - 로그를 시험 전의 내용으로 되돌린다. 시험하는 동안 기록된 줄은 없어진다.

**`rm /tmp/monitor.bak`**

1. 구성 요소별 상세 분석
   - `rm` (Remove): 파일을 지운다
   - `/tmp/monitor.bak`: 지울 복사본이다
2. 전체 동작
   - 다 쓴 복사본을 지운다.

**`cd`**

1. 구성 요소별 상세 분석
   - `cd` (Change Directory): 폴더를 적지 않으면 그 계정의 홈 폴더로 이동한다
2. 전체 동작
   - 로그 폴더에서 나온다.

</details>

**결과 – 단계 1, 2 (직접 실행)**

```text
$ ls -l monitor.*
-rw-rw----+ 1 agent-admin agent-core 10486022 Dec 15 13:53 monitor.log

$ /usr/sbin/logrotate /etc/logrotate.d/agent-app

$ ls -l monitor.*
-rw-rw----+ 1 agent-admin agent-core 10486022 Dec 15 13:53 monitor.20261215-135321.log
-rw-rw----+ 1 agent-admin agent-core        0 Dec 15 13:53 monitor.log

$ su - agent-admin -c '$AGENT_HOME/bin/monitor.sh > /dev/null'

$ cat monitor.log
[2026-12-15 13:53:22] PID:288 CPU:3.4% MEM:17.3% DISK_USED:1%
```

증거: [16_hands_on.txt](docs/evidence/16_hands_on.txt)의 (2)

**결과 – 단계 3 (cron 자동 실행)**

```text
$ date '+%F %T'; ls -l monitor.*                  (채운 직후)
2026-12-15 12:32:04
-rw-rw----+ 1 agent-admin agent-core 10485961 Dec 15 12:32 monitor.log

$ date '+%F %T'; ls -l monitor.*                  (회전되고 1분 뒤)
2026-12-15 12:36:07
-rw-rw----+ 1 agent-admin agent-core 10486083 Dec 15 12:34 monitor.20261215-123501.log
-rw-rw----+ 1 agent-admin agent-core      122 Dec 15 12:36 monitor.log

$ cat monitor.log
[2026-12-15 12:35:03] PID:388 CPU:1.5% MEM:4.0% DISK_USED:1%
[2026-12-15 12:36:02] PID:388 CPU:3.2% MEM:5.0% DISK_USED:1%
```

증거: [08_rotation.txt](docs/evidence/08_rotation.txt)의 (5). 이 기록은 단계 2 없이 따로 실행한 것이라 `ls`에 회전된 파일이 하나만 보인다. 단계 2에 이어서 하면 단계 2에서 회전된 파일도 함께 보인다.

**결과 읽는 법**

| 단계 | 결과 | 판정 |
|---|---|---|
| ① 채운 직후 | 10,486,022바이트로 기준 10,485,760바이트보다 크다 | 회전 조건을 만족 |
| ① 직접 실행 | `monitor.20261215-135321.log`로 바뀌고 빈 `monitor.log`가 생겼다 | 10MB를 넘으면 회전 |
| ① 다음 기록 | 새 `monitor.log`에 13:53:22의 한 줄만 있다 | 회전 뒤 기록이 새 파일에 이어짐 |
| ② cron 자동 실행 | 12:32에 채웠고, 직접 실행하지 않았는데 12:35에 `monitor.20261215-123501.log`가 생겼다. 새 `monitor.log`에는 12:35, 12:36의 두 줄이 있다 | cron이 5분 단위 시각에 자동으로 회전하고, cron의 `monitor.sh`가 새 파일에 기록 |

이 밖에 실제 로그 폴더에서 10MB 직전(10,485,719바이트)에는 회전하지 않고, `monitor.sh`가 한 줄을 더 써서 넘은 순간(10,485,780바이트) 회전하며, 회전 전의 171,898줄이 회전된 파일에 모두 남는 것도 확인했다. 증거: [08_rotation.txt](docs/evidence/08_rotation.txt)의 (2), (3)

</details>

**판정: 정상.** 로그 형식이 요구사항과 같다. 10,485,759바이트에서는 회전하지 않고 10MB(10,485,760바이트)에서 회전하며, 13번 회전한 뒤에도 파일은 10개다. 실제 로그 폴더에서도 같고, 회전은 cron이 5분마다 자동으로 실행한다. 증거: [08_rotation.txt](docs/evidence/08_rotation.txt), [16_hands_on.txt](docs/evidence/16_hands_on.txt)

<details>
<summary><b>📂 참고: 크기 기준 회전과 시간 기준 보존의 차이</b></summary>

**크기 기준 회전과 시간 기준 보존의 차이:** 막으려는 문제가 달라 둘 다 필요하다.

| | 회전(logrotate, 2.9) | 보존 정책(`log_retention.sh`, 3.2) |
|---|---|---|
| 기준 | 크기: 10MB, 10개 | 시간: 7일 압축, 30일 삭제 |
| 설정 | `server/logrotate-agent-app.conf` | `bin/log_retention.sh` |
| 실행 시점 | 5분마다 | 매일 03:10 |
| 대상 | `monitor.log`, `agent_app.log` | 로그 폴더의 모든 `*.log` |
| 막는 문제 | 갑자기 늘어난 로그 | 조금씩 쌓인 오래된 로그 |

</details>

### 2.10 cron 자동 실행

**요구사항**

- `agent-admin`의 crontab으로 `monitor.sh`를 매분 실행한다.
- 1~2분 안에 `monitor.log`에 새 줄이 자동으로 쌓인다.

| 실행 계정 | 실행 주기 | 스크립트 |
|---|---|---|
| **`agent-admin`** | **매분** | `monitor.sh` |
| `agent-admin` | 매일 03:10 | `log_retention.sh`(보너스 2) |
| `root`(처리는 `agent-admin` 권한) | 5분마다 | logrotate(2.9) |

<details>
<summary><b>📂 설정 방법</b></summary>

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

```bash
crontab -u agent-admin - <<'EOF'
SHELL=/bin/bash
AGENT_HOME=/home/agent-admin/agent-app
AGENT_PORT=15034
AGENT_LOG_DIR=/var/log/agent-app
* * * * * /home/agent-admin/agent-app/bin/monitor.sh >/dev/null 2>>/var/log/agent-app/monitor_error.log
10 3 * * * /home/agent-admin/agent-app/bin/log_retention.sh >/dev/null 2>>/var/log/agent-app/monitor_error.log
EOF
```

1. 구성 요소별 상세 분석
   - `crontab` (Cron Table): cron의 예약표를 등록하거나 보여 준다
   - `-u agent-admin` (User): 대상 계정이다
   - 끝의 `-`: 파일 대신 이어지는 입력을 읽는다
   - `<<'EOF'` (End Of File): `EOF`만 적힌 줄이 나올 때까지를 입력으로 쓴다. 작은따옴표로 감싸면 내용의 `$`를 변수로 바꾸지 않는다
   - `SHELL=/bin/bash`: 명령을 bash로 실행하게 한다. cron의 기본은 `/bin/sh`이다
   - `AGENT_HOME=/home/agent-admin/agent-app`, `AGENT_PORT=15034`, `AGENT_LOG_DIR=/var/log/agent-app`: cron은 로그인 셸이 아니어서 2.5의 변수를 읽지 않으므로 따로 적는다
   - `* * * * *`: 실행할 시각이다. 분, 시, 일, 월, 요일 순서이며 `*`는 "매번"이다
   - `>/dev/null`: 화면 출력을 버린다. 수치는 `monitor.log`에 이미 있다
   - `2>>파일`: 오류 출력(2)을 파일 끝에 추가한다
2. 전체 동작
   - `agent-admin`의 예약표 **전체를** 이 내용으로 바꾼다. 이후 매분 `monitor.sh`가, 매일 03:10에 `log_retention.sh`가 `agent-admin` 권한으로 실행된다. 실패 사유는 `monitor_error.log`에 쌓인다.

**`cron`**

1. 구성 요소별 상세 분석
   - `cron` (그리스어 chronos(시간)): 정해진 시각에 명령을 실행하는 프로그램이다
2. 전체 동작
   - 예약 실행기를 백그라운드로 시작한다. 매분 예약표를 보고 시각이 맞는 명령을 실행한다. 컨테이너에는 프로그램을 자동으로 켜 주는 systemd가 없어 직접 실행한다.

**시각 읽는 법**

| 예약 | 분 | 시 | 일 | 월 | 요일 | 뜻 |
|---|---|---|---|---|---|---|
| `* * * * *` | 매번 | 매번 | 매번 | 매번 | 매번 | 매분 |
| `*/5 * * * *` | 5분마다 | 매번 | 매번 | 매번 | 매번 | 5분마다 |
| `10 3 * * *` | 10 | 3 | 매번 | 매번 | 매번 | 매일 03:10 |

</details>

</details>

<details>
<summary><b>📂 확인 방법과 결과</b></summary>

**확인 명령**

```bash
crontab -l -u agent-admin
date '+%F %T'; wc -l < /var/log/agent-app/monitor.log
sleep 130
date '+%F %T'; wc -l < /var/log/agent-app/monitor.log
tail -n 3 /var/log/agent-app/monitor.log
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`crontab -l -u agent-admin`**

1. 구성 요소별 상세 분석
   - `crontab` (Cron Table): cron의 예약표를 등록하거나 보여 준다
   - `-l` (List): 등록된 예약을 출력한다
   - `-u agent-admin` (User): 대상 계정이다. 다른 계정의 예약표를 다루려면 root여야 한다
2. 전체 동작
   - 앞에서 등록한 내용이 그대로 나오는지 확인한다.

**`date '+%F %T'; wc -l < /var/log/agent-app/monitor.log`**

1. 구성 요소별 상세 분석
   - `date`: 현재 시각을 출력한다
   - `'+%F %T'` (Full date, Time): 출력할 모양이다. `%F`는 연-월-일, `%T`는 시:분:초다
   - `;`: 앞 명령의 성공과 관계없이 다음 명령을 실행한다
   - `wc` (Word Count): 줄, 단어, 글자 수를 센다
   - `-l` (--lines): 줄 수만 센다
   - `<`: 파일의 내용을 명령의 입력으로 넘긴다
   - `/var/log/agent-app/monitor.log`: 줄 수를 셀 파일이다
2. 전체 동작
   - 지금 시각과 로그의 줄 수를 함께 본다. `monitor.sh`가 한 번 실행되면 한 줄 늘어난다.

**`sleep 130`**

1. 구성 요소별 상세 분석
   - `sleep`: 뒤에 적은 초만큼 기다린다
   - `130`: 기다릴 시간이다. 130초다
2. 전체 동작
   - 130초(2분 10초)를 기다린다. cron은 매분 0초에 실행하므로 그동안 적어도 두 번 실행된다. 다음 줄에서 시각과 줄 수를 다시 본다.

**`tail -n 3 /var/log/agent-app/monitor.log`**

1. 구성 요소별 상세 분석
   - `tail` (꼬리): 파일의 끝부분을 보여 준다
   - `-n 3` (--lines): 마지막 3줄만 보여 준다
   - `/var/log/agent-app/monitor.log`: 읽을 파일이다
2. 전체 동작
   - 늘어난 기록이 1분 간격인지 확인한다.

줄이 늘지 않으면 `pgrep -x cron`으로 cron이 실행 중인지 보고, `/var/log/agent-app/monitor_error.log`에서 오류를 확인한다.

</details>

**결과** (`crontab -l`은 위에서 등록한 내용과 같아 생략)

```text
$ date '+%F %T'; wc -l < /var/log/agent-app/monitor.log
2026-12-15 12:24:33
3

$ sleep 130                 (출력 없음)

$ date '+%F %T'; wc -l < /var/log/agent-app/monitor.log
2026-12-15 12:26:43
5

$ tail -n 3 /var/log/agent-app/monitor.log
[2026-12-15 12:24:16] PID:360 CPU:2.6% MEM:4.6% DISK_USED:1%
[2026-12-15 12:25:02] PID:360 CPU:2.9% MEM:5.1% DISK_USED:1%
[2026-12-15 12:26:02] PID:360 CPU:3.9% MEM:4.4% DISK_USED:1%
```

</details>

**판정: 정상.** 직접 실행하지 않고 130초를 기다리는 동안 3줄에서 5줄로 늘었고, 12:25와 12:26에 한 줄씩 기록됐다. 증거: [07_cron.txt](docs/evidence/07_cron.txt)

<details>
<summary><b>📂 참고: crontab에는 없는 logrotate가 5분마다 실행되는 이유</b></summary>

위의 crontab에는 `monitor.sh`와 `log_retention.sh`만 있다. logrotate의 예약은 2.9에서 만든 **`/etc/cron.d/agent-logrotate`** 파일에 있다. 예약을 적는 곳이 두 군데이고, cron 프로그램 하나가 매분 두 곳을 모두 확인한다.

```text
              ┌─ agent-admin의 crontab  (/var/spool/cron/crontabs/agent-admin)
              │      매분          monitor.sh
cron (1개) ───┤      매일 03:10    log_retention.sh
              │
              └─ /etc/cron.d/agent-logrotate
                     5분마다       logrotate
```

| | 사용자 crontab | `/etc/cron.d/` |
|---|---|---|
| 만드는 방법 | `crontab -u agent-admin -` | 폴더에 파일을 만든다. 등록하는 명령은 없다 |
| 실행 계정 | crontab의 주인(`agent-admin`) | 줄마다 직접 적는다(`root`) |
| 한 줄의 형식 | `시각 명령` | `시각 계정 명령` |
| 확인 명령 | `crontab -l -u agent-admin` | `cat /etc/cron.d/agent-logrotate` |

`crontab -l`은 사용자 crontab만 보여 주므로 여기에는 logrotate가 나오지 않는다.

**두 곳으로 나눈 이유**

- **`monitor.sh`:** 과제가 `agent-admin`의 crontab으로 등록하라고 했다.
- **logrotate:** 회전한 시각을 root만 쓸 수 있는 `/var/lib/logrotate/`에 저장하므로 root로 시작해야 한다. 로그를 다룰 때는 설정의 `su`에 따라 `agent-admin` 권한으로 바꾼다.

**이름이 비슷한 두 파일**

| 파일 | 정하는 것 |
|---|---|
| `/etc/cron.d/agent-logrotate` | **언제** 실행할지(5분마다) |
| `/etc/logrotate.d/agent-app` | **어떻게** 처리할지(10MB, 10개) |

앞의 파일이 없으면 Ubuntu에 기본으로 들어 있는 하루 한 번(06:25)의 예약만 남는다. 로그가 급증하면 늦으므로 5분마다 실행하는 예약을 따로 만들었다.

</details>

## 3. 보너스 과제

### 3.1 report.sh – 요약 리포트

**요구사항**

- `monitor.log`를 분석해 CPU/MEM/DISK의 평균·최대·최소와 샘플 수를 출력한다.
- (선택) 시작/종료 시각을 받아 해당 구간만 분석한다.

**설정 명령:** 없다. 2.7에서 함께 설치했다.

<details>
<summary><b>📂 확인 방법과 결과</b></summary>

**확인 명령**

```bash
su - agent-admin -c '$AGENT_HOME/bin/report.sh'
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`su - agent-admin -c '$AGENT_HOME/bin/report.sh'`**

1. 구성 요소별 상세 분석
   - `su` (Substitute User): 다른 계정으로 바꾼다
   - `-` (--login): 그 계정으로 새로 로그인한 것처럼 환경을 준비한다. 그래야 `/etc/profile.d/`의 환경 변수가 적용된다
   - `agent-admin`: 바꿀 계정이다. 앱과 관제를 실행하는 운영 계정이다
   - `-c` (--command): 뒤의 명령만 실행하고 돌아온다
   - `report.sh`: 로그를 분석하는 스크립트다
2. 전체 동작
   - 로그를 읽을 수 있는 `agent-admin`으로 실행한다. 옵션이 없으면 회전된 로그까지 모든 기록의 평균, 최대, 최소를 계산한다.

**결과 읽는 법:** `Maximum : 3.9% at 2026-12-15 12:26:02`은 최댓값과 그 값이 기록된 시각이다. `Data Points`는 분석한 줄 수, `Period`는 첫 기록과 마지막 기록의 시각이다.

</details>

**결과**

```text
====== STATISTICS REPORT ======
[CPU]
Average : 2.6%
Maximum : 3.9% at 2026-12-15 12:26:02
Minimum : 0.2% at 2026-12-15 12:24:15
[Memory]
Average : 4.5%
Maximum : 5.1% at 2026-12-15 12:25:02
Minimum : 4.3% at 2026-12-15 12:24:14
[Disk]
Average : 1.0%
Maximum : 1.0% at 2026-12-15 12:24:14
Minimum : 1.0% at 2026-12-15 12:24:14
[Samples]
Data Points: 5 samples
Period     : 2026-12-15 12:24:14 ~ 2026-12-15 12:26:02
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

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

```bash
cat > /tmp/sample.log <<EOF
[2026-02-25 13:58:01] PID:100 CPU:10.2% MEM:3.2% DISK_USED:23%
[2026-02-25 13:59:01] PID:100 CPU:18.7% MEM:5.0% DISK_USED:23%
[2026-02-25 14:00:01] PID:100 CPU:25.3% MEM:9.8% DISK_USED:23%
EOF
```

1. 구성 요소별 상세 분석
   - `cat` (Concatenate): 파일이나 입력받은 내용을 그대로 출력한다
   - `>`: 출력을 화면 대신 파일에 저장한다. 파일이 있으면 덮어쓴다
   - `/tmp/sample.log`: 저장할 파일이다
   - `<<EOF` (End Of File): `EOF`만 적힌 줄이 나올 때까지를 입력으로 쓴다
2. 전체 동작
   - 답을 미리 계산할 수 있는 예시 로그 3줄을 만든다.

**`$AGENT_HOME/bin/report.sh -f /tmp/sample.log`**

1. 구성 요소별 상세 분석
   - `$AGENT_HOME/bin/report.sh`: 로그를 분석해 평균, 최대, 최소를 보여 주는 스크립트다
   - `-f 파일` (File): 실제 로그 대신 이 파일을 분석한다
2. 전체 동작
   - 예시 로그를 분석한다. 손으로 계산한 평균과 같아야 한다.

**`$AGENT_HOME/bin/report.sh -f /tmp/sample.log -s "2026-02-25 13:59" -e "2026-02-25 13:59:30" | tail -n 3`**

1. 구성 요소별 상세 분석
   - `$AGENT_HOME/bin/report.sh`: 로그를 분석해 평균, 최대, 최소를 보여 주는 스크립트다
   - `-f /tmp/sample.log` (File): 실제 로그 대신 이 파일을 분석한다
   - `-s "시각"` (Start): 시작 시각이다
   - `-e "시각"` (End): 종료 시각이다
   - `|` (Pipe): 앞 명령의 출력을 뒤 명령의 입력으로 넘긴다
   - `tail` (꼬리): 파일의 끝부분을 보여 준다
   - `-n 3` (--lines): 마지막 3줄만 보여 준다
2. 전체 동작
   - 두 시각 사이의 기록만 분석하고 마지막 3줄을 보여 준다. 이 구간의 기록은 13:59:01 하나이므로 `1 samples`가 나와야 한다.

</details>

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
| `-h` | 사용법 출력 |

</details>

</details>

**판정: 정상.** 손으로 계산한 평균과 같고, 구간을 지정하면 그 안의 1개만 집계한다. 증거: [09_report.txt](docs/evidence/09_report.txt)

### 3.2 log_retention.sh – 로그 보존 정책

**요구사항**

- 7일 이상 지난 `/var/log/agent-app/*.log`를 압축해 `/var/log/monitor/agent-app/archive/`로 옮긴다.
- 30일 이상 지난 `archive/*.gz`를 삭제한다.
- (권장) 폴더 없음, 권한 부족, 대상 0개를 안전하게 처리한다.

<details>
<summary><b>📂 설정 방법</b></summary>

**설정 명령**

```bash
install -d -m 755 /var/log/monitor /var/log/monitor/agent-app
install -d -o agent-admin -g agent-core -m 2770 /var/log/monitor/agent-app/archive
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`install -d -m 755 /var/log/monitor /var/log/monitor/agent-app`**

1. 구성 요소별 상세 분석
   - `install`: 파일을 복사하거나 폴더를 만들면서 소유자와 권한까지 지정한다
   - `-d` (--directory): 파일 복사가 아니라 폴더를 만든다
   - `-m 755` (--mode): 소유자는 모두, 그룹과 그 외는 읽기와 들어가기만 할 수 있다
   - `/var/log/monitor`: 만들 폴더다
   - `/var/log/monitor/agent-app`: 이어서 만들 폴더다. 앞의 `/var/log/monitor` 안에 만든다
2. 전체 동작
   - 보관 폴더로 가는 길을 만든다. 누구나 지나갈 수 있지만 안에 파일을 만드는 것은 root만 할 수 있다.

**`install -d -o agent-admin -g agent-core -m 2770 /var/log/monitor/agent-app/archive`**

1. 구성 요소별 상세 분석
   - `install`: 파일을 복사하거나 폴더를 만들면서 소유자와 권한까지 지정한다
   - `-d` (--directory): 파일 복사가 아니라 폴더를 만든다
   - `-o agent-admin` (--owner): 소유자를 지정한다
   - `-g agent-core` (--group): 그룹을 지정한다
   - `-m 2770` (--mode): 권한이다. 맨 앞의 숫자는 특수 권한이다
     - `2`: setgid(Set Group ID). 안에 만든 파일이 이 폴더의 그룹을 물려받는다
     - `7`: 소유자는 읽기(4) + 쓰기(2) + 들어가기(1)
     - `7`: 그룹도 같다
     - `0`: 그 외는 없음
   - `/var/log/monitor/agent-app/archive`: 만들 폴더다. 압축한 로그를 보관한다
2. 전체 동작
   - 압축한 로그를 둘 폴더를 만든다. 스크립트를 실행하는 `agent-admin`이 저장할 수 있고, 파일의 그룹은 `agent-core`가 된다.

</details>

보관 폴더를 만든다. 스크립트는 2.7에서 설치했고, 매일 03:10 실행은 2.10에서 등록했다.

</details>

<details>
<summary><b>📂 확인 1: 7일·30일 경계와 예외 처리 (시험 폴더 사용)</b></summary>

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

<details>
<summary><b>시험 파일 준비 상세 설명</b> (눌러서 펼치기)</summary>

**`mkdir -p /tmp/ret/log /tmp/ret/archive`**

1. 구성 요소별 상세 분석
   - `mkdir` (Make Directory): 폴더를 만든다
   - `-p` (--parents): 중간 폴더까지 만들고, 이미 있어도 오류를 내지 않는다
   - `/tmp/ret/log`: 만들 폴더다
   - `/tmp/ret/archive`: 만들 폴더다
2. 전체 동작
   - 시험용 로그 폴더와 보관 폴더를 만든다.

**`touch -d "8 days ago" /tmp/ret/log/old8d.log`**

1. 구성 요소별 상세 분석
   - `touch` (만지다): 파일의 수정 시각을 바꾼다. 파일이 없으면 빈 파일을 만든다
   - `-d "8 days ago"` (--date): 현재 대신 이 날짜를 수정 시각으로 쓴다
   - `/tmp/ret/log/old8d.log`: 만들 파일이다
2. 전체 동작
   - 8일 전에 수정한 것처럼 보이는 파일을 만든다. 실제로 기다리지 않고 시험할 수 있다. 이어서 6일, 31일, 29일 된 파일도 만들어 기준(7일, 30일)의 바로 앞과 뒤를 비교한다.

**`export AGENT_LOG_DIR=/tmp/ret/log ARCHIVE_DIR=/tmp/ret/archive`**

1. 구성 요소별 상세 분석
   - `export` (내보내다): 변수를 이 셸이 실행하는 프로그램에도 전달한다
   - `AGENT_LOG_DIR=/tmp/ret/log`: 로그 폴더를 시험용으로 바꾼다
   - `ARCHIVE_DIR=/tmp/ret/archive`: 보관 폴더를 시험용으로 바꾼다
2. 전체 동작
   - 이후 실행하는 스크립트가 실제 로그 대신 시험용 폴더를 쓰게 한다.

</details>

<details>
<summary><b>압축과 삭제 확인 상세 설명</b> (눌러서 펼치기)</summary>

**`$AGENT_HOME/bin/log_retention.sh; echo exit=$?`**

1. 구성 요소별 상세 분석
   - `log_retention.sh` (Log Retention): 오래된 로그를 압축하고 지우는 스크립트다
   - `;`: 앞 명령의 성공과 관계없이 다음 명령을 실행한다
   - `echo`: 뒤의 글자를 화면에 출력한다
   - `exit=$?`: `$?`는 바로 앞 명령의 종료 코드로 바뀐다. 0은 성공, 0이 아니면 실패다
2. 전체 동작
   - 8일 된 로그는 압축하고 31일 된 보관 파일은 지운다. 두 번째 실행은 처리할 파일이 없을 때도 오류 없이 끝나는지 본다.

**`ls /tmp/ret/log /tmp/ret/archive`**

1. 구성 요소별 상세 분석
   - `ls` (List): 파일 목록을 보여 준다
   - `/tmp/ret/log`: 확인할 폴더다
   - `/tmp/ret/archive`: 확인할 폴더다
2. 전체 동작
   - 6일, 29일 된 파일이 남아 있는지 확인한다.

</details>

<details>
<summary><b>오류 상황 확인 상세 설명</b> (눌러서 펼치기)</summary>

**`AGENT_LOG_DIR=/nonexistent $AGENT_HOME/bin/log_retention.sh; echo exit=$?`**

1. 구성 요소별 상세 분석
   - `AGENT_LOG_DIR=/nonexistent`: 이번 실행에서만 로그 폴더를 없는 경로로 바꾼다
   - `$AGENT_HOME/bin/log_retention.sh` (Log Retention): 오래된 로그를 압축하고 지우는 스크립트다
   - `;`: 앞 명령의 성공과 관계없이 다음 명령을 실행한다
   - `echo`: 뒤의 글자를 화면에 출력한다
   - `exit=$?`: `$?`는 바로 앞 명령의 종료 코드로 바뀐다. 0은 성공, 0이 아니면 실패다
2. 전체 동작
   - 없는 로그 폴더를 지정한다. 다음 줄은 `agent-admin`이 만들 수 없는 보관 폴더를 지정한다. 둘 다 경고 후 `exit=1`이 나와야 한다.

</details>

<details>
<summary><b>시험 파일 정리 상세 설명</b> (눌러서 펼치기)</summary>

**`rm -r /tmp/ret`**

1. 구성 요소별 상세 분석
   - `rm` (Remove): 파일을 지운다
   - `-r` (--recursive): 폴더와 그 안의 내용까지 지운다
   - `/tmp/ret`: 지울 폴더다
2. 전체 동작
   - 시험용 폴더를 지운다.

</details>

**결과**

```text
$ $AGENT_HOME/bin/log_retention.sh; echo exit=$?        (첫 번째 실행)
[INFO] 압축/이동: /tmp/ret/log/old8d.log -> /tmp/ret/archive/old8d.log.20261215-122643.gz
[INFO] 삭제: /tmp/ret/archive/a31d.gz
[INFO] 완료: 압축 1 건, 삭제 1 건
exit=0

$ ls /tmp/ret/log /tmp/ret/archive
/tmp/ret/archive:
a29d.gz
old8d.log.20261215-122643.gz

/tmp/ret/log:
new6d.log

$ $AGENT_HOME/bin/log_retention.sh; echo exit=$?        (두 번째 실행: 대상 없음)
[INFO] 완료: 압축 0 건, 삭제 0 건
exit=0

$ AGENT_LOG_DIR=/nonexistent $AGENT_HOME/bin/log_retention.sh; echo exit=$?
[2026-12-15 12:26:43] [WARNING] 로그 디렉토리가 없습니다: /nonexistent
exit=1

$ ARCHIVE_DIR=/root/archive $AGENT_HOME/bin/log_retention.sh; echo exit=$?
[2026-12-15 12:26:43] [WARNING] 아카이브 디렉토리를 만들 수 없습니다: /root/archive
exit=1
```

<details>
<summary><b>구현 방법 설명</b> (눌러서 펼치기)</summary>

`log_retention.sh` 안에서 쓰는 명령이다.

```bash
find "$LOG_DIR" -maxdepth 1 -type f -name '*.log' -mtime +$((COMPRESS_DAYS - 1)) -print0
find "$ARCHIVE_DIR" -maxdepth 1 -type f -name '*.gz' -mtime +$((DELETE_DAYS - 1)) -print0
```

`COMPRESS_DAYS`는 7, `DELETE_DAYS`는 30이므로 실제로는 `-mtime +6`, `-mtime +29`가 된다.

1. 구성 요소별 상세 분석
   - `find` (찾다): 조건에 맞는 파일을 찾는다
   - `-mtime` (Modification Time): 마지막으로 수정한 뒤 지난 날수로 찾는다
   - `+6`: 6보다 큰 것이다. 하루 미만은 버리고 세므로 7일 이상이 된다. 같은 방법으로 30일 이상은 `+29`다
2. 전체 동작
   - 7일 이상 지난 로그와 30일 이상 지난 보관 파일의 목록을 구한다.

**`fuser -s 파일`**

1. 구성 요소별 상세 분석
   - `fuser` (File User): 파일을 열고 있는 프로세스를 찾는다
   - `-s` (Silent): 출력하지 않고 종료 코드로만 알려 준다
   - `파일`: 확인할 로그 파일이다
2. 전체 동작
   - 누군가 열고 있는 로그는 건너뛴다. 지우면 이후 기록이 유실되기 때문이다. 컨테이너에서는 root로 실행하면 다른 계정이 연 파일을 조회하지 못하므로, **앱과 같은 `agent-admin`으로 실행해야 한다.**

**`gzip -c 파일`**

1. 구성 요소별 상세 분석
   - `gzip` (GNU Zip): 파일을 압축한다
   - `-c` (--stdout): 원본을 바꾸지 않고 압축 결과를 출력한다
   - `파일`: 압축할 로그 파일이다
2. 전체 동작
   - 압축 결과를 보관 폴더의 파일로 저장한다. 압축에 성공한 뒤에만 원본을 지우므로, 중간에 실패해도 로그를 잃지 않는다.

</details>

</details>

<details>
<summary><b>📂 확인 2: 실제 로그 폴더에서 7일 지난 로그를 처리하는지 직접 시험</b></summary>

실제로 7일을 기다리지 않고, 로그 폴더에 시험 파일을 만들어 수정 날짜를 8일 전으로 바꾼다. cron이 실행하는 것과 같이 변수를 바꾸지 않고 실행한다.

```bash
su - agent-admin -c '
echo "old log" > /var/log/agent-app/old8d.log
touch -d "8 days ago" /var/log/agent-app/old8d.log
ls -l --time-style=long-iso /var/log/agent-app/old8d.log
$AGENT_HOME/bin/log_retention.sh; echo exit=$?
ls /var/log/agent-app
ls /var/log/monitor/agent-app/archive
zcat /var/log/monitor/agent-app/archive/old8d.log.*.gz
rm /var/log/monitor/agent-app/archive/old8d.log.*.gz'
```

<details>
<summary><b>8일 된 로그 만들기 상세 설명</b> (눌러서 펼치기)</summary>

```bash
su - agent-admin -c '
echo "old log" > /var/log/agent-app/old8d.log
touch -d "8 days ago" /var/log/agent-app/old8d.log
ls -l --time-style=long-iso /var/log/agent-app/old8d.log
$AGENT_HOME/bin/log_retention.sh; echo exit=$?
ls /var/log/agent-app
ls /var/log/monitor/agent-app/archive
zcat /var/log/monitor/agent-app/archive/old8d.log.*.gz
rm /var/log/monitor/agent-app/archive/old8d.log.*.gz'
```

1. 구성 요소별 상세 분석
   - `su` (Substitute User): 다른 계정으로 바꾼다
   - `-` (--login): 그 계정으로 새로 로그인한 것처럼 환경을 준비한다
   - `agent-admin`: cron이 `log_retention.sh`를 실행하는 계정이다
   - `-c` (--command): 작은따옴표 안의 여러 줄을 차례로 실행한다
2. 전체 동작
   - 자동 실행과 같은 계정으로 시험한다. root로 실행하면 앱이 열고 있는 로그를 가려내지 못할 수 있다.

**`echo "old log" > /var/log/agent-app/old8d.log`**

1. 구성 요소별 상세 분석
   - `echo`: 뒤의 글자를 출력한다
   - `>`: 출력을 화면 대신 파일에 저장한다
   - `/var/log/agent-app/old8d.log`: 만들 시험용 로그다. 이름이 `.log`로 끝나야 처리 대상이 된다
2. 전체 동작
   - 압축한 뒤 내용이 그대로인지 확인할 수 있도록 한 줄을 적어 둔다.

**`touch -d "8 days ago" /var/log/agent-app/old8d.log`**

1. 구성 요소별 상세 분석
   - `touch`: 파일의 수정 시각을 바꾼다
   - `-d "8 days ago"` (--date): 8일 전으로 정한다
   - `/var/log/agent-app/old8d.log`: 시각을 바꿀 파일이다
2. 전체 동작
   - 8일 동안 수정되지 않은 로그처럼 만든다. `"6 days ago"`로 바꿔 실행하면 압축되지 않는 것도 확인할 수 있다.

**`ls -l --time-style=long-iso /var/log/agent-app/old8d.log`**

1. 구성 요소별 상세 분석
   - `ls` (List), `-l` (Long): 파일의 정보를 자세히 보여 준다
   - `--time-style=long-iso`: 시각을 `연-월-일 시:분`으로 보여 준다
   - `/var/log/agent-app/old8d.log`: 볼 파일이다
2. 전체 동작
   - 수정 날짜가 8일 전으로 바뀌었는지 확인한다.

</details>

<details>
<summary><b>처리 결과 확인과 정리 상세 설명</b> (눌러서 펼치기)</summary>

**`$AGENT_HOME/bin/log_retention.sh; echo exit=$?`**

1. 구성 요소별 상세 분석
   - `$AGENT_HOME/bin/log_retention.sh`: 오래된 로그를 압축하고 지우는 스크립트다
   - `;`: 앞 명령의 성공과 관계없이 다음 명령을 실행한다
   - `echo exit=$?`: 바로 앞 명령의 종료 코드를 출력한다. 0은 성공이다
2. 전체 동작
   - cron이 매일 03:10에 하는 일을 지금 한 번 실행한다.

**`ls /var/log/agent-app`**

1. 구성 요소별 상세 분석
   - `ls` (List): 파일 목록을 보여 준다
   - `/var/log/agent-app`: 로그 폴더다
2. 전체 동작
   - `old8d.log`가 없어지고 지금 쓰는 로그는 남아 있는지 확인한다.

**`ls /var/log/monitor/agent-app/archive`**

1. 구성 요소별 상세 분석
   - `ls` (List): 파일 목록을 보여 준다
   - `/var/log/monitor/agent-app/archive`: 압축한 로그를 보관하는 폴더다
2. 전체 동작
   - 보관한 시각과 `.gz`가 붙은 파일이 생겼는지 확인한다.

**`zcat /var/log/monitor/agent-app/archive/old8d.log.*.gz`**

1. 구성 요소별 상세 분석
   - `zcat` (gZip + cat): 압축 파일을 풀지 않고 내용만 출력한다
   - `old8d.log.*.gz`: `*`는 보관한 시각에 해당한다
2. 전체 동작
   - 처음에 적은 `old log`가 나오면 내용이 그대로 보관된 것이다.

**`rm /var/log/monitor/agent-app/archive/old8d.log.*.gz`**

1. 구성 요소별 상세 분석
   - `rm` (Remove): 파일을 지운다
   - `old8d.log.*.gz`: 시험에서 만든 보관 파일이다
2. 전체 동작
   - 시험 파일을 정리한다.

</details>

```text
$ ls -l --time-style=long-iso /var/log/agent-app/old8d.log
-rw-rw----+ 1 agent-admin agent-core 8 2026-12-07 13:53 /var/log/agent-app/old8d.log

$ $AGENT_HOME/bin/log_retention.sh; echo exit=$?
[INFO] 압축/이동: /var/log/agent-app/old8d.log -> /var/log/monitor/agent-app/archive/old8d.log.20261215-135323.gz
[INFO] 완료: 압축 1 건, 삭제 0 건
exit=0

$ ls /var/log/agent-app
agent_app.log
monitor.log
monitor_error.log

$ ls /var/log/monitor/agent-app/archive
old8d.log.20261215-135323.gz

$ zcat /var/log/monitor/agent-app/archive/old8d.log.*.gz
old log
```

8일 된 로그만 압축되어 보관 폴더로 옮겨졌고, 지금 쓰는 로그는 그대로 남았다. 증거: [16_hands_on.txt](docs/evidence/16_hands_on.txt)

</details>

**판정: 정상.** 8일 된 로그는 압축되고 6일 된 로그는 남았다. 31일 된 보관 파일은 삭제되고 29일 된 파일은 남았다. 대상이 없으면 정상 종료하고, 폴더가 없거나 권한이 부족하면 경고 후 `exit=1`로 끝난다. 증거: [10_retention.txt](docs/evidence/10_retention.txt)

<details>
<summary><b>📂 참고: log_retention.sh의 동작 순서와 logrotate와의 관계</b></summary>

cron이 매일 03:10에 `agent-admin` 권한으로 한 번 실행하고, 스크립트는 다음 순서로 처리한 뒤 끝난다.

| 순서 | 하는 일 | 문제가 있으면 |
|---|---|---|
| 1. 사전 점검 | 로그 폴더가 있고 읽고 쓸 수 있는지 확인한다. 보관 폴더가 없으면 만든다 | 아무것도 바꾸지 않고 `[WARNING]`, `exit 1` |
| 2. 오래된 로그 찾기 | 로그 폴더의 `*.log` 중 수정한 지 7일 이상 지난 파일을 찾는다 | 없으면 다음 단계로 넘어간다 |
| 3. 사용 중인지 확인 | 프로그램이 열고 있는 파일은 건너뛴다 | 건너뛰고 다음 파일을 처리한다 |
| 4. 압축해서 이동 | 보관 폴더에 임시 파일(`.tmp`)로 압축 → `.gz`로 이름 변경 → 원본 삭제 | 원본을 그대로 두고 `[WARNING]` |
| 5. 오래된 보관 파일 삭제 | 보관 폴더의 `*.gz` 중 보관한 지 30일 이상 지난 파일을 지운다 | 다음 파일을 계속 처리하고 `[WARNING]` |
| 6. 결과 출력 | 압축과 삭제 건수를 출력한다 | 경고가 한 번이라도 있었으면 `exit 1` |

**파일 이름의 변화:** 같은 이름끼리 덮어쓰지 않도록 보관한 시각을 붙인다. 위의 시험에서는 다음과 같이 바뀌었다.

```text
/tmp/ret/log/old8d.log  →  /tmp/ret/archive/old8d.log.20261215-122643.gz
```

**날짜 계산:** `find`의 `-mtime`은 하루가 안 되는 부분을 버리고 센다.

| 마지막 수정 후 지난 시간 | 세는 날수 | `-mtime +6`(6보다 큼) | 처리 |
|---|---|---|---|
| 6일 23시간 | 6 | 거짓 | 그대로 둔다 |
| 7일 | 7 | 참 | 압축한다 |

30일은 로그를 쓴 날이 아니라 **압축해서 보관한 날**부터 센다.

**logrotate와의 관계:** logrotate는 크기를, `log_retention.sh`는 나이를 관리한다. 로그 하나는 다음 과정을 거친다.

```text
monitor.log
  │ 10MB가 됨                    logrotate (5분마다 확인)
  ▼
monitor.20261215-123501.log
  │ 7일이 지남                   log_retention.sh (매일 03:10)
  ▼
archive/monitor.20261215-123501.log.<보관 시각>.gz
  │ 보관한 지 30일이 지남        log_retention.sh (매일 03:10)
  ▼
삭제
```

지금 쓰는 `monitor.log`는 매분 수정되어 7일이 지나지 않으므로, 주로 회전이 끝난 파일을 처리한다.

logrotate에도 압축(`compress`), 이동(`olddir`), 기간 삭제(`maxage`) 기능이 있지만 과제의 조건과 맞지 않아 스크립트를 따로 만들었다. "7일이 지나면 압축"하는 설정이 없고, `maxage`는 그 로그가 회전할 때만 검사하므로 회전이 드물면 30일이 지나도 제때 지워지지 않는다.

</details>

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

<details>
<summary><b>📂 증거 파일을 얻은 방법</b></summary>

증거 파일은 다음과 같이 얻었다.

2026-12-15에 **현재 구성(logrotate로 로그 회전)으로 전체를 다시 시험한 기록**이다. 01, 02, 03, 12번과 04~11번은 각각 한 컨테이너에서 이어서, 13, 14, 15번은 각각 새로 만든 컨테이너에서 시험했다. 시각은 모두 한국 시간이다.

- **01~12번:** `start.sh`로 설정한 컨테이너에서 과제 항목별로 확인한 기록. 파일마다 끝이나 항목 아래에 `[PASS]`로 판정을 적었다. [12_restart.txt](docs/evidence/12_restart.txt)는 컨테이너를 재시작한 뒤 `start.sh`로 복구한 기록이다.
- **[13_manual_steps.txt](docs/evidence/13_manual_steps.txt):** `start.sh`를 쓰지 않고, 설정 전 상태의 컨테이너에서 2절과 3절의 명령을 차례로 실행한 기록
- **[14_review.txt](docs/evidence/14_review.txt):** 명령 비교, 리슨 실패, nginx 전환, 로그 급증 대응을 확인한 기록
- **[15_checks.txt](docs/evidence/15_checks.txt):** SSH, 부트 성공과 실패, 관제 사례, 권한, cron, 자동 회전을 시험 방법과 함께 정리한 기록
- **[16_hands_on.txt](docs/evidence/16_hands_on.txt):** 이 문서의 부하 시험(2.8), 실제 로그 폴더의 10MB 회전(2.9)과 7일 지난 로그 처리(3.2) 명령을 그대로 실행한 기록
- **[17_su.txt](docs/evidence/17_su.txt):** `su`와 `su -`로 앱을 직접 실행했을 때 환경 변수와 부트 결과를 비교한 기록(2.6)

</details>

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

<details>
<summary><b>📂 점검에 쓰는 명령의 뜻</b></summary>

<details>
<summary><b>프로세스와 포트 점검 상세 설명</b> (눌러서 펼치기)</summary>

`monitor.sh` 안에서 쓰는 명령이다.

**`pgrep -n -x agent-app-linux`**

1. 구성 요소별 상세 분석
   - `pgrep` (Process Grep): 조건에 맞는 프로세스의 번호(PID)를 찾는다
   - `-n` (--newest): 가장 나중에 시작된 것만 찾는다
   - `-x` (--exact): 이름이 정확히 같은 것만 찾는다
   - `agent-app-linux`: 찾을 이름이다. 프로세스 이름은 15자까지만 저장되므로 뒤의 `-x86`을 뺀다
2. 전체 동작
   - 이름이 정확히 같은 프로세스 중 가장 나중에 시작된 것의 번호를 출력한다. 앱은 부모와 자식 두 개로 뜨며 실제 서비스는 나중에 생긴 자식이 한다. 없으면 실패로 끝나므로 앱이 꺼진 것을 알 수 있다.

**`ss -H -ltn "sport = :15034"`**

1. 구성 요소별 상세 분석
   - `ss` (Socket Statistics): 열린 포트와 연결을 보여 준다
   - `-H` (--no-header): 제목 줄을 출력하지 않는다
   - `-l` (--listening): 접속을 기다리는 것만 본다
   - `-t` (--tcp): TCP 포트를 본다
   - `-n` (--numeric): 포트를 이름이 아닌 숫자로 보여 준다
   - `"sport = :15034"` (Source Port): 이 서버 쪽의 포트가 15034인 것만 고른다
2. 전체 동작
   - 15034번에서 접속을 기다리는 TCP 포트만 출력한다. 결과가 비어 있으면 포트가 닫힌 것이다.

</details>

<details>
<summary><b>방화벽과 디스크 점검 상세 설명</b> (눌러서 펼치기)</summary>

**`sudo -n /usr/sbin/ufw status`**

1. 구성 요소별 상세 분석
   - `sudo` (Substitute User, Do): 다른 계정(기본은 root)의 권한으로 명령을 실행한다
   - `-n` (--non-interactive): 비밀번호를 묻지 않는다. 필요하면 기다리지 않고 바로 실패한다
   - `/usr/sbin/ufw` (Uncomplicated Firewall): "복잡하지 않은 방화벽"이라는 뜻의 방화벽 설정 도구다
   - `status`: 현재 상태와 규칙을 보여 준다
2. 전체 동작
   - 방화벽 상태를 조회한다. 비밀번호가 필요한 상황이면 묻지 않고 실패하므로 cron에서 멈추지 않는다.

**`df -P /`**

1. 구성 요소별 상세 분석
   - `df` (Disk Free): 디스크의 사용량과 남은 공간을 보여 준다
   - `-P` (--portability): 항목이 길어도 한 줄로 출력한다
   - `/`: 루트 파티션이다
2. 전체 동작
   - 루트 파티션의 사용량을 한 줄로 출력한다. 항상 같은 위치에 값이 있어 사용률을 안정적으로 잘라 낼 수 있다.

</details>

</details>

<details>
<summary><b>📂 CPU, 메모리, 디스크 값을 읽고 계산하는 방법</b></summary>

각 값은 다음 원천에서 읽는다.

| 값 | 원천 | 읽는 부분 | 계산 |
|---|---|---|---|
| CPU | `/proc/stat` | `cpu` 줄의 2~9번째 칸(누적 시간), 유휴는 5·6번째 칸 | (전체 증가량 - 유휴 증가량) / 전체 증가량 × 100 |
| MEM | `/proc/meminfo` | `MemTotal`, `MemAvailable` 줄의 2번째 칸 | (전체 - 사용 가능) / 전체 × 100 |
| DISK | `df -P /` | 2번째 줄의 5번째 칸 | `%` 글자만 지운다 |

`top`이나 `free`의 화면을 자르지 않고 `/proc`을 직접 읽는 이유는, 화면 형식은 버전에 따라 달라질 수 있지만 `/proc`의 형식은 일정하기 때문이다.

CPU를 두 번 읽는 이유는 `/proc/stat`이 부팅 이후의 누적값이기 때문이다. 1초 사이에 늘어난 양을 비교해야 현재 사용률이 나온다. 메모리는 필요하면 바로 비울 수 있는 캐시를 사용량에서 빼기 위해 `MemAvailable`을 기준으로 계산한다.

</details>

<details>
<summary><b>📂 로그 회전을 logrotate에 맡긴 이유</b></summary>

로그는 `>>`로 파일 끝에 추가만 한다. 용량 관리는 `monitor.sh`가 아니라 logrotate가 맡는다(2.9).

회전을 스크립트에 직접 구현하지 않고 logrotate를 쓴 이유는 다음과 같다.

| | logrotate | 스크립트에 직접 구현 |
|---|---|---|
| 검증 | 대부분의 리눅스 서버가 쓰는 표준 도구 | 오류 처리까지 직접 만들고 시험해야 한다 |
| 설정 변경 | 설정 파일의 숫자만 바꾼다 | 코드를 고쳐야 한다 |
| 다른 로그에 적용 | 설정 블록을 추가한다. `agent_app.log`도 이렇게 처리했다 | 로그마다 코드가 필요하다 |
| 역할 | 관제와 용량 관리가 분리된다 | 관제 스크립트가 두 가지 일을 한다 |
| 단점 | cron 주기 사이에는 한도를 조금 넘을 수 있다 | 쓸 때마다 확인할 수 있다 |

</details>

### 5.1 명령을 선택한 이유

<details>
<summary><b>📂 pgrep, ss, /proc, df를 고른 이유</b></summary>

**프로세스: `ps` 대신 `pgrep`.** `ps`는 실행 중인 프로세스의 **목록을 보여 주는** 명령이고, `pgrep`은 이름으로 **PID를 찾는** 명령이다. `ps`로 앱을 찾으려면 `grep`으로 걸러야 하는데, 그러면 앱이 아닌 것까지 나온다.

```text
$ ps -ef | grep agent-app
root         285       1  0 12:37 ?        00:00:00 runuser -l agent-admin -c          cd "$AGENT_HOME" &&         exec env --default-signal=INT,QUIT AGENT_KEY_PATH="$AGENT_HOME/api_keys" "$AGENT_HOME/agent-app-linux-x86"
agent-a+     286     285  0 12:37 ?        00:00:00 /home/agent-admin/agent-app/agent-app-linux-x86
agent-a+     288     286 25 12:37 ?        00:00:03 /home/agent-admin/agent-app/agent-app-linux-x86
root         296     289  0 12:37 ?        00:00:00 grep agent-app

$ pgrep -n -x agent-app-linux
288
```

앱은 286, 288번뿐인데 `ps | grep`은 실행 도구와 `grep` 자신까지 4줄을 보여 준다. 앱이 죽어도 `grep` 줄이 남아 **정상으로 잘못 판단**할 수 있다. `pgrep -x`는 이름이 정확히 같은 것만 찾고, 없으면 종료 코드 1을 돌려주어 스크립트에서 바로 판단할 수 있다. `ps`는 실행 계정이나 부모 프로세스를 사람이 자세히 볼 때 쓴다(2.6).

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

</details>

### 5.2 웹 서버를 관제하도록 바꿀 때

점검 대상을 변수로 빼 두어 **코드를 고치지 않고** 환경 변수만 바꾸면 된다. nginx로 바꾼다면 다음 항목을 확인한다.

<details>
<summary><b>📂 nginx로 바꾸는 순서와 실제 확인 결과</b></summary>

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

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`su - agent-admin -c 'APP_NAME=nginx AGENT_PORT=80 AGENT_LOG_DIR=/var/log/web-monitor CPU_LIMIT=70 MEM_LIMIT=80 $AGENT_HOME/bin/monitor.sh; echo exit=$?'`**

1. 구성 요소별 상세 분석
   - `su` (Substitute User): 다른 계정으로 바꾼다
   - `-` (--login): 그 계정으로 새로 로그인한 것처럼 환경을 준비한다. 그래야 `/etc/profile.d/`의 환경 변수가 적용된다
   - `agent-admin`: 바꿀 계정이다. 앱과 관제를 실행하는 운영 계정이다
   - `-c` (--command): 뒤의 명령만 실행하고 돌아온다
   - `APP_NAME=nginx`: 점검할 프로세스의 이름이다
   - `AGENT_LOG_DIR=/var/log/web-monitor`: 관제 로그를 남길 폴더다
   - `CPU_LIMIT=70 MEM_LIMIT=80`: CPU와 메모리의 경고 기준(%)이다
   - `AGENT_PORT=80`: 점검할 포트다
   - `$AGENT_HOME/bin/monitor.sh`: 앱과 서버의 상태를 점검하는 관제 스크립트다
   - `;`: 앞 명령의 성공과 관계없이 다음 명령을 실행한다
   - `echo`: 뒤의 글자를 화면에 출력한다
   - `exit=$?`: `$?`는 바로 앞 명령의 종료 코드로 바뀐다. 0은 성공, 0이 아니면 실패다
2. 전체 동작
   - 관제 대상을 이번 실행에서만 nginx로 바꾼다. 로그 폴더도 나눴으므로 원래의 앱 관제에는 영향이 없다.

</details>

```text
====== SYSTEM MONITOR RESULT ======

[HEALTH CHECK]
Checking process 'nginx'... [OK] (PID: 722)
Checking port 80... [OK]
Checking firewall... [OK] (active)

[RESOURCE MONITORING]
CPU Usage : 0.3%
MEM Usage : 3.8%
DISK Used : 1%


====== STATISTICS REPORT ======
[CPU]
Average : 0.3%
Maximum : 0.3% at 2026-12-15 12:38:23
Minimum : 0.3% at 2026-12-15 12:38:23
[Memory]
Average : 3.8%
Maximum : 3.8% at 2026-12-15 12:38:23
Minimum : 3.8% at 2026-12-15 12:38:23
[Disk]
Average : 1.0%
Maximum : 1.0% at 2026-12-15 12:38:23
Minimum : 1.0% at 2026-12-15 12:38:23
[Samples]
Data Points: 1 samples
Period     : 2026-12-15 12:38:23 ~ 2026-12-15 12:38:23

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

</details>

### 5.3 로그가 급증할 때의 대응

로그가 디스크를 채우면 앱이 파일을 쓰지 못해 서비스가 중단될 수 있다. 시점에 따라 할 일이 다르다.

| 시점 | 목표 | 할 일 |
|---|---|---|
| **단기**(지금 바로) | 공간 확보 | 원인 파일을 찾고, 보관된 로그를 지우고, 쓰는 중인 로그는 비운다 |
| **중기**(며칠 안) | 재발 방지 | 로그가 늘어난 원인을 고치고 회전·압축·보존 정책을 조정한다 |
| **상시**(계속) | 조기 발견 | 디스크 사용률과 로그 크기를 점검해 가득 차기 전에 알아챈다 |

<details>
<summary><b>📂 자동으로 하는 일과 사람이 하는 일</b></summary>

| 대응 | 자동화 | 실행 기준 |
|---|---|---|
| 디스크 사용률 기록 | 자동(`monitor.sh`) | 매분 |
| 80% 초과 경고 | 일부만 자동. 화면에만 출력되고 알림은 없다 | 실행할 때마다 |
| 크기 기준 회전과 오래된 파일 삭제 | 자동(logrotate) | 5분마다, 10MB 이상, 10개 초과 |
| 압축과 보관 파일 삭제 | 자동(`log_retention.sh`) | 매일 03:10, 7일과 30일 |
| 급증 원인 파악, 쓰는 중인 로그 비우기 | **수동** | 80%를 넘었거나 급격히 오를 때 |

로그를 비우는 작업을 자동화하지 않은 이유는, 급증한 로그가 장애 원인을 찾을 단서일 수 있어 사람이 확인하고 지워야 하기 때문이다.

</details>

<details>
<summary><b>📂 단기: 공간 확보</b></summary>

**단기 – 공간 확보**

```bash
df -h /var/log/agent-app                  # 1. 디스크가 얼마나 찼는지
du -sh /var/log/* | sort -h | tail -n 5   # 2. 어느 폴더가 큰지
ls -lS /var/log/agent-app                 # 3. 어느 파일이 큰지(큰 순서)
ls /var/log/agent-app/monitor.[0-9]*.log  # 4. 지워도 되는 회전된 로그 확인
```

<details>
<summary><b>디스크와 폴더 크기 확인 상세 설명</b> (눌러서 펼치기)</summary>

**`df -h /var/log/agent-app`**

1. 구성 요소별 상세 분석
   - `df` (Disk Free): 디스크의 사용량과 남은 공간을 보여 준다
   - `-h` (--human-readable): `10M`, `2G`처럼 읽기 쉬운 단위로 보여 준다
   - `/var/log/agent-app`: 확인할 폴더다. 이 폴더가 있는 디스크를 보여 준다
2. 전체 동작
   - 로그 폴더가 있는 디스크가 얼마나 찼는지 확인한다.

**`du -sh /var/log/* | sort -h | tail -n 5`**

1. 구성 요소별 상세 분석
   - `du` (Disk Usage): 폴더와 파일이 차지하는 크기를 보여 준다
   - `-s` (--summarize): 안쪽 폴더를 나열하지 않고 합계만 보여 준다
   - `-h` (--human-readable): `10M`, `2G`처럼 읽기 쉬운 단위로 보여 준다
   - `/var/log/*`: 크기를 잴 대상이다. `*`는 `/var/log` 안의 모든 항목이다
   - `|` (Pipe): 앞 명령의 출력을 뒤 명령의 입력으로 넘긴다
   - `sort`: 줄을 정렬한다
   - `-h` (--human-numeric-sort): `900K`보다 `2M`이 크다는 것을 알고 정렬한다
   - `tail` (꼬리): 파일의 끝부분을 보여 준다
   - `-n 5` (--lines): 마지막 5줄만 보여 준다
2. 전체 동작
   - 폴더별 크기를 작은 것부터 정렬한 뒤 마지막 5개, 즉 가장 큰 5개를 보여 준다.

</details>

<details>
<summary><b>로그 파일 확인 상세 설명</b> (눌러서 펼치기)</summary>

**`ls -lS /var/log/agent-app`**

1. 구성 요소별 상세 분석
   - `ls` (List): 파일 목록을 보여 준다
   - `-l` (Long): 권한, 소유자, 그룹, 크기까지 자세히 보여 준다
   - `-S` (Size): 큰 파일부터 보여 준다
   - `/var/log/agent-app`: 확인할 폴더다
2. 전체 동작
   - 로그 폴더에서 어느 파일이 큰지 찾는다.

**`ls /var/log/agent-app/monitor.[0-9]*.log`**

1. 구성 요소별 상세 분석
   - `ls` (List): 파일 목록을 보여 준다
   - `[0-9]`: 숫자 한 글자다
   - `*`: 어떤 글자든 몇 개든 된다
2. 전체 동작
   - `monitor.` 다음이 숫자로 시작하는 회전된 로그만 보여 준다. 쓰는 중인 `monitor.log`는 포함되지 않는다.

</details>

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

</details>

<details>
<summary><b>📂 중기: 재발 방지</b></summary>

**중기 – 재발 방지**

| 할 일 | 이 프로젝트에서 |
|---|---|
| 원인 제거 | 같은 오류가 반복되면 그 오류를 고치고, 필요 이상으로 자세한 로그는 줄인다 |
| 크기 기준 회전 | `monitor.log`는 10MB × 10개로 최대 약 100MB다. 더 줄이려면 logrotate 설정의 `size`와 `rotate`를 낮춘다 |
| 시간 기준 보존 | `log_retention.sh`의 7일 압축, 30일 삭제(3.2). 더 빨리 쌓이면 기간을 줄인다 |
| 회전 주기 | 5분마다 확인한다. 5분 안에 디스크를 채울 만큼 빠르게 늘면 주기를 1분으로 줄인다 |
| 저장 공간 분리 | 로그를 별도 파티션에 두면 가득 차도 시스템 전체에는 영향이 없다 |

</details>

<details>
<summary><b>📂 상시: 모니터링</b></summary>

**상시 – 모니터링**

- `monitor.sh`가 매분 디스크 사용률을 `monitor.log`에 남기고, 80%를 넘으면 `[WARNING]`을 출력한다.
- cron은 화면 출력을 버리므로(`>/dev/null`) `[WARNING]` 문구는 남지 않는다. 대신 기록된 수치로 80%를 넘은 시각을 찾는다.

```bash
awk -F'DISK_USED:' '{sub(/%/,"",$2); if ($2+0 > 80) print}' /var/log/agent-app/monitor.log
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`awk -F'DISK_USED:' '{sub(/%/,"",$2); if ($2+0 > 80) print}' /var/log/agent-app/monitor.log`**

1. 구성 요소별 상세 분석
   - `awk` (만든 세 사람의 성 Aho, Weinberger, Kernighan): 줄을 칸으로 나눠 처리한다
   - `-F'DISK_USED:'` (Field Separator): 이 글자를 기준으로 칸을 나눈다. `$1`은 앞부분, `$2`는 뒷부분(`1%`)이다
   - `'{sub(/%/,"",$2); if ($2+0 > 80) print}'`: 줄마다 실행할 내용이다
     - `sub(/%/,"",$2)`: Substitute. `$2`에서 `%`를 지운다
     - `$2+0 > 80`: 글자를 숫자로 바꿔 80보다 큰지 비교한다
     - `print`: 조건에 맞는 줄을 출력한다
   - `/var/log/agent-app/monitor.log`: 읽을 파일이다
2. 전체 동작
   - 로그를 한 줄씩 읽어 디스크 사용률이 80%를 넘은 기록만 출력한다. 처리하면서 `DISK_USED:`와 `%`는 빠지므로 줄 끝에는 숫자만 나온다. 앞의 시각으로 언제 넘었는지 확인한다.

</details>

- `report.sh`의 `[Disk]` 최댓값으로 늘어나는 추세를 본다.
- 실제 운영이라면 80%를 넘을 때 메일이나 메신저로 알리는 기능을 추가한다. 이 과제에는 구현하지 않았다.

</details>

## 6. Docker 구성

### 폴더 구조

<details>
<summary><b>📂 프로젝트 폴더 보기</b></summary>

```text
.
├── README.md             이 문서(요구사항 수행 내역서)
├── Dockerfile            이미지를 만드는 방법
├── docker-compose.yml    컨테이너를 실행하는 설정
├── .dockerignore         이미지에 넣지 않을 파일 목록
├── .gitignore            저장소에 올리지 않을 파일 목록
├── .gitattributes        줄 끝을 LF로 고정하는 규칙(1.6)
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

</details>

### 컨테이너 안의 주요 경로

<details>
<summary><b>📂 경로 목록 보기</b></summary>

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

</details>

### 원본을 /opt/agent-src/에 두는 이유

<details>
<summary><b>📂 이유 보기</b></summary>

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

</details>

### 빌드와 실행

```bash
docker-compose up -d --build
```

<details>
<summary><b>📂 실행 과정과 docker-compose.yml 설정 보기</b></summary>

`docker-compose.yml`이 있는 프로젝트 최상위 폴더에서 실행한다. 컨테이너 실행에 필요한 설정이 이 파일에 모여 있어 명령이 짧다.

명령의 각 부분은 1.2에서 설명했다. `-d` 없이 실행하면 로그가 화면에 계속 나오고, Ctrl+C를 누르면 컨테이너도 멈춘다. `--build`가 없으면 `bin/`이나 `server/`를 고쳐도 반영되지 않는다.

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

</details>

### 상태 확인과 종료

<details>
<summary><b>📂 명령 보기</b></summary>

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

</details>

### 컨테이너 안에서 자주 쓰는 명령

<details>
<summary><b>📂 명령 보기</b></summary>

```bash
docker exec -it agent-server su - agent-admin
```

컨테이너에 들어가면서 바로 `agent-admin`으로 전환한다.

들어간 뒤에는 다음 명령을 쓴다. 나올 때는 `exit`를 입력한다.

| 명령 | 하는 일 |
|---|---|
| `$AGENT_HOME/bin/monitor.sh` | 지금 상태를 점검해 화면에 보여 주고 `monitor.log`에 한 줄 추가한다 |
| `tail -f $AGENT_LOG_DIR/monitor.log` | 로그의 마지막 10줄을 보여 주고, `-f`(follow)로 새로 추가되는 줄을 계속 출력한다. Ctrl+C로 끝낸다 |
| `$AGENT_HOME/bin/report.sh` | 쌓인 로그의 평균, 최대, 최소를 보여 준다 |

</details>

## 7. 문제 해결 기록

| 증상 | 원인 | 조치 |
|---|---|---|
| 문서대로 설정해도 앱 부팅 실패 | 바이너리가 요구하는 키 경로·파일명이 다름 | 1.4 참고 |
| `su agent-admin`으로 바꿔 앱을 실행하면 `[2/5]`에서 `Missing Env: AGENT_PORT`, `Missing Env: AGENT_UPLOAD_DIR`로 실패 | `-` 없는 `su`는 로그인 셸이 아니라 `/etc/profile.d/agent-app.sh`를 읽지 않음. root 셸에서 `export`한 `AGENT_HOME`만 넘어옴(`env \| grep ^AGENT_`로 확인) | `exit` 후 `su - agent-admin`으로 다시 로그인(2.6 "다른 창에서 su로 직접 실행하기") |
| `su - agent-admin`으로 바꿔 앱을 실행하면 `[2/5]`에서 `Key Path Mismatch. Expected: /home/agent-admin/agent-app/api_keys`로 실패 | 시스템 환경 변수 `AGENT_KEY_PATH`는 과제 문서대로 키 파일(`t_secret.key`)을 가리키는데, 앱은 키 폴더를 요구함 | 실행하는 줄 앞에 `AGENT_KEY_PATH="$AGENT_HOME/api_keys"`를 붙여 앱에만 폴더 값을 넘김(1.4, 2.6) |
| 다른 창에서 앱을 직접 실행하면 `[4/5]`에서 `Port 15034 is already in use.`로 실패 | `runuser`나 `start.sh`로 띄운 앱이 아직 15034번을 쓰고 있음(`ss -tlnp \| grep 15034`로 확인) | 화면으로 볼 필요가 없으면 끄지 않고 기존 앱의 출력을 본다(`start.sh`로 띄웠다면 호스트에서 `docker logs agent-server`). 직접 실행하려면 root에서 `pkill -INT -x agent-app-linux`로 앱에만 신호를 보낸다. 앱을 띄운 `runuser`는 앱이 끝나면 스스로 끝난다. `ps --no-headers -o user:12,pid,ppid,stat,args -C runuser,agent-app-linux-x86`로 `runuser`와 앱이 모두 없어졌는지, `ss -tln \| grep 15034`로 포트가 비었는지 확인한 뒤 다시 실행한다. SIGINT로 끝나지 않으면 `pkill -TERM -x agent-app-linux`(2.6 "앱이 이미 실행 중이라 `[4/5]`에서 실패할 때") |
| Windows에서 빌드한 컨테이너에서 `start.sh`가 `/usr/bin/env: 'bash\r': No such file or directory`로 실패 | Windows용 git이 파일을 꺼낼 때 줄 끝을 CRLF로 바꾸고, 그 파일이 그대로 이미지에 복사됨 | `.gitattributes`로 줄 끝을 LF로 고정(1.6) |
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

## 9. monitor.sh 요구사항 확인 방법

monitor.sh의 요구사항을 하나씩 직접 확인하는 순서다. 설정 과정은 2.7~2.10에 있고, 이 절은 **이미 구성된 컨테이너에서 무엇을 실행하고 출력의 어디를 보면 되는지**만 모았다. 출력은 2026-12-21에 실제로 실행해 얻었다. 시각, PID, CPU·메모리 값은 실행할 때마다 다르다.

| 번호 | 요구사항 | 확인 방법 | 정상이면 보이는 것 |
|---|---|---|---|
| 9.2 | 위치 `$AGENT_HOME/bin/monitor.sh`, 소유자 `agent-dev`, 그룹 `agent-core`, 권한 750 | `stat`으로 권한과 소유자를 본다 | `-rwxr-x--- 750 agent-dev:agent-core` |
| 9.2 | 실행 계정 `agent-admin`이 `agent-core` 그룹에 속해 실행할 수 있음 | `id`로 그룹을 보고, 그룹 밖 계정으로 실행해 본다 | `agent-admin`에 `agent-core`가 있고, `agent-test`는 `Permission denied` |
| 9.3 | 정상 상태에서 점검과 기록 | `agent-admin`으로 한 번 실행 | `[OK]` 3개, `[INFO] Log appended`, `exit=0` |
| 9.4 | 프로세스가 없으면 `exit 1` | 없는 이름을 점검하게 한다 | `[FAIL]`, `[ERROR] ... is not running`, `exit=1` |
| 9.5 | TCP 15034가 LISTEN이 아니면 `exit 1` | 아무도 쓰지 않는 포트를 점검하게 한다 | `[FAIL]`, `[ERROR] ... is not listening`, `exit=1` |
| 9.6 | 방화벽이 꺼져 있으면 경고만 하고 계속 | 방화벽을 잠시 끄고 실행 | `[WARNING] firewall is not active`, `[INFO] Log appended`, `exit=0` |
| 9.7 | CPU, 메모리, 디스크(루트 파티션 Used%) 수집 | 스크립트 값과 직접 확인한 값을 비교 | 디스크는 `df -P /`의 `Capacity`와 같고, 메모리는 `MemTotal`과 `MemAvailable`로 계산한 값과 같다 |
| 9.8 | CPU>20, MEM>10, DISK_USED>80이면 경고만 | 기준을 0과 100으로 바꿔 실행 | 0이면 경고 3개와 `exit=0`, 100이면 경고 0개 |
| 9.9 | 로그 파일과 형식 `[YYYY-MM-DD HH:MM:SS] PID:... CPU:..% MEM:..% DISK_USED:..%` | 정규식으로 형식이 다른 줄을 센다 | `0` |
| 9.10 | 최대 10MB, 최대 10개 유지 | 시험 폴더에서 logrotate를 실행 | 10MB-1바이트는 그대로, 10MB는 회전, 여러 번 회전해도 10개 |
| 9.11 | `agent-admin`의 crontab에 매분 실행으로 등록 | `crontab -l`과 cron 프로세스 확인 | `* * * * * .../monitor.sh`, `cron` 프로세스 |
| 9.12 | 등록 후 1~2분 안에 새 줄이 자동으로 쌓임 | 2분 동안 줄 수의 변화를 본다 | 줄 수가 2 늘고, 마지막 줄의 시각이 매분 `:02` 근처 |

### 9.1 확인 전 준비

호스트(내 PC)의 터미널에서 컨테이너를 띄우고 구성한 뒤 안으로 들어간다. 이미 구성했다면 마지막 명령만 실행한다.

```bash
docker-compose up -d --build
docker exec agent-server /opt/agent-src/server/start.sh
docker exec -it agent-server bash
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`docker-compose up -d --build`**

1. 구성 요소별 상세 분석
   - `docker-compose`: `docker-compose.yml`에 적힌 대로 컨테이너를 만들고 관리한다
   - `up`: 컨테이너를 만들고 시작한다
   - `-d` (--detach): 화면을 붙잡지 않고 배경에서 실행한다
   - `--build`: 시작하기 전에 `Dockerfile`로 이미지를 다시 만든다
2. 전체 동작
   - 작업 폴더의 파일로 이미지를 만들고 `agent-server` 컨테이너를 시작한다.

**`docker exec agent-server /opt/agent-src/server/start.sh`**

1. 구성 요소별 상세 분석
   - `docker exec` (Execute): 실행 중인 컨테이너 안에서 명령을 실행한다
   - `agent-server`: 명령을 실행할 컨테이너 이름이다
   - `/opt/agent-src/server/start.sh`: 2절의 설정(계정, 권한, 방화벽, cron, 앱 실행)을 차례로 하는 스크립트다
2. 전체 동작
   - 컨테이너를 2절까지 구성한 상태로 만든다. 여러 번 실행해도 결과가 같다(1.3).

**`docker exec -it agent-server bash`**

1. 구성 요소별 상세 분석
   - `-i` (--interactive): 키보드 입력을 컨테이너로 보낸다
   - `-t` (--tty): 터미널 화면을 연결한다
   - `bash`: 실행할 셸이다
2. 전체 동작
   - 컨테이너 안의 root 셸로 들어간다. 이 절의 명령은 모두 이 셸에서 실행한다. 프롬프트 끝이 `#`이면 root다.

</details>

Windows의 Git Bash에서 실행한다면 `docker exec` 앞에 `MSYS_NO_PATHCONV=1 `을 붙인다. 붙이지 않으면 Git Bash가 `/opt/...`를 Windows 경로로 바꿔 버린다.

**확인 명령은 cron과 같은 조건으로 실행한다.** cron은 `agent-admin`으로 monitor.sh를 실행하므로, 아래에서도 root가 아니라 `su - agent-admin -c '...'`로 실행한다. root는 권한 검사를 받지 않아서 root로 성공해도 `agent-admin`이 실행할 수 있다는 증거가 되지 않는다.

### 9.2 위치, 소유자, 권한

**확인 명령**

```bash
ls -ld /home/agent-admin/agent-app/bin
stat -c "%A %a %U:%G %n" /home/agent-admin/agent-app/bin/monitor.sh
id agent-admin
id agent-test
su - agent-test -c '/home/agent-admin/agent-app/bin/monitor.sh; echo exit=$?'
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`ls -ld /home/agent-admin/agent-app/bin`**

1. 구성 요소별 상세 분석
   - `ls` (List): 파일과 폴더의 정보를 보여 준다
   - `-l` (long): 권한, 소유자, 그룹, 크기, 시각을 함께 보여 준다
   - `-d` (directory): 폴더 안의 내용이 아니라 폴더 자신의 정보를 보여 준다
   - `/home/agent-admin/agent-app/bin`: `$AGENT_HOME/bin` 폴더다
2. 전체 동작
   - 스크립트가 들어 있는 폴더의 권한을 본다. 폴더에 `x` 권한이 없으면 안의 파일 권한이 맞아도 실행할 수 없다.

**`stat -c "%A %a %U:%G %n" /home/agent-admin/agent-app/bin/monitor.sh`**

1. 구성 요소별 상세 분석
   - `stat` (Status): 파일의 상세 정보를 보여 준다
   - `-c` (--format): 원하는 항목만 정한 형식으로 출력한다
   - `%A`: 권한을 `rwx` 글자로 보여 준다
   - `%a`: 권한을 숫자(8진수)로 보여 준다
   - `%U:%G`: 소유자와 그룹의 이름이다
   - `%n`: 파일 이름이다
2. 전체 동작
   - 요구사항의 세 값(소유자 `agent-dev`, 그룹 `agent-core`, 권한 `750`)을 한 줄로 보여 준다.

**`id agent-admin`**, **`id agent-test`**

1. 구성 요소별 상세 분석
   - `id` (Identity): 계정의 번호(uid), 기본 그룹(gid), 속한 그룹 전체(groups)를 보여 준다
   - `agent-admin`: cron으로 monitor.sh를 실행하는 계정이다
   - `agent-test`: `agent-core`에 속하지 않은 비교용 계정이다
2. 전체 동작
   - 실행 계정이 `agent-core` 그룹에 속하는지, 비교용 계정은 속하지 않는지 본다.

**`su - agent-test -c '/home/agent-admin/agent-app/bin/monitor.sh; echo exit=$?'`**

1. 구성 요소별 상세 분석
   - `su - agent-test`: `agent-test`로 로그인한 것처럼 바꾼다
   - `-c '...'`: 따옴표 안의 명령만 실행하고 돌아온다
   - `/home/agent-admin/agent-app/bin/monitor.sh`: `agent-test`에는 `$AGENT_HOME`이 없을 수 있어 전체 경로를 적었다
   - `echo exit=$?`: 바로 앞 명령의 종료 코드를 출력한다
2. 전체 동작
   - 그룹 밖의 계정은 실행하지 못하는지 확인한다. 권한 750의 마지막 `0`(그 밖의 사용자 권한 없음)이 실제로 막는지 보는 시험이다.

</details>

**결과**

```text
$ ls -ld /home/agent-admin/agent-app/bin
drwxr-x--- 2 agent-dev agent-core 4096 Dec 21 14:58 /home/agent-admin/agent-app/bin

$ stat -c "%A %a %U:%G %n" /home/agent-admin/agent-app/bin/monitor.sh
-rwxr-x--- 750 agent-dev:agent-core /home/agent-admin/agent-app/bin/monitor.sh

$ id agent-admin
uid=1000(agent-admin) gid=1002(agent-admin) groups=1002(agent-admin),1000(agent-common),1001(agent-core)

$ id agent-test
uid=1002(agent-test) gid=1004(agent-test) groups=1004(agent-test),1000(agent-common)

$ su - agent-test -c '/home/agent-admin/agent-app/bin/monitor.sh; echo exit=$?'
-bash: line 1: /home/agent-admin/agent-app/bin/monitor.sh: Permission denied
exit=126
```

**확인할 내용**

| 볼 곳 | 기대값 | 뜻 |
|---|---|---|
| `stat` 줄의 첫 칸 | `-rwxr-x---` | 소유자는 읽기·쓰기·실행, 그룹은 읽기·실행, 그 밖은 권한 없음 |
| `stat` 줄의 둘째 칸 | `750` | 요구한 권한 숫자 |
| `stat` 줄의 셋째 칸 | `agent-dev:agent-core` | 요구한 소유자와 그룹 |
| `id agent-admin`의 `groups` | `1001(agent-core)` 포함 | 실행 계정이 그룹 권한(`r-x`)으로 실행할 수 있다 |
| `agent-test`의 실행 결과 | `Permission denied`, `exit=126` | 그룹 밖 계정은 실행할 수 없다. 126은 "찾았지만 실행할 수 없음"을 뜻한다 |

**판정:** 정상이다.

### 9.3 정상 실행 → exit 0

**확인 명령**

```bash
su - agent-admin -c '$AGENT_HOME/bin/monitor.sh; echo exit=$?'
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`su - agent-admin -c '$AGENT_HOME/bin/monitor.sh; echo exit=$?'`**

1. 구성 요소별 상세 분석
   - `su - agent-admin`: cron과 같은 실행 계정으로 바꾼다. `-`가 있어야 `/etc/profile.d/`의 `AGENT_HOME` 등이 적용된다
   - `-c '...'`: 따옴표 안의 명령만 실행하고 돌아온다
   - `$AGENT_HOME/bin/monitor.sh`: 관제 스크립트다. 작은따옴표 안이라 `agent-admin`의 셸이 `$AGENT_HOME`을 바꾼다
   - `;`: 앞 명령의 성공과 관계없이 다음 명령을 실행한다
   - `echo exit=$?`: monitor.sh의 종료 코드를 출력한다. 0은 정상, 1은 치명적 이상이다
2. 전체 동작
   - 점검 → 수집 → 기록을 한 번 하고, 화면에는 나오지 않는 종료 코드까지 보여 준다.

</details>

**결과**

```text
====== SYSTEM MONITOR RESULT ======

[HEALTH CHECK]
Checking process 'agent-app-linux-x86'... [OK] (PID: 1299)
Checking port 15034... [OK]
Checking firewall... [OK] (active)

[RESOURCE MONITORING]
CPU Usage : 8.7%
MEM Usage : 16.4%
DISK Used : 1%

[WARNING] MEM threshold exceeded (16.4% > 10%)

====== STATISTICS REPORT ======
[CPU]
Average : 7.6%
Maximum : 35.2% at 2026-12-21 18:51:02
Minimum : 0.3% at 2026-12-21 14:06:03
[Memory]
Average : 16.2%
Maximum : 18.1% at 2026-12-21 18:51:02
Minimum : 13.0% at 2026-12-21 15:20:02
[Disk]
Average : 1.0%
Maximum : 1.0% at 2026-12-21 13:24:02
Minimum : 1.0% at 2026-12-21 13:24:02
[Samples]
Data Points: 488 samples
Period     : 2026-12-21 13:24:02 ~ 2026-12-21 21:37:50

[INFO] Log appended: /var/log/agent-app/monitor.log
exit=0
```

**확인할 내용**

| 볼 곳 | 기대값 | 뜻 |
|---|---|---|
| `Checking process` | `[OK] (PID: 숫자)` | 앱 프로세스를 찾았다 |
| `Checking port 15034` | `[OK]` | 15034번이 LISTEN 상태다 |
| `Checking firewall` | `[OK] (active)` | 방화벽이 켜져 있다 |
| `[RESOURCE MONITORING]` | CPU, MEM, DISK 세 값 | 자원을 수집했다 |
| `[INFO] Log appended` | `/var/log/agent-app/monitor.log` | 로그에 한 줄 기록했다 |
| 마지막 줄 | `exit=0` | 정상 종료 |

`[WARNING] MEM threshold exceeded`는 이상이 아니다. 컨테이너는 PC 전체의 메모리를 보는데 사용률이 기준 10%를 넘기 때문이며, 요구사항대로 경고만 하고 계속 실행했다. `STATISTICS REPORT`는 `report.sh`의 누적 통계다(3.1).

**판정:** 정상이다.

### 9.4 프로세스 이상 → exit 1

앱을 끄지 않고 시험하기 위해, 이번 실행에서만 **없는 이름**을 점검하게 한다. monitor.sh는 `APP_NAME` 환경 변수가 있으면 그 이름을 점검한다.

**확인 명령**

```bash
su - agent-admin -c 'APP_NAME=no-such-app $AGENT_HOME/bin/monitor.sh; echo exit=$?'
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`su - agent-admin -c 'APP_NAME=no-such-app $AGENT_HOME/bin/monitor.sh; echo exit=$?'`**

1. 구성 요소별 상세 분석
   - `APP_NAME=no-such-app`: 명령 바로 앞에 `이름=값`을 적으면 그 명령에만 환경 변수가 적용된다. 실행 중인 적 없는 이름을 넣었다
   - `$AGENT_HOME/bin/monitor.sh`: 관제 스크립트다. 스크립트 안의 `APP_NAME="${APP_NAME:-agent-app-linux-x86}"`이 넘겨받은 값을 쓴다
   - `echo exit=$?`: 종료 코드를 출력한다
2. 전체 동작
   - 프로세스가 없는 상황을 만들어, 스크립트가 바로 실패로 끝나는지 본다. 앱과 crontab은 건드리지 않는다.

</details>

**결과**

```text
====== SYSTEM MONITOR RESULT ======

[HEALTH CHECK]
Checking process 'no-such-app'... [FAIL]
[2026-12-21 21:37:50] [ERROR] process 'no-such-app' is not running
exit=1
```

**확인할 내용**

| 볼 곳 | 기대값 | 뜻 |
|---|---|---|
| `Checking process` | `[FAIL]` | 프로세스를 찾지 못했다 |
| `[ERROR]` 줄 | `is not running` | 실패 사유. stderr로 나오므로 cron에서는 `monitor_error.log`에 남는다 |
| 포트·방화벽·자원 줄 | 없음 | 치명적 이상이라 다음 단계로 가지 않고 끝났다 |
| 마지막 줄 | `exit=1` | 요구사항의 종료 코드 |

실제로 앱을 꺼서 시험하는 방법은 2.8 확인 5에 있다. 그 방법은 앱을 다시 띄워야 하므로 마지막에 한다.

**판정:** 정상이다.

### 9.5 포트 이상 → exit 1

프로세스는 그대로 두고, 이번 실행에서만 **아무도 쓰지 않는 15999번**을 점검하게 한다.

**확인 명령**

```bash
su - agent-admin -c 'AGENT_PORT=15999 $AGENT_HOME/bin/monitor.sh; echo exit=$?'
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`su - agent-admin -c 'AGENT_PORT=15999 $AGENT_HOME/bin/monitor.sh; echo exit=$?'`**

1. 구성 요소별 상세 분석
   - `AGENT_PORT=15999`: 이번 실행에서만 점검할 포트를 15999로 바꾼다. `su -`가 읽는 `/etc/profile.d/`의 `AGENT_PORT=15034`보다 나중에 적용되므로 이 값이 쓰인다
   - `$AGENT_HOME/bin/monitor.sh`: 관제 스크립트다. 스크립트는 `ss -H -ltn "sport = :포트"`로 LISTEN 상태인지 본다
   - `echo exit=$?`: 종료 코드를 출력한다
2. 전체 동작
   - 프로세스는 있지만 포트가 열려 있지 않은 상황을 만들어, 프로세스 점검은 통과하고 포트 점검에서 실패하는지 본다.

</details>

**결과**

```text
====== SYSTEM MONITOR RESULT ======

[HEALTH CHECK]
Checking process 'agent-app-linux-x86'... [OK] (PID: 1299)
Checking port 15999... [FAIL]
[2026-12-21 21:37:50] [ERROR] TCP port 15999 is not listening
exit=1
```

**확인할 내용**

| 볼 곳 | 기대값 | 뜻 |
|---|---|---|
| `Checking process` | `[OK]` | 프로세스는 정상이다. 두 점검이 따로 동작함을 보여 준다 |
| `Checking port` | `[FAIL]` | 포트가 LISTEN이 아니다 |
| `[ERROR]` 줄 | `is not listening` | 실패 사유 |
| 마지막 줄 | `exit=1` | 요구사항의 종료 코드 |

**판정:** 정상이다.

### 9.6 방화벽 비활성 → 경고만 하고 계속

방화벽을 잠시 껐다가 **시험이 끝나면 반드시 다시 켠다.**

**확인 명령**

```bash
ufw disable
su - agent-admin -c '$AGENT_HOME/bin/monitor.sh | grep -E "firewall|WARNING|INFO"; echo exit=${PIPESTATUS[0]}'
ufw --force enable
ufw status | head -n 1
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`ufw disable`**

1. 구성 요소별 상세 분석
   - `ufw` (Uncomplicated Firewall): 방화벽 규칙을 관리한다
   - `disable`: 방화벽을 끈다. 규칙은 지워지지 않는다
2. 전체 동작
   - 방화벽이 꺼진 상황을 만든다.

**`su - agent-admin -c '$AGENT_HOME/bin/monitor.sh | grep -E "firewall|WARNING|INFO"; echo exit=${PIPESTATUS[0]}'`**

1. 구성 요소별 상세 분석
   - `$AGENT_HOME/bin/monitor.sh`: 관제 스크립트다. 방화벽 상태는 `sudo -n /usr/sbin/ufw status`로 읽는다. `agent-admin`은 sudoers 설정으로 이 명령만 비밀번호 없이 실행할 수 있다(2.7)
   - `|` (파이프): 앞 명령의 출력을 뒤 명령의 입력으로 넘긴다
   - `grep -E "firewall|WARNING|INFO"`: 세 단어 중 하나가 들어간 줄만 보여 준다. `-E`는 `|`를 "또는"으로 쓰는 확장 정규식이다
   - `${PIPESTATUS[0]}`: 파이프의 첫 번째 명령(monitor.sh)의 종료 코드다. `$?`는 마지막 명령(grep)의 코드라서 쓰지 않았다
2. 전체 동작
   - 출력에서 필요한 줄만 골라, 경고 후에도 로그를 기록하고 정상 종료하는지 본다.

**`ufw --force enable`**

1. 구성 요소별 상세 분석
   - `enable`: 방화벽을 켠다
   - `--force`: "SSH 접속이 끊길 수 있다"는 확인 질문을 건너뛴다
2. 전체 동작
   - 시험 전 상태로 되돌린다.

**`ufw status | head -n 1`**

1. 구성 요소별 상세 분석
   - `ufw status`: 방화벽 상태와 규칙을 보여 준다
   - `head -n 1`: 첫 줄만 보여 준다
2. 전체 동작
   - 방화벽이 다시 켜졌는지 확인한다.

</details>

**결과**

```text
$ ufw disable
Firewall stopped and disabled on system startup

$ su - agent-admin -c '$AGENT_HOME/bin/monitor.sh | grep -E "firewall|WARNING|INFO"; echo exit=${PIPESTATUS[0]}'
Checking firewall... [WARNING] firewall is not active
[WARNING] MEM threshold exceeded (16.5% > 10%)
[INFO] Log appended: /var/log/agent-app/monitor.log
exit=0

$ ufw --force enable
Firewall is active and enabled on system startup

$ ufw status | head -n 1
Status: active
```

**확인할 내용**

| 볼 곳 | 기대값 | 뜻 |
|---|---|---|
| `Checking firewall` | `[WARNING] firewall is not active` | 꺼진 것을 감지하고 경고했다 |
| `[INFO] Log appended` | 있음 | 경고 후에도 멈추지 않고 기록까지 했다 |
| `exit=` | `0` | 비치명적 항목이라 실패로 끝내지 않았다 |
| 마지막 `ufw status` | `Status: active` | 시험 후 원래대로 되돌렸다 |

**판정:** 정상이다.

### 9.7 CPU, 메모리, 디스크 수집

스크립트가 보여 준 값을 같은 시각에 직접 확인한 값과 비교한다.

**확인 명령**

```bash
df -P /
grep -E '^(MemTotal|MemAvailable):' /proc/meminfo
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`df -P /`**

1. 구성 요소별 상세 분석
   - `df` (Disk Free): 파일 시스템별 사용량을 보여 준다
   - `-P` (--portability): 한 파일 시스템을 한 줄에 고정된 칸으로 출력한다. 장치 이름이 길어도 줄이 나뉘지 않아 스크립트가 읽기 쉽다
   - `/`: 루트 파티션만 본다
2. 전체 동작
   - 요구사항의 "루트 파티션 Used%"를 보여 준다. monitor.sh도 이 출력의 `Capacity` 칸을 쓴다.

**`grep -E '^(MemTotal|MemAvailable):' /proc/meminfo`**

1. 구성 요소별 상세 분석
   - `grep -E`: 확장 정규식으로 줄을 고른다
   - `^(MemTotal|MemAvailable):`: 줄 맨 앞(`^`)이 `MemTotal:` 또는 `MemAvailable:`인 줄이다
   - `/proc/meminfo`: 커널이 보여 주는 메모리 정보다
2. 전체 동작
   - 전체 메모리와 지금 쓸 수 있는 메모리를 본다. monitor.sh는 `(MemTotal - MemAvailable) / MemTotal × 100`으로 사용률을 계산한다.

</details>

**결과**

```text
$ df -P /
Filesystem     1024-blocks    Used  Available Capacity Mounted on
overlay         1055762868 1752796 1000306600       1% /

$ grep -E '^(MemTotal|MemAvailable):' /proc/meminfo
MemTotal:        6044936 kB
MemAvailable:    5047796 kB
```

**확인할 내용**

| 항목 | 직접 확인한 값 | 스크립트 값(9.6) | 계산 방법 |
|---|---|---|---|
| DISK_USED | `Capacity` 칸 `1%` | `DISK_USED:1%` | `df -P /`의 사용률 그대로 |
| MEM | (6044936 − 5047796) ÷ 6044936 × 100 = 16.5% | `16.5%` | 쓸 수 있는 메모리를 뺀 나머지의 비율 |
| CPU | 순간값이라 직접 비교하지 않는다 | 0~100 사이의 값 | `/proc/stat`을 1초 간격으로 두 번 읽어, 그사이 쉰 시간을 뺀 비율 |

CPU 값은 1초 동안의 평균이라 실행할 때마다 다르다. 부하를 주면 값이 올라가는지 보는 시험은 2.8 확인 2에 있다.

**판정:** 정상이다.

### 9.8 임계값 경고 → 경고만 하고 계속

평소 값으로는 MEM만 기준을 넘으므로, 이번 실행에서만 기준을 바꿔 세 항목을 모두 시험한다. monitor.sh는 `CPU_LIMIT`, `MEM_LIMIT`, `DISK_LIMIT` 환경 변수가 있으면 그 값을 기준으로 쓴다. 기본값은 요구사항대로 20, 10, 80이다.

**확인 명령**

```bash
su - agent-admin -c 'CPU_LIMIT=0 MEM_LIMIT=0 DISK_LIMIT=0 $AGENT_HOME/bin/monitor.sh | grep WARNING; echo exit=${PIPESTATUS[0]}'
su - agent-admin -c 'CPU_LIMIT=100 MEM_LIMIT=100 DISK_LIMIT=100 $AGENT_HOME/bin/monitor.sh | grep -c WARNING; echo exit=${PIPESTATUS[0]}'
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`su - agent-admin -c 'CPU_LIMIT=0 MEM_LIMIT=0 DISK_LIMIT=0 $AGENT_HOME/bin/monitor.sh | grep WARNING; echo exit=${PIPESTATUS[0]}'`**

1. 구성 요소별 상세 분석
   - `CPU_LIMIT=0 MEM_LIMIT=0 DISK_LIMIT=0`: 이번 실행에서만 세 기준을 0%로 낮춘다. 값이 0보다 크면 모두 경고가 나와야 한다
   - `| grep WARNING`: 경고 줄만 보여 준다
   - `${PIPESTATUS[0]}`: monitor.sh의 종료 코드다
2. 전체 동작
   - 세 항목이 모두 기준을 넘는 상황에서 각각 경고가 나오고, 그래도 정상 종료하는지 본다.

**`su - agent-admin -c 'CPU_LIMIT=100 MEM_LIMIT=100 DISK_LIMIT=100 $AGENT_HOME/bin/monitor.sh | grep -c WARNING; echo exit=${PIPESTATUS[0]}'`**

1. 구성 요소별 상세 분석
   - `CPU_LIMIT=100 MEM_LIMIT=100 DISK_LIMIT=100`: 기준을 100%로 올린다. 사용률은 100%를 넘을 수 없으므로 경고가 나오면 안 된다
   - `grep -c WARNING`: `-c`(--count)는 줄 대신 맞는 줄의 개수를 출력한다
2. 전체 동작
   - 기준을 넘지 않으면 경고하지 않는지 본다.

</details>

**결과**

```text
$ su - agent-admin -c 'CPU_LIMIT=0 MEM_LIMIT=0 DISK_LIMIT=0 $AGENT_HOME/bin/monitor.sh | grep WARNING; echo exit=${PIPESTATUS[0]}'
[WARNING] CPU threshold exceeded (1.2% > 0%)
[WARNING] MEM threshold exceeded (16.5% > 0%)
[WARNING] DISK threshold exceeded (1% > 0%)
exit=0

$ su - agent-admin -c 'CPU_LIMIT=100 MEM_LIMIT=100 DISK_LIMIT=100 $AGENT_HOME/bin/monitor.sh | grep -c WARNING; echo exit=${PIPESTATUS[0]}'
0
exit=0
```

**확인할 내용**

| 볼 곳 | 기대값 | 뜻 |
|---|---|---|
| 기준 0일 때 경고 줄 | CPU, MEM, DISK 3줄 | 세 항목을 각각 비교한다 |
| 경고 줄의 괄호 | `(값% > 기준%)` | 어떤 값이 어떤 기준을 넘었는지 보여 준다 |
| 기준 100일 때 개수 | `0` | 넘지 않으면 경고하지 않는다 |
| 두 실행의 `exit=` | `0` | 경고는 실패가 아니다 |

비교는 "초과"(`>`)다. 값이 기준과 같으면, 예를 들어 CPU가 정확히 20%이면 경고하지 않는다.

**판정:** 정상이다.

### 9.9 로그 파일과 형식

**확인 명령**

```bash
tail -n 3 /var/log/agent-app/monitor.log
grep -cvE '^\[[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}\] PID:[0-9]+ CPU:[0-9.]+% MEM:[0-9.]+% DISK_USED:[0-9]+%$' /var/log/agent-app/monitor.log
wc -l < /var/log/agent-app/monitor.log
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`tail -n 3 /var/log/agent-app/monitor.log`**

1. 구성 요소별 상세 분석
   - `tail` (꼬리): 파일의 끝부분을 보여 준다
   - `-n 3` (--lines): 마지막 3줄만 보여 준다
   - `/var/log/agent-app/monitor.log`: 요구사항의 로그 파일이다
2. 전체 동작
   - 가장 최근의 기록을 눈으로 확인한다.

**`grep -cvE '^\[...\] PID:[0-9]+ CPU:[0-9.]+% MEM:[0-9.]+% DISK_USED:[0-9]+%$' /var/log/agent-app/monitor.log`**

1. 구성 요소별 상세 분석
   - `-c` (--count): 줄 대신 개수를 출력한다
   - `-v` (--invert-match): 패턴에 **맞지 않는** 줄을 고른다
   - `-E`: `{4}`, `+` 같은 확장 정규식을 쓴다
   - `^` … `$`: 줄의 처음부터 끝까지 패턴과 똑같아야 한다. 앞뒤에 다른 글자가 붙으면 맞지 않는다
   - `\[[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}\]`: `[YYYY-MM-DD HH:MM:SS]`. `\[`는 대괄호 글자 자체를 뜻한다
   - `PID:[0-9]+`: `PID:` 뒤에 숫자 하나 이상
   - `CPU:[0-9.]+%`, `MEM:[0-9.]+%`: 소수점이 있을 수 있는 숫자와 `%`
   - `DISK_USED:[0-9]+%`: 정수와 `%`
2. 전체 동작
   - 로그 전체에서 요구 형식과 다른 줄의 개수를 센다. 0이면 모든 줄이 형식에 맞다.

**`wc -l < /var/log/agent-app/monitor.log`**

1. 구성 요소별 상세 분석
   - `wc -l` (Word Count, lines): 줄 수를 센다
   - `<`: 파일을 입력으로 넘긴다. 이렇게 하면 파일 이름 없이 숫자만 출력된다
2. 전체 동작
   - 검사한 줄이 몇 줄인지 본다. 0줄짜리 파일도 "맞지 않는 줄 0개"가 되므로 함께 확인한다.

</details>

**결과**

```text
$ tail -n 3 /var/log/agent-app/monitor.log
[2026-12-21 21:38:04] PID:1299 CPU:8.0% MEM:16.5% DISK_USED:1%
[2026-12-21 21:38:06] PID:1299 CPU:1.2% MEM:16.5% DISK_USED:1%
[2026-12-21 21:38:07] PID:1299 CPU:9.1% MEM:16.5% DISK_USED:1%

$ grep -cvE '^\[[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}\] PID:[0-9]+ CPU:[0-9.]+% MEM:[0-9.]+% DISK_USED:[0-9]+%$' /var/log/agent-app/monitor.log
0

$ wc -l < /var/log/agent-app/monitor.log
492
```

**확인할 내용**

| 볼 곳 | 기대값 | 뜻 |
|---|---|---|
| `tail` 출력 | `[날짜 시각] PID:숫자 CPU:값% MEM:값% DISK_USED:값%` | 요구 형식과 같다 |
| `grep -cv` 출력 | `0` | 형식이 다른 줄이 하나도 없다 |
| `wc -l` 출력 | 1 이상 | 검사할 줄이 실제로 있다 |

로그에 `[WARNING]`이나 `[ERROR]` 같은 다른 줄은 섞이지 않는다. 경고와 오류는 화면(stderr 포함)에만 나오고, 로그에는 지표 한 줄만 쓴다.

**판정:** 정상이다.

### 9.10 최대 10MB, 최대 10개 유지

실제 로그를 10MB로 채우면 원래 기록을 되돌리기 번거롭다. 그래서 **같은 설정을 경로만 바꿔** `/tmp/rot`에서 시험한다. 실제 로그 폴더에서 하는 방법은 2.9 확인 4에 있다.

**먼저 설정을 확인한다.**

```bash
cat /etc/logrotate.d/agent-app
cat /etc/cron.d/agent-logrotate
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`cat /etc/logrotate.d/agent-app`**

1. 구성 요소별 상세 분석
   - `cat` (Concatenate): 파일 내용을 그대로 출력한다
   - `/etc/logrotate.d/agent-app`: 이 프로젝트의 로그 회전 설정이다
2. 전체 동작
   - 크기 기준(`size 10M`)과 보관 개수(`rotate 9`)를 확인한다.

**`cat /etc/cron.d/agent-logrotate`**

1. 구성 요소별 상세 분석
   - `/etc/cron.d/agent-logrotate`: logrotate를 주기적으로 실행하는 시스템 cron 설정이다
2. 전체 동작
   - logrotate가 5분마다 실행되는지 확인한다.

</details>

```text
$ cat /etc/logrotate.d/agent-app
# logrotate-agent-app.conf - 로그 회전 설정
#   2_cron.sh 가 /etc/logrotate.d/agent-app 에 설치하고, cron 이 5분마다 실행한다.
#   회전은 "크기" 기준이다. 오래된 로그의 압축과 삭제(시간 기준)는 log_retention.sh 가 맡는다.

# 두 로그에 공통으로 적용하는 설정
#   su             로그 폴더는 그룹도 쓸 수 있어, root 대신 이 계정과 그룹의 권한으로 처리한다
#   size 10M       10MB 를 넘으면 회전한다(날짜와 관계없이 크기로만 판단)
#   rotate 9       회전된 파일을 9개까지 남긴다. 현재 파일을 더해 최대 10개다
#   missingok      로그가 아직 없어도 오류로 처리하지 않는다
#   notifempty     비어 있으면 회전하지 않는다
#   nocompress     압축하지 않는다. report.sh 가 읽을 수 있고, 압축은 log_retention.sh 가 한다
#   dateext, dateformat, extension
#                  이름을 monitor.<날짜-시각>.log 로 만든다. 확장자가 .log 여야
#                  log_retention.sh 의 *.log 대상에 포함된다

# 관제 로그: 이름을 바꾸고 새 파일을 만든다.
# monitor.sh 는 실행할 때마다 파일을 새로 열므로 다음 기록부터 새 파일에 쓴다.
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

# 앱 로그: 복사한 뒤 원본을 비운다(copytruncate).
# 앱은 파일을 계속 열어 두므로 이름을 바꾸면 옛 파일에 계속 쓴다. 복사와 비우기 사이에
# 기록된 줄은 유실될 수 있다.
/var/log/agent-app/agent_app.log {
    su agent-admin agent-core
    size 10M
    rotate 9
    missingok
    notifempty
    nocompress
    dateext
    dateformat .%Y%m%d-%H%M%S
    extension .log
    copytruncate
}

$ cat /etc/cron.d/agent-logrotate
*/5 * * * * root /usr/sbin/logrotate /etc/logrotate.d/agent-app 2>>/var/log/agent-app/monitor_error.log
```

`size 10M`은 10MB에 **이르면** 회전하고, `rotate 9`는 회전된 파일 9개에 현재 파일 1개를 더해 최대 10개를 남긴다.

**시험 명령**

```bash
install -d -o agent-admin -g agent-core -m 2770 /tmp/rot
sed 's#/var/log/agent-app#/tmp/rot#' /etc/logrotate.d/agent-app > /tmp/rot.conf
truncate -s 10485759 /tmp/rot/monitor.log; chown agent-admin:agent-core /tmp/rot/monitor.log; chmod 660 /tmp/rot/monitor.log
logrotate -s /tmp/rot.state /tmp/rot.conf; ls -l /tmp/rot
truncate -s 10M /tmp/rot/monitor.log; logrotate -s /tmp/rot.state /tmp/rot.conf; ls -l /tmp/rot
for i in $(seq 12); do truncate -s 10M /tmp/rot/monitor.log; sleep 1; logrotate -s /tmp/rot.state /tmp/rot.conf; done; ls /tmp/rot; ls /tmp/rot | wc -l
rm -r /tmp/rot /tmp/rot.conf /tmp/rot.state
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`install -d -o agent-admin -g agent-core -m 2770 /tmp/rot`**

1. 구성 요소별 상세 분석
   - `install -d` (directory): 폴더를 만든다
   - `-o agent-admin -g agent-core`: 소유자와 그룹을 실제 로그 폴더와 같게 한다
   - `-m 2770`: 권한도 실제 로그 폴더와 같게 한다. 앞의 `2`는 setgid로, 안에 만든 파일이 폴더의 그룹을 물려받게 한다
   - `/tmp/rot`: 시험용 폴더다
2. 전체 동작
   - 실제 로그 폴더와 같은 조건의 빈 폴더를 만든다. 설정의 `su agent-admin agent-core`가 이 조건에서 동작해야 하기 때문이다.

**`sed 's#/var/log/agent-app#/tmp/rot#' /etc/logrotate.d/agent-app > /tmp/rot.conf`**

1. 구성 요소별 상세 분석
   - `sed` (Stream Editor): 글자를 바꿔 출력한다
   - `s#찾을 것#바꿀 것#`: 처음 나오는 것을 바꾼다. 경로에 `/`가 있어 구분 기호로 `#`를 썼다
   - `> /tmp/rot.conf`: 결과를 새 파일에 저장한다. 원래 설정은 바뀌지 않는다
2. 전체 동작
   - 경로만 시험 폴더로 바꾼, 내용이 같은 설정 파일을 만든다.

**`truncate -s 10485759 /tmp/rot/monitor.log; chown agent-admin:agent-core /tmp/rot/monitor.log; chmod 660 /tmp/rot/monitor.log`**

1. 구성 요소별 상세 분석
   - `truncate -s 10485759`: 파일을 정확히 10485759바이트(10MB보다 1바이트 작게)로 만든다. 없으면 새로 만든다
   - `chown agent-admin:agent-core`: 소유자와 그룹을 실제 로그와 같게 한다
   - `chmod 660`: 권한을 실제 로그와 같게 한다
2. 전체 동작
   - 기준 바로 아래 크기의 로그를 만든다.

**`logrotate -s /tmp/rot.state /tmp/rot.conf; ls -l /tmp/rot`**

1. 구성 요소별 상세 분석
   - `logrotate`: 설정대로 로그를 회전한다
   - `-s /tmp/rot.state` (--state): 마지막 회전 기록을 남길 파일이다. 실제 기록(`/var/lib/logrotate/status`)을 건드리지 않으려고 따로 지정했다
   - `/tmp/rot.conf`: 시험용 설정이다
   - `ls -l /tmp/rot`: 회전 뒤의 파일 목록과 크기를 보여 준다
2. 전체 동작
   - 10MB보다 작으면 회전하지 않는지 본다.

**`truncate -s 10M /tmp/rot/monitor.log; logrotate -s /tmp/rot.state /tmp/rot.conf; ls -l /tmp/rot`**

1. 구성 요소별 상세 분석
   - `truncate -s 10M`: 파일을 정확히 10485760바이트(10 × 1024 × 1024)로 만든다
2. 전체 동작
   - 10MB가 되면 회전하는지 본다.

**`for i in $(seq 12); do truncate -s 10M /tmp/rot/monitor.log; sleep 1; logrotate -s /tmp/rot.state /tmp/rot.conf; done; ls /tmp/rot; ls /tmp/rot | wc -l`**

1. 구성 요소별 상세 분석
   - `for i in $(seq 12); do ... done`: `seq 12`가 출력한 1~12를 하나씩 `i`에 넣고 사이의 명령을 12번 반복한다
   - `sleep 1`: 1초 기다린다. 회전한 파일 이름에 초까지 들어가므로, 같은 초에 두 번 회전해 이름이 겹치지 않게 한다
   - `ls /tmp/rot`: 파일 이름만 보여 준다
   - `ls /tmp/rot | wc -l`: 파일 개수를 센다
2. 전체 동작
   - 앞의 1번과 합쳐 13번 회전시킨 뒤, 10개를 넘는 오래된 파일이 지워지는지 본다.

**`rm -r /tmp/rot /tmp/rot.conf /tmp/rot.state`**

1. 구성 요소별 상세 분석
   - `rm -r` (Remove, recursive): 폴더와 안의 내용까지 지운다
2. 전체 동작
   - 시험에 쓴 파일을 모두 지워 원래대로 되돌린다.

</details>

**결과**

```text
$ install -d -o agent-admin -g agent-core -m 2770 /tmp/rot

$ sed 's#/var/log/agent-app#/tmp/rot#' /etc/logrotate.d/agent-app > /tmp/rot.conf

$ truncate -s 10485759 /tmp/rot/monitor.log; chown agent-admin:agent-core /tmp/rot/monitor.log; chmod 660 /tmp/rot/monitor.log

$ logrotate -s /tmp/rot.state /tmp/rot.conf; ls -l /tmp/rot
total 0
-rw-rw---- 1 agent-admin agent-core 10485759 Dec 21 21:38 monitor.log

$ truncate -s 10M /tmp/rot/monitor.log; logrotate -s /tmp/rot.state /tmp/rot.conf; ls -l /tmp/rot
total 0
-rw-rw---- 1 agent-admin agent-core 10485760 Dec 21 21:38 monitor.20261221-213818.log
-rw-rw---- 1 agent-admin agent-core        0 Dec 21 21:38 monitor.log

$ for i in $(seq 12); do truncate -s 10M /tmp/rot/monitor.log; sleep 1; logrotate -s /tmp/rot.state /tmp/rot.conf; done; ls /tmp/rot; ls /tmp/rot | wc -l
monitor.20261221-213822.log
monitor.20261221-213823.log
monitor.20261221-213824.log
monitor.20261221-213825.log
monitor.20261221-213826.log
monitor.20261221-213827.log
monitor.20261221-213828.log
monitor.20261221-213829.log
monitor.20261221-213830.log
monitor.log
10

$ rm -r /tmp/rot /tmp/rot.conf /tmp/rot.state
```

**확인할 내용**

| 단계 | 기대값 | 뜻 |
|---|---|---|
| 10485759바이트 | `monitor.log` 1개 그대로 | 10MB 미만이면 회전하지 않는다 |
| 10485760바이트 | `monitor.날짜-시각.log`(10485760)와 빈 `monitor.log`(0) | 10MB가 되면 회전하고, 새 로그를 만든다 |
| 새 `monitor.log`의 권한 | `-rw-rw---- agent-admin agent-core` | `create 0660 agent-admin agent-core`대로 만들어져 다음 실행에서 계속 기록할 수 있다 |
| 13번 회전 후 개수 | `10` | 회전된 9개와 현재 1개. 가장 오래된 4개(`213818`과 그 뒤 3개)는 지워졌다 |

logrotate는 5분마다 확인하므로 실제 로그는 그사이 10MB를 잠깐 넘을 수 있다. 관제 로그는 1분에 약 60바이트씩만 늘어 실제로 문제가 되지 않는다(8절).

**판정:** 정상이다.

### 9.11 crontab 매분 등록

**확인 명령**

```bash
crontab -l -u agent-admin
pgrep -a -x cron
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`crontab -l -u agent-admin`**

1. 구성 요소별 상세 분석
   - `crontab` (Cron Table): 계정별 예약 작업 목록을 관리한다
   - `-l` (list): 등록된 내용을 보여 준다
   - `-u agent-admin` (user): 볼 계정이다. root만 다른 계정의 crontab을 볼 수 있다
2. 전체 동작
   - `agent-admin`의 crontab에 monitor.sh가 매분 등록되어 있는지 본다.

**`pgrep -a -x cron`**

1. 구성 요소별 상세 분석
   - `pgrep` (Process Grep): 이름으로 프로세스를 찾는다
   - `-a` (--list-full): PID와 함께 실행 명령을 보여 준다
   - `-x` (--exact): 이름이 정확히 `cron`인 것만 찾는다
2. 전체 동작
   - 예약 작업을 실행하는 cron 데몬이 떠 있는지 본다. 등록만 되어 있고 cron이 없으면 아무것도 실행되지 않는다.

</details>

**결과**

```text
$ crontab -l -u agent-admin
SHELL=/bin/bash
AGENT_HOME=/home/agent-admin/agent-app
AGENT_PORT=15034
AGENT_LOG_DIR=/var/log/agent-app
# 매분 관제. 지표는 monitor.log 에, 실패 사유(stderr)는 monitor_error.log 에 남는다.
* * * * * /home/agent-admin/agent-app/bin/monitor.sh >/dev/null 2>>/var/log/agent-app/monitor_error.log
# 매일 03:10 로그 보존 정책(보너스 2)
10 3 * * * /home/agent-admin/agent-app/bin/log_retention.sh >/dev/null 2>>/var/log/agent-app/monitor_error.log

$ pgrep -a -x cron
275 cron
```

**확인할 내용**

| 볼 곳 | 기대값 | 뜻 |
|---|---|---|
| 작업 줄의 앞 5칸 | `* * * * *` | 분, 시, 일, 월, 요일이 모두 `*`라 매분 실행한다 |
| 작업 줄의 명령 | `/home/agent-admin/agent-app/bin/monitor.sh` | 요구한 스크립트다 |
| 위쪽의 변수 줄 | `AGENT_HOME`, `AGENT_PORT`, `AGENT_LOG_DIR` | cron은 `/etc/profile.d/`를 읽지 않으므로 crontab에 직접 적었다 |
| `>/dev/null 2>>...monitor_error.log` | 있음 | 화면 출력은 버리고, 실패 사유만 따로 남긴다 |
| `pgrep` 출력 | `PID cron` | cron 데몬이 실행 중이다 |

**판정:** 정상이다.

### 9.12 1~2분 안에 자동 기록

직접 실행하지 않고 2분을 기다려 cron이 남긴 줄만 본다.

**확인 명령**

```bash
date '+%F %T'; wc -l < /var/log/agent-app/monitor.log
sleep 120
date '+%F %T'; wc -l < /var/log/agent-app/monitor.log; tail -n 2 /var/log/agent-app/monitor.log
```

<details>
<summary><b>명령어 상세 설명</b> (눌러서 펼치기)</summary>

**`date '+%F %T'; wc -l < /var/log/agent-app/monitor.log`**

1. 구성 요소별 상세 분석
   - `date '+%F %T'`: 지금 시각을 `YYYY-MM-DD HH:MM:SS`로 출력한다. `%F`는 날짜, `%T`는 시각이다
   - `wc -l <`: 로그의 줄 수를 숫자만 출력한다
2. 전체 동작
   - 기다리기 전의 시각과 줄 수를 기록한다.

**`sleep 120`**

1. 구성 요소별 상세 분석
   - `sleep` (잠자기): 지정한 초만큼 기다린다
   - `120`: 2분이다
2. 전체 동작
   - 그사이 cron이 매분 0초에 monitor.sh를 실행하도록 기다린다.

**`date '+%F %T'; wc -l < /var/log/agent-app/monitor.log; tail -n 2 /var/log/agent-app/monitor.log`**

1. 구성 요소별 상세 분석
   - `tail -n 2`: 마지막 2줄을 보여 준다
2. 전체 동작
   - 2분 뒤의 줄 수와 새로 생긴 줄의 시각을 본다.

</details>

**결과**

```text
$ date '+%F %T'; wc -l < /var/log/agent-app/monitor.log
2026-12-21 21:38:38
492

$ sleep 120

$ date '+%F %T'; wc -l < /var/log/agent-app/monitor.log; tail -n 2 /var/log/agent-app/monitor.log
2026-12-21 21:40:38
494
[2026-12-21 21:39:02] PID:1299 CPU:8.7% MEM:16.7% DISK_USED:1%
[2026-12-21 21:40:02] PID:1299 CPU:10.7% MEM:16.5% DISK_USED:1%
```

**확인할 내용**

| 볼 곳 | 기대값 | 뜻 |
|---|---|---|
| 줄 수 | 492 → 494 | 2분 동안 2줄이 늘었다 |
| 새 줄의 시각 | `21:39:02`, `21:40:02` | 기다리는 동안 직접 실행하지 않았으므로 cron이 남긴 줄이다. 정확히 1분 간격이다 |
| 시각의 초 | `:02` | cron이 매분 0초에 시작하고, CPU를 1초 동안 재고 기록하기까지 약 2초 걸린다 |

새 줄이 생기지 않으면 `cat /var/log/agent-app/monitor_error.log`로 실패 사유를 보고, `pgrep -x cron`으로 cron이 떠 있는지 확인한다. 컨테이너를 재시작하면 cron이 자동으로 켜지지 않는다(1.3).

**판정:** 정상이다.

### 9.13 최종 점검표

| 요구사항 | 확인 | 결과 |
|---|---|---|
| `$AGENT_HOME/bin/monitor.sh`, `agent-dev:agent-core`, 750 | 9.2 | ✅ |
| 실행 계정 `agent-admin`이 `agent-core`에 속함 | 9.2 | ✅ |
| 프로세스 이상 시 `exit 1` | 9.4 | ✅ |
| TCP 15034 LISTEN 아니면 `exit 1` | 9.5 | ✅ |
| 방화벽 비활성 시 경고 후 계속 | 9.6 | ✅ |
| CPU, 메모리, 디스크 Used% 수집 | 9.7 | ✅ |
| CPU>20, MEM>10, DISK_USED>80 경고 후 계속 | 9.8 | ✅ |
| `/var/log/agent-app/monitor.log`에 정해진 형식으로 기록 | 9.9 | ✅ |
| 최대 10MB, 최대 10개 유지 | 9.10 | ✅ |
| `agent-admin` crontab에 매분 등록 | 9.11 | ✅ |
| 1~2분 안에 자동으로 새 줄 추가 | 9.12 | ✅ |
