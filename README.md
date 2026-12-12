# B4-1 요구사항 수행 내역서

제공 앱 `agent-app-linux-x86`을 Docker 컨테이너(Ubuntu 22.04)에서 실행하고, 보안·권한·관제·로그 관리를 구성한 기록이다.
아래 출력은 모두 2026-12-12에 실제 컨테이너에서 얻은 것이며, 원본 전체는 [docs/evidence/](docs/evidence/)에 있다.

**제출물:** 이 문서(요구사항 수행 내역서), [bin/monitor.sh](bin/monitor.sh)(관제 스크립트)
**보너스:** [bin/report.sh](bin/report.sh), [bin/log_retention.sh](bin/log_retention.sh)
**참고:** [과제 목표별 예상 질문과 답변](docs/예상질문_답변.md)

## 1. 구성과 실행 방법

### 폴더 구조

```text
.
├── README.md             이 문서(요구사항 수행 내역서)
├── Dockerfile            이미지를 만드는 방법
├── docker-compose.yml    컨테이너를 실행하는 설정
├── .dockerignore         이미지에 넣지 않을 파일 목록
├── .gitignore            저장소에 올리지 않을 파일 목록
├── app/                  제공 앱을 두는 곳
├── bin/                  서버에서 운영에 쓰는 스크립트
├── server/               컨테이너 시작과 초기 설정 스크립트
└── docs/                 증거 자료, 예상 질문과 답변
```

이 중 `app/`, `bin/`, `server/`만 이미지에 복사되어 컨테이너 안에서 쓰인다. `docs/`는 호스트에서만 쓴다.

#### 최상위 파일

| 파일 | 내용 |
|---|---|
| [Dockerfile](Dockerfile) | Ubuntu 22.04에 sshd, ufw, cron 등을 설치하고 앱과 스크립트를 복사한다. 줄마다 주석으로 설명했다 |
| [docker-compose.yml](docker-compose.yml) | 포트, 볼륨, 권한 등 실행 설정. 항목마다 주석으로 설명했다 |
| [.dockerignore](.dockerignore) | `docs/`처럼 이미지에 필요 없는 파일을 빌드에서 제외한다 |
| [.gitignore](.gitignore) | 압축 파일, macOS·편집기 파일을 저장소에서 제외한다 |

#### app/ – 제공 앱

| 파일 | 내용 |
|---|---|
| `agent-app-linux-x86` | 과제에서 제공한 x86-64 리눅스용 실행 파일(약 6.5MB) |

#### bin/ – 운영 스크립트

컨테이너의 `$AGENT_HOME/bin/`에 소유자 `agent-dev`, 그룹 `agent-core`, 권한 750으로 설치된다.

| 파일 | 내용 | 실행 시점 |
|---|---|---|
| [monitor.sh](bin/monitor.sh) | **제출 스크립트.** 프로세스·포트·방화벽을 점검하고 CPU·메모리·디스크 사용률을 기록한다. 로그 회전도 담당한다. 코드에 상세한 주석이 있다 | cron이 매분 |
| [report.sh](bin/report.sh) | 보너스 1. `monitor.log`의 평균·최대·최소와 샘플 수를 출력한다 | 수동, `monitor.sh` 끝부분 |
| [log_retention.sh](bin/log_retention.sh) | 보너스 2. 오래된 로그를 압축해 보관하고 기한이 지나면 삭제한다 | cron이 매일 03:10 |

#### server/ – 컨테이너 시작과 초기 설정

컨테이너 안에서 root로 실행된다.

| 파일 | 내용 |
|---|---|
| [entrypoint.sh](server/entrypoint.sh) | 컨테이너가 시작될 때 처음 실행된다. `setup.sh` → cron → 앱 → sshd 순서로 실행한다 |
| [setup.sh](server/setup.sh) | SSH, 계정·그룹, 디렉토리 권한(ACL), 키 파일, 환경 변수, sudo, 방화벽, cron을 설정한다. 과제의 서버 설정이 모두 여기에 있다 |

#### docs/ – 문서와 증거

| 파일 | 내용 |
|---|---|
| [예상질문_답변.md](docs/예상질문_답변.md) | 과제 목표 6개의 예상 질문과 답변, 시연용 명령 |
| [evidence/](docs/evidence/) | 실제 실행 출력 12개. 명령과 결과가 함께 들어 있다 |

| 증거 파일 | 확인한 내용 |
|---|---|
| [01_ssh.txt](docs/evidence/01_ssh.txt) | 20022 포트, 일반 계정 접속 허용, root 접속 차단 |
| [02_firewall.txt](docs/evidence/02_firewall.txt) | UFW 규칙, 다른 컨테이너에서의 포트별 접속 결과 |
| [03_accounts.txt](docs/evidence/03_accounts.txt) | 계정과 소속 그룹 |
| [04_permissions.txt](docs/evidence/04_permissions.txt) | 권한과 ACL, 계정별 접근 시험 |
| [05_app.txt](docs/evidence/05_app.txt) | 환경 변수, 키 파일, Boot 5단계, 15034 LISTEN |
| [06_monitor.txt](docs/evidence/06_monitor.txt) | 정상 실행, 자원 경고, 방화벽 경고, 포트 이상 |
| [07_cron.txt](docs/evidence/07_cron.txt) | crontab 등록 내용, 로그 자동 증가 |
| [08_rotation.txt](docs/evidence/08_rotation.txt) | 10MB 회전, 10개 유지 |
| [09_report.txt](docs/evidence/09_report.txt) | 통계 계산, 구간 지정 |
| [10_retention.txt](docs/evidence/10_retention.txt) | 7일 압축, 30일 삭제, 예외 처리 |
| [11_app_down.txt](docs/evidence/11_app_down.txt) | 앱 종료 시 `exit 1`과 실패 기록 |
| [12_restart.txt](docs/evidence/12_restart.txt) | 컨테이너 재시작 후 자동 기동 |

#### 컨테이너 안의 주요 경로

프로젝트 폴더와 별개로, 컨테이너가 시작되면 다음 경로가 만들어진다.

| 경로 | 내용 |
|---|---|
| `/opt/agent-src/` | 이미지에 복사된 원본(`app/`, `bin/`, `server/`). 이유는 아래 설명 참고 |
| `/home/agent-admin/agent-app/` | `$AGENT_HOME`. 앱 실행 파일과 아래 세 폴더 |
| `$AGENT_HOME/bin/` | 설치된 운영 스크립트 |
| `$AGENT_HOME/upload_files/` | 세 계정이 함께 쓰는 공유 폴더 |
| `$AGENT_HOME/api_keys/` | 키 파일 `t_secret.key`와 이를 가리키는 링크 `secret.key` |
| `/var/log/agent-app/` | `monitor.log`(관제 기록), `monitor_error.log`(실패 사유), `agent_app.log`(앱 자체 로그) |
| `/var/log/monitor/agent-app/archive/` | 압축해 보관하는 오래된 로그 |

#### 원본을 /opt/agent-src/에 두는 이유

파일은 두 단계로 옮겨진다.

```text
[빌드할 때]  프로젝트의 app/, bin/, server/  →  /opt/agent-src/    (Dockerfile의 COPY)
[시작할 때]  /opt/agent-src/의 app/, bin/    →  $AGENT_HOME/       (setup.sh의 install)
```

`$AGENT_HOME`에 바로 복사하지 않는 이유는 다음과 같다.

1. **빌드할 때는 계정이 없다.** `monitor.sh`는 소유자가 `agent-dev`, 그룹이 `agent-core`여야 하는데, 이 계정과 그룹은 컨테이너가 시작될 때 `setup.sh`가 만든다.
2. **설정을 한곳에 모은다.** 방화벽과 ACL은 어차피 시작할 때 설정해야 하므로, 계정과 권한도 `setup.sh`에 함께 두면 그 파일 하나만 보면 된다.
3. **재시작하면 원래 상태로 돌아온다.** 컨테이너 안에서 스크립트를 잘못 고치거나 지워도 `docker restart agent-server`를 하면 원본에서 다시 설치된다.

`server/`의 스크립트는 설치하지 않고 `/opt/agent-src/server/`에서 바로 실행한다. `/opt`는 리눅스에서 기본 패키지가 아닌, 따로 추가한 소프트웨어를 두는 곳이다. `agent-src`는 agent의 source(원본)라는 뜻으로 붙인 이름이며, 과제가 정한 경로는 아니다.

**주의:** 컨테이너 안에서 고친 스크립트는 재시작하면 원본으로 덮어써진다. 프로젝트의 `bin/`에서 고치고 `docker-compose up -d --build`로 다시 빌드해야 유지된다.

### 실행 준비

저장소를 받으면 앱 바이너리(`app/agent-app-linux-x86`)까지 들어 있어 바로 빌드할 수 있다.

```bash
git clone https://github.com/aha645/B4-1.git
cd B4-1
```

OrbStack을 쓰는데 `docker` 명령을 찾지 못하면, 명령을 찾는 경로 목록(`PATH`) 끝에 OrbStack의 폴더를 추가한다. 현재 터미널에만 적용된다.

```bash
export PATH=$PATH:/Applications/OrbStack.app/Contents/MacOS/xbin
```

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
4. **초기 설정:** 컨테이너가 시작되면 `entrypoint.sh`가 `setup.sh`를 실행해 SSH, 계정, 권한, 방화벽, cron을 설정한다.
5. **서비스 시작:** cron과 앱을 백그라운드로 띄우고, 마지막으로 sshd를 포그라운드로 실행한다. 컨테이너는 주 프로세스가 끝나면 함께 종료되므로 sshd가 컨테이너를 유지하는 역할을 한다.

4단계의 설정은 이미지 빌드가 아니라 컨테이너 시작 시 적용한다. 방화벽 규칙은 실행 중인 컨테이너의 네트워크에 속하고, POSIX ACL은 이미지 레이어에서 보존이 보장되지 않기 때문이다. `setup.sh`는 여러 번 실행해도 결과가 같다.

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
| `docker logs agent-server` | 컨테이너가 화면에 출력한 내용을 보여 준다. 앱의 Boot Sequence와 `Agent READY`를 여기서 확인한다. `-f`를 붙이면 새 출력을 계속 따라간다 |
| `docker restart agent-server` | 같은 컨테이너를 멈췄다 다시 시작한다. `entrypoint.sh`가 다시 실행되므로 앱이 종료됐을 때 복구하는 데 쓴다. 이미지는 다시 빌드하지 않는다 |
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

### 검증

별도 스크립트 없이 명령어로 확인한다. 호스트에서 컨테이너에 root로 들어간 뒤 실행한다.

```bash
docker exec -it agent-server bash
```

| 항목 | 명령 | 정상 결과 |
|---|---|---|
| SSH | `sshd -T \| grep -E '^(port\|permitrootlogin) '` | `port 20022`, `permitrootlogin no` |
| 열린 포트 | `ss -tlnp` | `0.0.0.0:20022`, `0.0.0.0:15034` |
| 방화벽 | `ufw status verbose` | `active`, 20022·15034/tcp만 허용 |
| 계정 | `id agent-admin; id agent-dev; id agent-test` | `agent-test`에만 `agent-core`가 없음 |
| 권한 | `getfacl /var/log/agent-app` | `group:agent-core:rwx`, `other::---` |
| 접근 차단 | `su - agent-test -c 'ls /var/log/agent-app'` | `Permission denied` |
| 환경 변수 | `su - agent-admin -c 'env \| grep ^AGENT_'` | 5개 출력 |
| 관제 | `su - agent-admin -c '$AGENT_HOME/bin/monitor.sh; echo $?'` | 점검 결과, 마지막 줄 `0` |
| 임계값 경고 | `su - agent-admin -c 'CPU_LIMIT=0 $AGENT_HOME/bin/monitor.sh' \| grep WARNING` | `[WARNING] CPU threshold exceeded` |
| 포트 이상 | `su - agent-admin -c 'AGENT_PORT=15999 $AGENT_HOME/bin/monitor.sh; echo $?'` | `[FAIL]`, 마지막 줄 `1` |
| cron | `tail -f /var/log/agent-app/monitor.log` | 매분 한 줄씩 증가(Ctrl+C로 종료) |
| 앱 종료 | `pkill -INT -n -x agent-app-linux` 후 위의 관제 명령 | `[FAIL]`, 마지막 줄 `1` |

앱 종료를 시험했다면 호스트에서 `docker restart agent-server`로 복구한다. 앱의 Boot Sequence는 호스트에서 `docker logs agent-server`로 확인한다.

[docs/evidence/](docs/evidence/)의 증거는 2026-12-12에 이 항목들과 부하, 방화벽 차단, 로그 회전, 보존 정책 시험을 실행해 얻은 출력이다. 당시에는 자동화한 검증 스크립트로 45개 항목을 확인했고 모두 통과했다. 그래서 일부 파일에는 `[PASS]`로 표시된 판정 줄이 있다. 스크립트는 이후 정리했다.

## 2. 과제 문서와 제공 앱의 차이

| 항목 | 과제 문서 | 실제 바이너리 | 처리 |
|---|---|---|---|
| `AGENT_KEY_PATH` | `$AGENT_HOME/api_keys/t_secret.key` (파일) | `$AGENT_HOME/api_keys` (디렉토리) | 시스템 환경 변수는 문서대로 두고, `entrypoint.sh`가 앱을 실행할 때 앱 프로세스에만 디렉토리 값을 전달 |
| 키 파일명 | `t_secret.key` | `secret.key` | 문서대로 `t_secret.key`를 만들고 `secret.key`를 심볼릭 링크로 연결 |
| 프로세스명 | `agent_app.py` | `agent-app-linux-x86` | "또는 제공 앱 파일명" 조항에 따라 실제 파일명을 점검 |

문서의 값을 그대로 넘기면 앱은 다음과 같이 부팅에 실패한다.

```text
[2/5] Verifying Environment Variables     [FAIL]
   >>> Key Path Mismatch. Expected: /home/agent-admin/agent-app/api_keys
```

## 3. 필수 증거 체크리스트

| # | 항목 | 결과 | 증거 |
|---|---|---|---|
| 1 | SSH 20022, root 원격 접속 차단 | 완료 | [01_ssh.txt](docs/evidence/01_ssh.txt) |
| 2 | UFW 활성화, 20022·15034/tcp만 허용 | 완료 | [02_firewall.txt](docs/evidence/02_firewall.txt) |
| 3 | 계정·그룹 생성 | 완료 | [03_accounts.txt](docs/evidence/03_accounts.txt) |
| 4 | 디렉토리 구조·권한·ACL | 완료 | [04_permissions.txt](docs/evidence/04_permissions.txt) |
| 5 | Boot 5단계 [OK], Agent READY | 완료 | [05_app.txt](docs/evidence/05_app.txt) |
| 6 | monitor.sh 실행 결과(경고·실패 포함) | 완료 | [06_monitor.txt](docs/evidence/06_monitor.txt), [11_app_down.txt](docs/evidence/11_app_down.txt) |
| 7 | monitor.log 누적 | 완료 | [07_cron.txt](docs/evidence/07_cron.txt) |
| 8 | crontab 매분 자동 실행 | 완료 | [07_cron.txt](docs/evidence/07_cron.txt) |
| + | 로그 회전 10MB/10개 | 완료 | [08_rotation.txt](docs/evidence/08_rotation.txt) |
| + | 보너스 1, 2 | 완료 | [09_report.txt](docs/evidence/09_report.txt), [10_retention.txt](docs/evidence/10_retention.txt) |

## 4. 수행 내역

### 4.1 SSH

`/etc/ssh/sshd_config.d/00-agent.conf`

```text
Port 20022
PermitRootLogin no
```

- **`Port 20022`:** sshd가 기본 22번 대신 20022번에서 연결을 기다린다.
- **`PermitRootLogin no`:** 비밀번호든 키든 인증 방식과 관계없이 root 로그인을 거부한다.
- **별도 파일로 둔 이유:** Ubuntu의 `sshd_config`는 맨 앞에서 `sshd_config.d/*.conf`를 읽고, 같은 항목은 먼저 읽은 값이 적용된다. 원본을 고치지 않고 바꿀 수 있다.

확인에 쓴 명령:

| 명령 | 뜻 |
|---|---|
| `sshd -t` | 설정 파일의 문법을 검사한다. `setup.sh`가 sshd를 띄우기 전에 실행한다 |
| `sshd -T` | 모든 설정 파일을 합쳐 **실제로 적용되는 값**을 출력한다 |
| `ss -tlnp` | 열린 포트를 본다. `-t` TCP, `-l` 연결 대기(LISTEN), `-n` 포트를 숫자로, `-p` 사용 중인 프로세스(root 권한 필요) |
| `ssh -p 20022 계정@주소 id` | `-p`로 포트를 지정해 접속하고, 셸 대신 `id` 명령만 실행한 뒤 끊는다 |

```text
$ ss -tlnp | grep sshd
LISTEN 0      128          0.0.0.0:20022      0.0.0.0:*    users:(("sshd",pid=6,fd=3))

$ ssh -p 20022 agent-admin@127.0.0.1 id
uid=1000(agent-admin) gid=1002(agent-admin) groups=1002(agent-admin),1000(agent-common),1001(agent-core)

$ ssh -p 20022 root@127.0.0.1 id   (유효한 키를 등록한 상태)
root@127.0.0.1: Permission denied (publickey,password).
```

`0.0.0.0:20022`는 모든 네트워크 인터페이스에서 연결을 받는다는 뜻이다.

root에 **유효한 키를 등록해도** 거부되므로, 인증 실패가 아니라 정책으로 차단된 것이다. 시험용 키는 검증 후 삭제했다. 세 계정에는 비밀번호를 설정하지 않았다. SSH로 직접 접속하려면 `~/.ssh/authorized_keys`에 공개키를 등록해야 한다.

**왜 기본 보안인가:** 22번을 노리는 자동 스캔을 줄이고, 이름이 알려진 최고 권한 계정을 공격 대상에서 뺀다. 포트 변경 자체는 노출을 줄일 뿐이므로 root 차단과 방화벽을 함께 써야 한다. 개인 계정으로 접속하게 되어 누가 작업했는지도 남는다.

### 4.2 방화벽(UFW)

```bash
ufw default deny incoming
ufw default allow outgoing
ufw allow 20022/tcp
ufw allow 15034/tcp
ufw --force enable
```

| 명령 | 뜻 |
|---|---|
| `ufw default deny incoming` | 규칙에 없는, 밖에서 들어오는 연결을 모두 차단한다 |
| `ufw default allow outgoing` | 서버에서 밖으로 나가는 연결은 허용한다(패키지 설치, 외부 API 호출 등) |
| `ufw allow 20022/tcp` | SSH 포트를 연다. `/tcp`를 빼면 UDP까지 열린다 |
| `ufw allow 15034/tcp` | 앱 포트를 연다 |
| `ufw --force enable` | 방화벽을 켠다. `--force`는 "SSH 연결이 끊길 수 있다"는 확인 질문을 건너뛰어 스크립트에서 멈추지 않게 한다 |

허용 규칙을 **먼저** 넣고 마지막에 켠다. 원격 서버에서 순서가 바뀌면 SSH 접속이 막힐 수 있다.

`ufw status verbose`는 활성화 여부, 기본 정책, 허용 규칙을 보여 준다. `verbose`가 없으면 기본 정책(`Default:` 줄)은 나오지 않는다.

```text
Status: active
Default: deny (incoming), allow (outgoing), deny (routed)
20022/tcp                  ALLOW IN    Anywhere                   # SSH
15034/tcp                  ALLOW IN    Anywhere                   # APP
20022/tcp (v6)             ALLOW IN    Anywhere (v6)              # SSH
15034/tcp (v6)             ALLOW IN    Anywhere (v6)              # APP
```

`(v6)`가 붙은 두 줄은 같은 규칙의 IPv6용이며, 별도의 포트를 연 것이 아니다.

8080에 실제 서비스를 띄워 두고 다른 컨테이너에서 접속을 시도했다.

```text
[PASS] 20022/tcp open
[PASS] 15034/tcp open
[PASS] 8080/tcp blocked
```

UFW가 동작하려면 `NET_ADMIN` 권한이 필요해 compose에 이것만 추가했다(`privileged`는 쓰지 않음). 호스트 쪽 포트는 `127.0.0.1`에만 공개한다.

UFW의 기본 규칙(`/etc/ufw/before.rules`)에는 로컬 네트워크 탐색용 UDP 멀티캐스트(5353, 1900) 허용도 들어 있다. 직접 연 포트가 아니며, TCP로 허용된 포트는 위의 두 개뿐이다.

### 4.3 계정·그룹·권한

#### 계정과 그룹

`setup.sh`가 실행하는 명령이다.

```bash
groupadd -f agent-common
groupadd -f agent-core
useradd -m -s /bin/bash agent-admin        # agent-dev, agent-test 도 같은 방식
usermod -aG agent-common,agent-core agent-admin
usermod -aG agent-common,agent-core agent-dev
usermod -aG agent-common            agent-test
```

| 명령 | 뜻 |
|---|---|
| `groupadd -f` | 그룹을 만든다. `-f`는 이미 있어도 오류로 처리하지 않아 다시 실행할 수 있다 |
| `useradd -m -s /bin/bash` | 계정을 만든다. `-m`은 홈 디렉토리 생성, `-s`는 로그인 셸 지정 |
| `usermod -aG` | 보조 그룹에 추가한다. `-G`는 그룹 목록, `-a`는 기존 그룹 유지. **`-a`를 빼면 목록에 없는 보조 그룹에서 빠진다** |

`id 계정명`으로 계정 번호(uid)와 속한 그룹을 확인한다.

```text
uid=1000(agent-admin) ... 1000(agent-common),1001(agent-core)
uid=1001(agent-dev)   ... 1000(agent-common),1001(agent-core)
uid=1002(agent-test)  ... 1000(agent-common)
```

| 경로 | 소유자:그룹 | 권한 | 접근 |
|---|---|---|---|
| `$AGENT_HOME` | agent-admin:agent-common | 750 | 공통 그룹 조회 |
| `upload_files` | agent-admin:agent-common | 2770 + ACL | admin, dev, test R/W |
| `api_keys` | agent-admin:agent-core | 2770 + ACL | admin, dev만 R/W |
| `/var/log/agent-app` | agent-admin:agent-core | 2770 + ACL | admin, dev만 R/W |
| `bin/monitor.sh` | agent-dev:agent-core | 750 | admin, dev 실행 |

권한 숫자는 소유자, 그룹, 그 외 순서이며 읽기 4, 쓰기 2, 실행 1을 더한 값이다. `750`은 소유자 7(rwx), 그룹 5(r-x), 그 외 0(접근 불가)이다. `2770`의 맨 앞 2는 setgid다. 디렉토리에서 실행 권한(x)은 "안으로 들어갈 수 있음"을 뜻한다.

`upload_files`를 예로 들면 다음과 같이 설정한다.

```bash
install -d -o agent-admin -g agent-common -m 2770 "$AGENT_HOME/upload_files"
setfacl    -m "u::rwx,g::rwx,g:agent-common:rwx,m::rwx,o::---" "$AGENT_HOME/upload_files"
setfacl -d -m "u::rwx,g::rwx,g:agent-common:rwx,m::rwx,o::---" "$AGENT_HOME/upload_files"
```

| 부분 | 뜻 |
|---|---|
| `install -d` | 디렉토리를 만들면서 소유자(`-o`), 그룹(`-g`), 권한(`-m`)을 한 번에 지정한다. `mkdir`, `chown`, `chmod`를 합친 것과 같다 |
| `setfacl -m` | ACL 항목을 추가하거나 수정한다 |
| `setfacl -d -m` | default ACL을 설정한다. 디렉토리 자체가 아니라 **앞으로 그 안에 생길 파일**에 적용된다 |
| `u::` / `g::` / `o::` | 소유자 / 소유 그룹 / 그 외 사용자의 권한 |
| `g:agent-common:rwx` | 이름을 지정한 그룹의 권한 |
| `m::rwx` | mask. 그룹과 지정 사용자에게 허용되는 권한의 상한 |

`ls -l`의 권한 끝에 `+`가 있으면 ACL이 설정된 것이고, 내용은 `getfacl 경로`로 본다.

- **setgid + default ACL:** 새 파일이 디렉토리의 그룹을 물려받고, 만든 사람의 umask와 무관하게 그룹 R/W가 된다. 이것이 없으면 dev가 만든 파일을 test가 수정하지 못하는 일이 생긴다.
- **`/home/agent-admin`:** 750이라 다른 계정이 들어갈 수 없으므로 `agent-common`에 통과 권한(`--x`)만 ACL로 주었다. 홈의 파일 목록은 볼 수 없다.

계정별로 직접 접근해 본 결과 15개 항목이 모두 기대와 같았다([04_permissions.txt](docs/evidence/04_permissions.txt)).

```text
[PASS] agent-dev 가 만든 파일을 agent-test 가 수정
[PASS] agent-test: /home/agent-admin/agent-app/api_keys 조회 차단
[PASS] agent-test: /var/log/agent-app 쓰기 차단
[PASS] agent-test: 키 파일 읽기 차단
```

**왜 분리하는가:** 업로드 파일은 협업을 위해 모두가 써야 하지만, API 키와 운영 로그는 유출·변조되면 피해가 크다. QA 계정이 탈취되어도 키까지 이어지지 않도록 필요한 사람에게만 권한을 준다.

### 4.4 환경 변수와 앱 실행

`/etc/profile.d/agent-app.sh`에 등록하여 모든 로그인 셸에 적용한다. 이 폴더의 `.sh` 파일은 로그인할 때 자동으로 읽힌다. 파일에는 `export 이름=값` 형태로 적었고, `export`가 있어야 셸에서 실행한 프로그램에도 값이 전달된다. 확인은 `env | grep ^AGENT_`로 한다. `env`는 환경 변수 전체를 출력하고, `grep ^AGENT_`는 그중 `AGENT_`로 시작하는 줄만 남긴다.

```text
AGENT_HOME=/home/agent-admin/agent-app
AGENT_PORT=15034
AGENT_UPLOAD_DIR=/home/agent-admin/agent-app/upload_files
AGENT_KEY_PATH=/home/agent-admin/agent-app/api_keys/t_secret.key
AGENT_LOG_DIR=/var/log/agent-app
```

| 변수 | 용도 |
|---|---|
| `AGENT_HOME` | 앱의 기준 경로. 다른 경로가 여기서 갈라진다 |
| `AGENT_PORT` | 앱이 연결을 기다리는 포트. `monitor.sh`도 이 값으로 점검한다 |
| `AGENT_UPLOAD_DIR` | 업로드 파일 위치 |
| `AGENT_KEY_PATH` | 키 파일 위치(앱에 넘기는 값은 2절 참고) |
| `AGENT_LOG_DIR` | 앱과 `monitor.sh`의 로그 위치 |

앱은 컨테이너가 시작될 때 다음 명령으로 실행된다.

```bash
runuser -l agent-admin -c '
    cd "$AGENT_HOME" &&
    exec env --default-signal=INT,QUIT AGENT_KEY_PATH="$AGENT_HOME/api_keys" "$AGENT_HOME/agent-app-linux-x86"
' &
```

| 부분 | 뜻 |
|---|---|
| `runuser -l agent-admin` | root가 비밀번호 없이 `agent-admin`으로 바꿔 실행한다. `-l`은 로그인 셸로 실행해 위 환경 변수를 적용한다 |
| `-c '...'` | 실행할 명령. 작은따옴표로 감싸 `$AGENT_HOME`이 root가 아닌 `agent-admin`의 셸에서 해석되게 한다 |
| `cd ... &&` | 앱 폴더로 이동하고, 성공했을 때만 다음을 실행한다 |
| `exec` | 셸을 앱 프로세스로 바꾼다. 셸이 중간에 남지 않아 종료 신호가 앱에 바로 전달된다 |
| `env --default-signal=INT,QUIT` | 종료 신호(SIGINT, SIGQUIT) 처리를 기본값으로 되돌린다(6절 참고) |
| `AGENT_KEY_PATH=...` | 이 앱 프로세스에만 키 디렉토리 경로를 넘긴다(2절 참고) |
| `&` | 백그라운드로 실행해 다음 단계(sshd 시작)로 넘어간다 |

앱을 root로 실행하면 앱 자체가 거부하므로, 일반 계정으로 바꾸는 `runuser`가 꼭 필요하다.

```text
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

$ ss -tlnp | grep 15034
LISTEN 1      1            0.0.0.0:15034      0.0.0.0:*
```

root로 실행하면 1단계에서 거부되는 것도 확인했다.

**왜 환경 변수로 고정하는가:** 경로와 포트를 코드 밖에 두면 같은 프로그램을 환경마다 수정 없이 쓸 수 있고, 실행하는 사람이나 위치에 따라 동작이 달라지지 않는다. 로그인 셸의 `env | grep ^AGENT_`와 앱의 Boot 2단계로 검증한다. cron은 로그인 셸이 아니어서 이 파일을 읽지 않으므로 crontab에 값을 따로 적었다.

### 4.5 monitor.sh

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

CPU를 두 번 읽는 이유는 `/proc/stat`이 부팅 이후의 누적값이기 때문이다. 1초 사이에 늘어난 양을 비교해야 현재 사용률이 나온다. 메모리는 필요하면 바로 비울 수 있는 캐시를 사용량에서 빼기 위해 `MemAvailable`을 기준으로 계산한다.

정상 실행:

```text
====== SYSTEM MONITOR RESULT ======

[HEALTH CHECK]
Checking process 'agent-app-linux-x86'... [OK] (PID: 271)
Checking port 15034... [OK]
Checking firewall... [OK] (active)

[RESOURCE MONITORING]
CPU Usage : 2.6%
MEM Usage : 4.4%
DISK Used : 1%
```

실제 부하(`yes` 3개와 메모리 2GB 점유)를 준 상태:

```text
[WARNING] CPU threshold exceeded (50.6% > 20%)
[WARNING] MEM threshold exceeded (17.5% > 10%)
```

앱을 SIGINT(Ctrl+C와 같은 신호)로 종료한 상태:

```text
Checking process 'agent-app-linux-x86'... [FAIL]
[2026-12-12 20:06:50] [ERROR] process 'agent-app-linux-x86' is not running
exit=1
```

- 방화벽 조회에는 root 권한이 필요하다. sudoers에서 `agent-core`에 `/usr/sbin/ufw status` **한 명령만** 허용했고, `ufw disable`은 거부되는 것을 확인했다.
- DISK 경고는 디스크를 실제로 80%까지 채우지 않고, 임계값을 0으로 낮춰 분기만 확인했다.
- 컨테이너의 `/proc`은 Docker VM 전체를 보여 주므로 CPU·메모리 값은 컨테이너가 아닌 **VM 전체** 기준이다.

### 4.6 로그 기록과 회전

```text
[2026-12-12 20:06:02] PID:271 CPU:2.0% MEM:4.5% DISK_USED:1%
```

기록 시각, 앱의 프로세스 번호, CPU·메모리·루트 디스크 사용률 순서다. `>>`로 파일 끝에 덧붙이며, `>`를 쓰면 이전 기록이 지워진다.

한 줄을 더하면 10MB를 넘는 경우 `monitor.<날짜-시각>.log`로 넘기고, 현재 파일을 포함해 10개만 남긴다. 10MB 경계에서의 회전과, 한도를 낮춰 13회 실행했을 때 10개가 유지되는 것을 확인했다. cron과 수동 실행이 겹치면 회전과 기록이 엉킬 수 있어, `flock`으로 잠가 한 번에 하나만 기록한다(최대 10초 대기).

**왜 남기는가:** 장애 시점의 프로세스·자원 상태를 나중에 되짚을 수 있다. PID가 바뀌면 재시작, 기록이 비면 중단, 수치가 계속 오르면 누수를 의심할 수 있다. 다만 제한이 없으면 로그가 디스크를 채워 또 다른 장애가 되므로 압축·삭제 정책이 필요하다.

### 4.7 cron

```text
* * * * * /home/agent-admin/agent-app/bin/monitor.sh >/dev/null 2>>/var/log/agent-app/monitor_error.log
10 3 * * * /home/agent-admin/agent-app/bin/log_retention.sh >/dev/null 2>>/var/log/agent-app/monitor_error.log
```

앞의 다섯 칸은 순서대로 **분, 시, 일, 월, 요일**이고 `*`는 "매번"이다.

| 부분 | 뜻 |
|---|---|
| `* * * * *` | 매분 실행 |
| `10 3 * * *` | 매일 03시 10분 실행 |
| `>/dev/null` | 화면 출력(stdout)을 버린다. 지표는 이미 `monitor.log`에 있다 |
| `2>>...monitor_error.log` | 오류 출력(stderr, 2번)만 파일 끝에 덧붙인다 |

cron은 로그인 셸이 아니어서 `/etc/profile.d/`를 읽지 않으므로, crontab 위쪽에 `AGENT_HOME` 등을 따로 적었다. 등록 내용은 `crontab -l -u agent-admin`으로 본다. `-l`은 목록 출력, `-u`는 대상 계정 지정(root만 가능)이다. 직접 고칠 때는 `crontab -e`를 쓰지만, 컨테이너를 다시 시작하면 `setup.sh`의 내용으로 덮어써지므로 `server/setup.sh`를 고쳐야 한다.

수동 실행 없이 130초를 기다린 결과 276줄에서 278줄로 늘었다. 아래에서 20:05와 20:06이 cron이 기록한 줄이다.

```text
[2026-12-12 20:04:15] PID:271 CPU:2.6% MEM:4.8% DISK_USED:1%
[2026-12-12 20:05:02] PID:271 CPU:1.9% MEM:4.7% DISK_USED:1%
[2026-12-12 20:06:02] PID:271 CPU:2.0% MEM:4.5% DISK_USED:1%
```

앱이 죽어 있으면 지표 대신 `monitor_error.log`에 사유가 남는다.

```text
[2026-12-12 20:07:01] [ERROR] process 'agent-app-linux-x86' is not running
```

## 5. 보너스

**report.sh** – CPU·메모리·디스크의 평균/최대/최소와 샘플 수를 출력한다. 형식이 깨진 줄은 제외하고 경고한다.

```bash
report.sh                                              # 회전된 로그까지 전체
report.sh -s '2026-12-12 15:50' -e '2026-12-12 16:00'  # 구간 지정
```

| 옵션 | 뜻 |
|---|---|
| `-s` | 시작 시각(start). 날짜만 쓰면 그날 00:00:00부터 |
| `-e` | 종료 시각(end). 날짜만 쓰면 그날 23:59:59까지 |
| `-f` | 분석할 파일 지정. 없으면 회전된 `monitor.<날짜-시각>.log`까지 함께 분석 |
| `-h` | 사용법 출력 |

시각에는 공백이 있으므로 따옴표로 감싸야 한다.

**log_retention.sh** – 7일 이상 지난 `*.log`를 압축해 `/var/log/monitor/agent-app/archive/`로 옮기고, 보관한 지 30일 이상 지난 `*.gz`를 삭제한다.

| 명령 | 뜻 |
|---|---|
| `find ... -name '*.log' -mtime +6` | 마지막 수정 후 만 7일 이상 지난 로그를 찾는다. `find`는 하루 미만을 버리고 "6보다 큰" 값을 찾으므로 7일은 `+6`, 30일은 `+29`다 |
| `-maxdepth 1` | 하위 폴더는 찾지 않는다 |
| `fuser -s 파일` | 파일을 열고 있는 프로세스가 있는지 확인한다. `-s`는 출력 없이 종료 코드만 돌려준다 |
| `gzip -c 파일 > 결과.gz` | 압축한다. `-c`는 원본을 두고 결과만 출력하므로, 압축에 성공한 뒤에 원본을 지울 수 있다 |

- 8일/6일 로그와 31일/29일 아카이브로 경계를 확인했다.
- 프로세스가 열고 있는 로그는 건너뛴다. 지우면 이후 기록이 유실되기 때문이다.
- 디렉토리 없음·권한 부족은 경고 후 종료 코드 1, 대상 0개는 정상 종료한다.

## 6. 문제 해결 기록

| 증상 | 원인 | 조치 |
|---|---|---|
| 문서대로 설정해도 앱 부팅 실패 | 바이너리가 요구하는 키 경로·파일명이 다름 | 2절 참고 |
| 앱에 SIGINT를 보내도 종료되지 않음 | 셸이 백그라운드(`&`) 작업에 SIGINT 무시를 상속시킴(`/proc/PID/status`의 `SigIgn`으로 확인) | `env --default-signal=INT,QUIT`로 실행 |

`env --default-signal=INT,QUIT 명령`은 지정한 신호의 처리 방식을 기본값으로 되돌린 뒤 명령을 실행한다. SIGINT는 터미널에서 Ctrl+C를 누를 때 보내지는 신호다.

## 7. 알려진 한계

- 앱이 직접 쓰는 `agent_app.log`는 10MB 회전 대상이 아니다(과제 요구는 `monitor.log`). 앱 실행 중에는 계속 커지며 하루 약 4MB로 추정된다.
- 컨테이너를 지워도 로그는 Docker 볼륨에 남는다. 로그까지 지우려면 `docker-compose down -v`를 쓴다.
- 앱이 죽어도 자동으로 다시 띄우지 않는다. monitor.sh의 역할은 감지와 기록까지이며, 복구하려면 `docker restart agent-server`를 실행한다.
