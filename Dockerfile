FROM --platform=linux/amd64 debian:bookworm

RUN apt-get update && apt-get install -y --no-install-recommends \
		live-build \
		parted \
		dosfstools \
		e2fsprogs \
		ca-certificates \
	&& rm -rf /var/lib/apt/lists/*

WORKDIR /build
