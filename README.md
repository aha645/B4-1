# B4-1 리눅스 서버 운영 환경 구축과 관제 자동화

제공 앱 `agent-app-linux-x86`을 Docker 컨테이너(Ubuntu 22.04)에서 실행하고, SSH·방화벽·계정 권한을 설정한 뒤 시스템 상태를 매분 점검해 로그로 남기는 프로젝트입니다.

## 제출물

| 제출물 | 위치 |
|---|---|
| 요구사항 수행 내역서 | [docs/요구사항_수행내역서.md](docs/요구사항_수행내역서.md) |
| 관제 스크립트 | [bin/monitor.sh](bin/monitor.sh) |
| 보너스 1: 요약 리포트 | [bin/report.sh](bin/report.sh) |
| 보너스 2: 로그 보존 정책 | [bin/log_retention.sh](bin/log_retention.sh) |
| 증거 자료(실제 실행 출력) | [docs/evidence/](docs/evidence/) |

## 실행 방법

Docker가 필요합니다. 제공 앱이 x86-64용이라 이미지도 `linux/amd64`로 고정했습니다.

```bash
# OrbStack을 쓰는데 docker 명령을 찾지 못할 때만
export PATH=$PATH:/Applications/OrbStack.app/Contents/MacOS/xbin

docker-compose up -d --build    # 빌드 및 실행
docker logs agent-server        # "Agent READY" 확인
```

앱 바이너리는 저장소에 포함하지 않습니다(`.gitignore`). 저장소를 새로 받았다면 빌드 전에 과제에서 제공한 `agent-app.zip`을 풀어 `app/agent-app-linux-x86`에 넣습니다.

```bash
cp <압축을 푼 폴더>/agent-app-linux-x86 app/
```

### 자주 쓰는 명령

```bash
# 컨테이너에 agent-admin으로 들어가기
docker exec -it agent-server su - agent-admin

# 아래는 컨테이너 안에서 실행
$AGENT_HOME/bin/monitor.sh                  # 지금 상태 점검
tail -f $AGENT_LOG_DIR/monitor.log          # 매분 쌓이는 로그 보기
$AGENT_HOME/bin/report.sh                   # 전체 통계
$AGENT_HOME/bin/report.sh -s '2026-12-12 15:50' -e '2026-12-12 16:00'   # 구간 통계
```

```bash
# 호스트에서 실행
docker restart agent-server     # 재시작(앱이 종료됐을 때 복구)
docker-compose down             # 종료, 로그는 유지
docker-compose down -v          # 종료, 로그까지 삭제
```

## 구성

| 항목 | 설정 |
|---|---|
| SSH | 20022 포트, root 원격 로그인 차단 |
| 방화벽(UFW) | 인바운드는 20022/tcp, 15034/tcp만 허용 |
| 공유 디렉토리 | `upload_files`: admin, dev, test가 읽기/쓰기 |
| 보안 디렉토리 | `api_keys`, `/var/log/agent-app`: admin, dev만 읽기/쓰기 |
| 관제 | `agent-admin`의 cron이 `monitor.sh`를 매분 실행 |
| 로그 회전 | 파일당 10MB, 최대 10개 |
| 로그 보존 | 7일 지나면 압축해 아카이브로 이동, 보관 30일이 지나면 삭제(매일 03:10) |

SSH와 앱 포트는 호스트의 `127.0.0.1`에만 공개됩니다. 계정에는 비밀번호가 없으므로, SSH로 접속하려면 해당 계정의 `~/.ssh/authorized_keys`에 공개키를 등록해야 합니다.

### monitor.sh 동작

| 점검 대상 | 이상 시 |
|---|---|
| 앱 프로세스, 15034 포트 | 사유를 stderr로 출력하고 `exit 1` |
| 방화벽 비활성 | `[WARNING]` 출력 후 계속 |
| CPU 20%, 메모리 10%, 디스크 80% 초과 | `[WARNING]` 출력 후 계속 |

```text
[2026-12-12 15:55:02] PID:272 CPU:2.4% MEM:5.0% DISK_USED:1%
```

cron 실행 중 발생한 실패 사유는 `/var/log/agent-app/monitor_error.log`에 남습니다.

## 폴더 구조

```text
.
├── Dockerfile, docker-compose.yml
├── app/                  제공 앱
├── bin/                  컨테이너의 $AGENT_HOME/bin에 설치되는 스크립트
│   ├── monitor.sh        상태 점검과 로그 기록
│   ├── report.sh         통계 리포트
│   ├── log_retention.sh  압축, 아카이브, 삭제
│   └── start_app.sh      앱 실행
├── server/
│   ├── entrypoint.sh     컨테이너 시작점
│   └── setup.sh          SSH, 계정, 권한, 환경 변수, 방화벽, cron 설정
├── tests/                검증 스크립트
└── docs/                 수행 내역서와 증거 자료
```

## 검증

```bash
tests/verify.sh    # 약 5분
```

SSH 접속, 포트 차단, 계정별 접근 권한, 경고·실패 처리, cron 자동 실행, 로그 회전과 보존을 실제로 동작시켜 확인합니다. 2026-12-12 실행에서 45개 항목이 모두 통과했습니다.

실행 중에는 방화벽과 앱이 잠시 중지되고 마지막에 컨테이너가 재시작됩니다. `docs/evidence/`의 파일은 새 결과로 덮어써집니다.

## 과제 문서와 제공 앱의 차이

과제 문서는 `AGENT_KEY_PATH`를 `api_keys/t_secret.key` 파일로 지정하지만, 제공 앱은 `api_keys` **디렉토리**와 `secret.key`라는 파일명을 요구합니다. 문서의 값을 그대로 넘기면 부팅에 실패합니다.

환경 변수와 키 파일은 문서대로 만들고, 다음 두 가지로 차이를 맞췄습니다.

- `start_app.sh`가 앱 프로세스에만 디렉토리 경로를 전달합니다.
- `secret.key`를 `t_secret.key`의 심볼릭 링크로 만듭니다.

## 알려진 한계

- CPU와 메모리 값은 컨테이너가 아니라 Docker가 동작하는 VM 전체 기준입니다.
- 앱이 종료되면 감지와 기록만 하고 자동으로 재시작하지는 않습니다.
- 앱이 직접 쓰는 `agent_app.log`에는 10MB 회전이 적용되지 않습니다.
