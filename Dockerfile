# syntax=docker/dockerfile:1
#
# Minimal image that builds QEMU 6.2.0 from source and runs an OpenBMC machine.
#
# Multi-stage build:
#   1) builder  -> compiles QEMU 6.2.0 (aarch64 target only) and installs to /opt/qemu
#   2) runtime  -> tiny image with ONLY the shared libs QEMU needs at run time
#
# The final image carries just the qemu-system-aarch64 binary + its data files,
# not the toolchain or source tree, so it stays small.

###############################################################################
# Stage 1: builder
###############################################################################
FROM debian:bullseye-slim AS builder

ARG QEMU_VERSION=v6.2.0
ARG QEMU_REPO=https://github.com/qemu/qemu.git
# Only build the target we actually need. aarch64-softmmu is a SUPERSET of the
# 32-bit arm target, so it can emulate the ASPEED BMC boards (romulus, etc.)
# that OpenBMC uses, via `qemu-system-aarch64`.
ARG QEMU_TARGETS=aarch64-softmmu

ENV DEBIAN_FRONTEND=noninteractive

# Build-time dependencies only.
RUN apt-get update && apt-get install -y --no-install-recommends \
        ca-certificates \
        git \
        build-essential \
        ninja-build \
        pkg-config \
        python3 \
        python3-venv \
        flex \
        bison \
        libglib2.0-dev \
        libpixman-1-dev \
        libfdt-dev \
        zlib1g-dev \
        libslirp-dev \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /src

# Shallow clone of the exact 6.2.0 tag to keep the build context small/fast.
RUN git clone --depth 1 --branch "${QEMU_VERSION}" "${QEMU_REPO}" qemu

WORKDIR /src/qemu

# Configure a stripped-down build: no GUI, no docs, no extra tools.
# Networking (slirp) is kept so `-net user`/hostfwd works for SSH/HTTPS.
RUN ./configure \
        --prefix=/opt/qemu \
        --target-list="${QEMU_TARGETS}" \
        --enable-slirp \
        --disable-docs \
        --disable-gtk \
        --disable-sdl \
        --disable-vnc \
        --disable-vte \
        --disable-curses \
        --disable-guest-agent \
        --disable-tools \
        --disable-werror \
    && make -j"$(nproc)" \
    && make install \
    && strip /opt/qemu/bin/qemu-system-aarch64 || true

###############################################################################
# Stage 2: runtime (minimal)
###############################################################################
FROM debian:bullseye-slim AS runtime

ENV DEBIAN_FRONTEND=noninteractive

# Only the shared libraries QEMU links against at run time, plus wget to pull
# the OpenBMC image. --no-install-recommends keeps the layer lean.
RUN apt-get update && apt-get install -y --no-install-recommends \
        libglib2.0-0 \
        libpixman-1-0 \
        libfdt1 \
        zlib1g \
        libslirp0 \
        ca-certificates \
        wget \
    && rm -rf /var/lib/apt/lists/*

# Copy the compiled QEMU from the builder stage.
COPY --from=builder /opt/qemu /opt/qemu
ENV PATH="/opt/qemu/bin:${PATH}"

# Helper scripts.
COPY scripts/download-image.sh /usr/local/bin/download-image
COPY scripts/run-qemu.sh       /usr/local/bin/run-qemu
RUN chmod +x /usr/local/bin/download-image /usr/local/bin/run-qemu

# OpenBMC flash image lives here. Mount a host volume to persist it.
VOLUME ["/images"]
WORKDIR /images

# Forwarded guest ports: 22->2222 (ssh), 443->2443 (https), 80->2080 (http).
EXPOSE 2222 2443 2080

# Default: download the image if missing, then boot QEMU.
ENTRYPOINT ["/usr/local/bin/run-qemu"]
