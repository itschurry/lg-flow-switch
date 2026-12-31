#!/usr/bin/env bash
# 컨테이너 안에서 윈도우 설치 파일을 만듭니다. 직접 실행하지 말고 scripts/build-windows.sh를 써 주세요.
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(git describe --tags --abbrev=0 --match 'v[0-9]*' 2>/dev/null || echo v0.0.0)
version=${version#v}
stage=$(mktemp -d)
mkdir -p dist
# 윈도우에 없는 함수를 쓰면 경고가 나오므로, 경고에서 멈춥니다.
mcs -warnaserror+ -target:winexe -platform:x64 -sdk:4.5 -optimize+ \
  -r:System.Windows.Forms.dll -out:"$stage/LgSwitch.exe" windows/LgSwitch.cs
makensis -V2 -INPUTCHARSET UTF8 "-DVERSION=$version" "-DSTAGE=$stage" "-DOUTPUT=$PWD/dist/LG-Flow-Switch-Setup-x64.exe" windows/setup.nsi
