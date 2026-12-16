# Personal fork notes

This is a personal fork of [idiazraz/gn630v-alphawrt](https://github.com/idiazraz/gn630v-alphawrt)
for the white **GN630V AX3000**. Changes are kept here for personal use and are not currently
sent upstream. Read [docs/RECOVERY.md](docs/RECOVERY.md) before flashing anything.

## What this fork adds

| Change | Where |
|---|---|
| 112 MiB overlay partition (`alphawrt_extra` at `0x06dc0000`) shared by both banks | `patches/0020-gn630v-enlarge-overlay.patch` (authoring helper: `build/prepare.sh`) |
| USB-A port enabled (`&usb0` status okay; xHCI/PHY already in kernel) + USB storage (usb-storage/UAS) and exFAT/VFAT/NTFS3 filesystem kmods | `patches/0021-gn630v-enable-usb.patch`, `config/gn630v.config` |
| Fibre UI fix: read PON status from `xpon.agent` (`ploam`, `hw_status`, `telemetry`, `status`, `omci_status`) instead of the removed `omci.agent` | `package/alphawrt-ui/root/www/alphawrt/{lib/rpc.js,pages/{home,fibre,setup}.js}`, `package/luci-app-alphawrt/htdocs/luci-static/resources/view/{alphawrt/fibre.js,status/include/15_pon.js}`, ACLs in both packages |
| Pi-hole gravity database on flash (`/etc/pihole/gravity.db`) instead of a RAM copy | `package/alphawrt-pihole/root/usr/local/bin/pihole` |
| Persistence across sysupgrade for homelab extras and data | `package/alphawrt-pihole/root/lib/upgrade/keep.d/gn630v-homelab` |
| One-time install helper for the extras (haproxy + ACME) | `tools/install-homelab-extras.sh` |
| Tag-triggered GitHub release with checksum verification | `.github/workflows/build.yml` |
| Fork checks (overlay patch, PON pages, ACLs, wrapper, keep list, release job) | `tests/test_fork.py`, `tests.yml` budget selftest |
| Lab validation notes | [docs/LAB-VALIDATION.md](docs/LAB-VALIDATION.md) |

## Flash budget: why haproxy + ACME are not in the image

The 0.6.0 squashfs rootfs uses **12.69 MiB of the 14 MiB budget** (1.31 MiB free). The
homelab extras (`haproxy` 4.3 MiB binary plus dependencies, `acme-acmesh`, `acme-acmesh-dnsapi`,
`acme-common`) cannot fit in `/rom` without dropping existing packages. They stay in the
overlay and are preserved across sysupgrade by `gn630v-homelab` in `keep.d`.

On a freshly flashed router, run once over SSH:

```sh
sh tools/install-homelab-extras.sh
```

Then restore/configure `/etc/haproxy.cfg`, `/etc/config/acme`, `/etc/haproxy/`, `/etc/acme/`
and `/etc/ssl/acme/`. The `keep.d` list also preserves `/etc/pihole/gravity.db` and
`/usr/share/rpcd/acl.d/yet-another-luci-app.json` if present.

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
- `*-squashfs-tclinux-factory.bin` — only from the stock web UI (keep `tclinux` in the name)
- `*-initramfs-kernel.bin` — U-Boot/TFTP RAM boot

On the router:

```sh
sysupgrade -v /tmp/<image>-sysupgrade.bin
df -h /overlay                  # expect ~97.4M total
alphawrt-bootbank               # bank a still stock 7.3.267.700_v087, bank b AlphaWRT
```

Tag a release with `git tag v0.6.0-nick.1 && git push origin v0.6.0-nick.1`; the build workflow
rebuilds, verifies `SHA256SUMS`, and publishes the release artifacts.

## USB port

OpenWrt's kernel config already builds `CONFIG_USB_XHCI_HCD`, `CONFIG_USB_XHCI_MTK` and
`CONFIG_PHY_AIROHA_USB`, and the SoC DTS has `usb0: usb@1fab0000` (`mediatek,mtk-xhci`) plus
`usb0_phy` (`airoha,an7581-usb-phy`). The node was simply left `status = "disabled"`; patch 0021
sets it to `okay`, and the config adds `kmod-usb-storage`, `kmod-usb-storage-uas`,
`kmod-fs-exfat`, `kmod-fs-vfat`, `kmod-fs-ntfs3` and the NLS modules. ext4 is already built in.
After flashing, the SSD should appear as `/dev/sda*`; mount manually (e.g.
`mount -t exfat /dev/sda1 /mnt`) or add an fstab entry once the filesystem is known.

## Rollback

```sh
alphawrt-bootbank stock && reboot     # bank a stock firmware
# or flash an older AlphaWRT sysupgrade.bin
```

UART/TFTP recovery is documented in `docs/RECOVERY.md`.

## Lab validation

See [docs/LAB-VALIDATION.md](docs/LAB-VALIDATION.md) for what was tested on the spare GN630V
and what is still pending for the next fork build.
