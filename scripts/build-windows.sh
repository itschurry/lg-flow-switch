#!/usr/bin/env bash
# 맥의 도커에서 윈도우 설치 파일을 만들어 dist/에 저장합니다.
# 사용법: ./scripts/build-windows.sh
set -euo pipefail
cd "$(dirname "$0")/.."
# colima를 껐다 켜면 도커의 기본 연결이 바뀔 수 있어 직접 지정합니다.
export DOCKER_CONTEXT=colima
docker info >/dev/null || { echo "오류: 도커를 먼저 켜 주세요. (colima start)" >&2; exit 1; }

docker build --quiet --tag lg-flow-switch-windows windows >/dev/null
docker run --rm -v "$PWD:/work" lg-flow-switch-windows bash /work/windows/build.sh
ls -lh dist/*.exe
