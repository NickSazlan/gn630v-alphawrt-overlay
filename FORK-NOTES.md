# Personal fork notes

Personal fork of [idiazraz/gn630v-alphawrt](https://github.com/idiazraz/gn630v-alphawrt) for the white
**GN630V AX3000**, rebased onto upstream **v0.7.0** (2026-12-20).

Read [docs/RECOVERY.md](docs/RECOVERY.md) before flashing anything.

## What this fork adds on top of upstream v0.7.0

| Change | Where |
|---|---|
| 112 MiB overlay partition (`alphawrt_extra` at `0x06dc0000`) shared by both banks | `patches/0023-gn630v-enlarge-overlay.patch` |
| USB-A port enabled (`&usb0` status okay; xHCI/PHY already in kernel) + USB storage (usb-storage/UAS), exFAT/VFAT/NTFS3 filesystem kmods, and USB tethering drivers (usbnet, RNDIS, CDC-NCM, CDC-ether, ipheth) | `patches/0024-gn630v-enable-usb.patch`, `config/gn630v.config` |
| Pi-hole gravity database on flash (`/etc/pihole/gravity.db`) instead of a RAM copy | `package/alphawrt-pihole/root/usr/local/bin/pihole` |
| Persistence across sysupgrade for homelab extras and data | `package/alphawrt-pihole/root/lib/upgrade/keep.d/gn630v-homelab` |
| One-time install helper for the extras (haproxy + ACME) | `tools/install-homelab-extras.sh` |
| Tag-triggered GitHub release with checksum verification | `.github/workflows/build.yml` |
| Fork checks (overlay, USB, wrapper, keep list, release job) | `tests/test_fork.py` |
| Lab validation notes | `docs/LAB-VALIDATION.md` |

## Changes dropped at the v0.7.0 rebase

- **Fibre UI `xpon.agent` patch** (`package/alphawrt-ui`, `package/luci-app-alphawrt`) — superseded by
  upstream v0.7.0's new fibre stack and UI status handling; carrying the old UI files would overwrite
  the new v0.7.0 interface.
- **Old root-level `baresip-990-*` / `giflib-990-*` patches** — upstream v0.7.0 now keeps them in
  `feed-patches/` and its `build.sh` handles them.

## Flash budget

The 0.7.0 squashfs rootfs keeps the upstream package set plus the USB/storage/tethering kmods. The homelab
extras (`haproxy`, `acme-acmesh`, `acme-acmesh-dnsapi`, `acme-common`) stay in the enlarged overlay
and are preserved across sysupgrade by `gn630v-homelab` in `keep.d`.

On a freshly flashed router, run once over SSH:

```sh
sh tools/install-homelab-extras.sh
```

Then restore/configure `/etc/haproxy.cfg`, `/etc/config/acme`, `/etc/haproxy/`, `/etc/acme/` and
`/etc/ssl/acme/`.

### Secrets

This repository contains **no** deployment secrets. Never commit Cloudflare API tokens, PPPoE
credentials, ACME account keys/certificates, SSH keys, Wi-Fi keys, `gravity.db` or
`yet-another-luci-app.json`. Keep router backups separate and encrypted.

## Build, flash, verify

```sh
./build.sh
```

Artifacts land in `openwrt/bin/targets/airoha/en7523/`:

- `*-squashfs-sysupgrade.bin` — from a running AlphaWRT
- `*-squashfs-tclinux-factory.bin` — first install from stock web UI (keep `tclinux` in the name);
  from 0.7.0 on also upgrades AlphaWRT
- `*-initramfs-kernel.bin` — U-Boot/TFTP RAM boot

On the router:

```sh
sysupgrade -v /tmp/<image>-sysupgrade.bin
df -h /overlay                  # expect ~97.4M total
alphawrt-bootbank               # bank a still stock, bank b AlphaWRT
```

## USB port

`patches/0024-gn630v-enable-usb.patch` sets `&usb0 { status = "okay"; }`; the config adds
`kmod-usb-storage`, `kmod-usb-storage-uas`, `kmod-fs-exfat`, `kmod-fs-vfat`, `kmod-fs-ntfs3` and
the NLS modules. ext4 is built in. It also adds `kmod-usb-net`, `kmod-usb-net-rndis`,
`kmod-usb-net-cdc-ncm`, `kmod-usb-net-cdc-ether` and `kmod-usb-net-ipheth` so the Mobile page
supports Android (RNDIS/NCM) and iPhone (ipheth) USB tethering as a backup WAN.

## Rollback

```sh
alphawrt-bootbank stock && reboot     # bank a stock firmware
# or flash an older AlphaWRT sysupgrade.bin
```

UART/TFTP recovery is documented in `docs/RECOVERY.md`.

## Lab validation

See [docs/LAB-VALIDATION.md](docs/LAB-VALIDATION.md) for what was tested on the spare GN630V
and what is still pending for the v0.7.0 fork build.
