#!/bin/sh
set -e

cd "$(dirname "$0")"

docker build --platform linux/amd64 -t fenestra-webkiosk-builder .
docker run --rm -it --privileged --platform linux/amd64 \
	-v "$PWD":/src \
	fenestra-webkiosk-builder \
	sh -c '
		set -e
		mkdir -p /build
		cp -a /src/. /build/
		cd /build
		./build.sh
		cp -f live-image-amd64.hybrid.iso /src/
		cp -f build.log /src/ 2>/dev/null || true
	'
