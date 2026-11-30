FROM debian:12
ENV DEBIAN_FRONTEND=noninteractive

# Mozilla's ESR 153 bootstrap only installs basic tools on Linux (GTK dev
# packages are a no-op there), so the build dependencies are explicit here.
RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates git wget gnupg curl \
      python3 python3-jsonschema python3-venv python3-pip python3-dev \
      bzip2 xz-utils tar make patch diffutils ccache sudo unzip zip \
      build-essential autoconf automake pkg-config \
      nodejs npm nasm yasm \
      libasound2-dev libgtk-3-dev libpulse-dev libxt-dev libx11-xcb-dev \
      libxrandr-dev libxcomposite-dev libxdamage-dev libxfixes-dev \
      libxrender-dev libxext-dev libxcb1-dev libxcb-shm0-dev \
      libglib2.0-dev libpango1.0-dev libfreetype-dev libfontconfig-dev \
      libgdk-pixbuf-2.0-dev libdbus-1-dev libdbus-glib-1-dev libffi-dev \
 && rm -rf /var/lib/apt/lists/*

# Clang 20 from apt.llvm.org: bookworm's clang-14 is below Mozilla's floor.
RUN wget -qO- https://apt.llvm.org/llvm-snapshot.gpg.key | gpg --dearmor > /usr/share/keyrings/llvm.gpg \
 && echo "deb [signed-by=/usr/share/keyrings/llvm.gpg] http://apt.llvm.org/bookworm/ llvm-toolchain-bookworm-20 main" \
      > /etc/apt/sources.list.d/llvm.list \
 && apt-get update \
 && apt-get install -y --no-install-recommends clang-20 lld-20 llvm-20 libclang-20-dev \
 && rm -rf /var/lib/apt/lists/* \
 && for t in clang clang++ llvm-ar llvm-nm llvm-objcopy llvm-strip llvm-ranlib lld ld.lld; do \
      [ -e "/usr/bin/$t-20" ] && ln -sf "/usr/bin/$t-20" "/usr/local/bin/$t"; \
    done

RUN useradd -m -u 1000 -s /bin/bash build \
 && echo 'build ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/build
USER build
WORKDIR /build
