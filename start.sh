#!/usr/bin/env bash
#
# Run the container: downloads the OpenBMC image (cached in ./images on the host)
# and boots it under qemu-system-aarch64.
#
# Usage:
#   ./start.sh                 # default romulus board
#   OBMC_MACHINE=witherspoon ./start.sh
#
# Once booted, from another terminal:
#   ssh -p 2222 root@localhost          # password: 0penBmc
#   curl -k https://localhost:2443/     # Redfish/web
#
set -euo pipefail

IMAGE_TAG="${IMAGE_TAG:-openbmc-qemu:6.2}"
OBMC_MACHINE="${OBMC_MACHINE:-romulus}"

cd "$(dirname "$0")"
mkdir -p images

exec docker run --rm -it \
    --name openbmc-qemu \
    -e OBMC_MACHINE="${OBMC_MACHINE}" \
    -v "$(pwd)/images:/images" \
    -p 2222:2222 \
    -p 2443:2443 \
    -p 2080:2080 \
    -p 623:623/udp \
    "${IMAGE_TAG}"
