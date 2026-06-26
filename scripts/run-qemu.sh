#!/usr/bin/env bash
#
# Boot an OpenBMC flash image under qemu-system-aarch64.
#
# Downloads the image first if it isn't already in IMAGE_DIR, then launches
# QEMU headless (-nographic) with user-mode networking and host port forwards.
#
# Environment overrides:
#   OBMC_MACHINE   OpenBMC target / QEMU machine   (default: romulus)
#   IMAGE_DIR      Directory holding the .mtd image (default: /images)
#   OBMC_IMAGE     Image filename                   (default: derived)
#   SSH_PORT       Host port -> guest 22            (default: 2222)
#   HTTPS_PORT     Host port -> guest 443           (default: 2443)
#   HTTP_PORT      Host port -> guest 80            (default: 2080)
#
# Exit QEMU with: Ctrl-a x   (or Ctrl-a c for the QEMU monitor).
#
set -euo pipefail

OBMC_MACHINE="${OBMC_MACHINE:-romulus}"
IMAGE_DIR="${IMAGE_DIR:-/images}"
OBMC_IMAGE="${OBMC_IMAGE:-obmc-phosphor-image-${OBMC_MACHINE}.static.mtd}"
SSH_PORT="${SSH_PORT:-2222}"
HTTPS_PORT="${HTTPS_PORT:-2443}"
HTTP_PORT="${HTTP_PORT:-2080}"
IPMI_PORT="${IPMI_PORT:-623}"     # IPMI-over-LAN (RMCP+) is UDP

image="${IMAGE_DIR}/${OBMC_IMAGE}"

# Fetch the image on first run.
if [[ ! -s "${image}" ]]; then
    OBMC_MACHINE="${OBMC_MACHINE}" IMAGE_DIR="${IMAGE_DIR}" OBMC_IMAGE="${OBMC_IMAGE}" \
        download-image
fi

echo "[run-qemu] Machine : ${OBMC_MACHINE}-bmc"
echo "[run-qemu] Image   : ${image}"
echo "[run-qemu] Ports   : ssh=${SSH_PORT}->22  https=${HTTPS_PORT}->443  http=${HTTP_PORT}->80  ipmi(udp)=${IPMI_PORT}->623"
echo "[run-qemu] Login   : root / 0penBmc   (exit with Ctrl-a x)"
echo

exec qemu-system-aarch64 \
    -machine "${OBMC_MACHINE}-bmc" \
    -nographic \
    -drive "file=${image},format=raw,if=mtd" \
    -net nic \
    -net "user,hostfwd=tcp::${SSH_PORT}-:22,hostfwd=tcp::${HTTPS_PORT}-:443,hostfwd=tcp::${HTTP_PORT}-:80,hostfwd=udp::${IPMI_PORT}-:623" \
    "$@"
