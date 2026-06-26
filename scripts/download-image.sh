#!/usr/bin/env bash
#
# Download a prebuilt OpenBMC flash image for use with QEMU.
#
# Defaults to the "romulus" reference platform, which is the canonical OpenBMC
# board demonstrated on QEMU. Override any of these via environment variables:
#
#   OBMC_MACHINE   QEMU machine / OpenBMC target name   (default: romulus)
#   OBMC_IMAGE     Local filename to save as            (default: derived)
#   OBMC_URL       Full download URL                    (default: jenkins.openbmc.org)
#   IMAGE_DIR      Directory to store the image in      (default: /images)
#
set -euo pipefail

OBMC_MACHINE="${OBMC_MACHINE:-romulus}"
IMAGE_DIR="${IMAGE_DIR:-/images}"
OBMC_IMAGE="${OBMC_IMAGE:-obmc-phosphor-image-${OBMC_MACHINE}.static.mtd}"

# Latest successful build artifact from the OpenBMC project.
OBMC_URL="${OBMC_URL:-https://jenkins.openbmc.org/job/latest-master/label=docker-builder,target=${OBMC_MACHINE}/lastSuccessfulBuild/artifact/openbmc/build/tmp/deploy/images/${OBMC_MACHINE}/${OBMC_IMAGE}}"

mkdir -p "${IMAGE_DIR}"
dest="${IMAGE_DIR}/${OBMC_IMAGE}"

if [[ -s "${dest}" ]]; then
    echo "[download-image] Image already present: ${dest}"
    exit 0
fi

echo "[download-image] Machine : ${OBMC_MACHINE}"
echo "[download-image] URL     : ${OBMC_URL}"
echo "[download-image] Saving  : ${dest}"

# -c resume, -O output, --show-progress for a tidy bar.
wget --no-verbose --show-progress -O "${dest}.part" "${OBMC_URL}"
mv "${dest}.part" "${dest}"

echo "[download-image] Done: $(ls -lh "${dest}" | awk '{print $5}')"
