FROM debian:12
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates git wget gnupg python3 python3-jsonschema python3-venv python3-pip \
      bzip2 xz-utils tar make patch diffutils ccache sudo \
 && rm -rf /var/lib/apt/lists/*
RUN useradd -m -u 1000 -s /bin/bash build \
 && echo 'build ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/build
USER build
WORKDIR /build
