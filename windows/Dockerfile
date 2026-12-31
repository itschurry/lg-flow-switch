# 윈도우 설치 파일을 만드는 환경입니다. scripts/build-windows.sh가 씁니다.
# mono-devel에 윈도우용 참조 파일이 들어 있어 빼면 안 됩니다.
FROM debian:trixie-slim
RUN apt-get update \
  && apt-get install -y --no-install-recommends git nsis mono-mcs mono-devel \
  && rm -rf /var/lib/apt/lists/* \
  && git config --system safe.directory '*'
