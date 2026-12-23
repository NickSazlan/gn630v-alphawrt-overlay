# Lab validation — GN630V AX3000 spare

Tests run on a second white GN630V AX3000 (the lab unit). The lab unit is isolated from the
production LAN and is reachable only through a USB Ethernet link. It must never share the live
router's identity (MAC/PPPoE/DDNS/ACME) on the production network.

## Previous 0.6.0 fork build (2026-12-16/17)

The first fork build (`fbd15dd`, 0.6.0 `r38644+66-936a9a06c8`) was verified on the lab unit:

- `patches/0020-gn630v-enlarge-overlay.patch` (now `patches/0023-gn630v-enlarge-overlay.patch`)
  enlarged the overlay to 97.4 MiB total (`112,754,688`-byte UBI volume); `mtd7 alphawrt_extra`
  `0x07000000` (112 MiB) present; stock bank A preserved.
- `patches/0021-gn630v-enable-usb.patch` (now `patches/0024-gn630v-enable-usb.patch`) plus the
  USB/FS kmods probed `usb0` / `xhci-mtk`, detected the 2.5" USB HDD as `/dev/sda1` at 5 Gb/s and
  mounted NTFS via `ntfs3`; hotplug auto-mount and dufs WebDAV were verified.
- Pi-hole gravity on flash (`/etc/pihole/gravity.db`), homelab haproxy/ACME configs and
  `keep.d/gn630v-homelab` were verified on the live 0.6.0 router.

## Pending checks for the v0.7.0 fork build

- [ ] Build image from this fork on upstream v0.7.0; verify `build.txt` hash changes.
- [ ] Confirm `patches/0023` overlay patch and `patches/0024` USB patch apply cleanly to the
  v0.7.0 tree and the manifest includes the USB/FS/NLS kmods.
- [ ] Standard `sysupgrade` config preservation and overlay size on the lab unit.
- [ ] PON/fibre pages under the new upstream v0.7.0 UI on hardware.
- [ ] USB storage mount (`exFAT`/`VFAT`/`NTFS3`/`ext4`) and auto-mount/dufs after the 0.7.0 flash.
- [ ] `alphawrt-bootbank stock && reboot` rollback on the lab unit.
- [ ] 24 h soak and live Unifi line check before keeping the image on the production router.
