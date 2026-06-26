# OpenBMC on QEMU 6.2 (built from source)

A minimal, multi-stage Docker image that compiles **QEMU 6.2.0** from source and
boots an **OpenBMC** flash image under `qemu-system-aarch64`.

The build stage carries the full toolchain; the final runtime image keeps only
the `qemu-system-aarch64` binary and the handful of shared libraries it needs,
so it stays small.

## Files

| File                       | Purpose                                                        |
|----------------------------|---------------------------------------------------------------|
| `Dockerfile`               | Multi-stage build: compile QEMU 6.2, then minimal runtime.    |
| `scripts/download-image.sh`| Pulls a prebuilt OpenBMC image (default: `romulus`).          |
| `scripts/run-qemu.sh`      | Boots the image headless with port forwarding.                |
| `build.sh`                 | Host helper — `docker build`.                                 |
| `start.sh`                 | Host helper — `docker run` with volume + port mappings.       |

## Quick start

```bash
./build.sh        # compiles QEMU 6.2 from source (a few minutes)
./start.sh        # downloads the OpenBMC image (cached in ./images) and boots it
```

On first run the OpenBMC image is downloaded into `./images/` on the host, so it
is cached for subsequent runs.

## Connecting to the running BMC

From another terminal:

```bash
ssh -p 2222 root@localhost          # password: 0penBmc
curl -k https://localhost:2443/redfish/v1/    # Redfish API
```

Exit QEMU from its console with **`Ctrl-a x`** (QEMU monitor: `Ctrl-a c`).

## Choosing a different OpenBMC board

`romulus` is the default reference platform. To use another target:

```bash
OBMC_MACHINE=witherspoon ./start.sh
```

`qemu-system-aarch64` is a superset of the 32-bit `arm` target, so it can run the
ASPEED-based BMC boards (`romulus`, `witherspoon`, `tacoma`, `ast2600-evb`, ...).

List every machine the built binary supports:

```bash
docker run --rm openbmc-qemu:6.2 -- -machine help   # (override entrypoint as needed)
docker run --rm --entrypoint qemu-system-aarch64 openbmc-qemu:6.2 -machine help
```

## Notes / customization

- **QEMU version** — change `ARG QEMU_VERSION=v6.2.0` in the `Dockerfile`.
- **Extra targets** — add to `ARG QEMU_TARGETS` (e.g. `aarch64-softmmu,arm-softmmu`).
- **Image source** — the download URL points at the OpenBMC Jenkins
  `lastSuccessfulBuild` artifact. If that path changes, override `OBMC_URL`:
  ```bash
  docker run --rm -it -v "$PWD/images:/images" \
    -e OBMC_URL="https://.../obmc-phosphor-image-romulus.static.mtd" \
    openbmc-qemu:6.2
  ```
- **Apple Silicon** — the image is `linux/amd64` content built under emulation by
  default on macOS; it runs fine but QEMU itself is emulated, so boot is slower.
  To build natively, add `--platform=linux/arm64` to `docker build`.
