#!/usr/bin/env bash
#
# Build the QEMU-6.2 + OpenBMC Docker image.
#
set -euo pipefail

IMAGE_TAG="${IMAGE_TAG:-openbmc-qemu:6.2}"

cd "$(dirname "$0")"

echo "[build] Building ${IMAGE_TAG} (this compiles QEMU 6.2 from source — give it a few minutes)..."
docker build -t "${IMAGE_TAG}" .

echo "[build] Done. Image:"
docker images "${IMAGE_TAG}"
