# Lab validation — GN630V AX3000 spare

Tests run on a second white GN630V AX3000 (the lab unit) on 2026-12-16. The lab unit is
isolated from the production LAN and is reachable only through a USB Ethernet link.

## Image flashed

```
image   alphawrt-0.6.0-r38644+65-936a9a06c8-airoha-en7523-skyworth_gn630v-squashfs-sysupgrade.bin
sha256  3ef92e228d44e267e748cb5afef56909ec521e414bfe292423192f582bdf6642
source  0.5.2-test4 r37113+200-e4974473db (spare, stock 6.2 MiB overlay)
method  sysupgrade from running AlphaWRT
```

Result:

```
firmware      AlphaWRT 0.6.0 r38644+65-936a9a06c8 · kernel 6.18.64
overlay       97.4 MiB total (112,754,688-byte UBI volume) · ~15.9 MiB used after clone
mtd7          alphawrt_extra 0x07000000 (112 MiB) present
boot bank     running b / next boot b
bank a        7.3.267.700_v087 (stock preserved)
bank b        AlphaWRT-r38644+65-936a9a06c8
```

The partition-table enlargement (`patches/0020-gn630v-enlarge-overlay.patch`) applied cleanly
when upgrading a 0.5.2-test4 unit, and the stock bank was not touched.

## Clone verification

The lab unit was populated with the production router's config/data for testing. Matching
SHA-256 hashes between live and lab: `/etc/config/network`, `dhcp`, `firewall`, `ddns`,
`/etc/haproxy.cfg`, `/etc/pihole/pihole.toml`, `/www/alphawrt/build.txt`, both patched
`fibre.js` files, and the `/usr/local/bin/pihole` wrapper (before the wrapper update in this
fork; the fork now carries the flash-gravity version).

Services started correctly on the lab clone:

```
haproxy        listening :443 (config test passes with only a log-format warning)
pihole-FTL     listening :53 and :8080, gravity.db 18.3M
dnsmasq        :5335 · dnsproxy :5353
uhttpd         :80 · dropbear :22
Wi-Fi          disabled on the lab to avoid duplicate SSID/BSSID with the live router
```

Note: a custom `sysupgrade -f` archive containing overlay whiteout nodes was not restored by
the upgrade helper; the lab clone was completed by extracting the archive into `/overlay` and
rebooting. Use normal `sysupgrade` config backup or the `keep.d` rules for upgrades.

## Pending checks for the next fork build

- [ ] Build image with this fork and verify `build.txt` hash changes automatically.
- [ ] Standard `sysupgrade` config preservation from 0.5.2-test4 to the fork build.
- [ ] `sysupgrade` from fork build to next build preserves `gn630v-homelab` keep paths and
      haproxy/ACME/Pi-hole state.
- [ ] Confirm PON/fibre pages load with `xpon.agent` on hardware (Lab clone was verified with
      the manually patched live UI files, not yet with the fork-packaged source).
- [ ] `alphawrt-bootbank stock && reboot` rollback on the lab unit (bank a label already
      verified; actual boot not exercised to avoid losing lab access).
- [ ] USB patch 0021 + storage/fs kmods: build with `tools/budget.py` passing, flash lab,
      plug USB SSD, verify `usb0` probes (dmesg), `/dev/sda*` appears and exFAT/VFAT/NTFS3/ext4
      mount works. Current live router image: `usb0` status is `disabled`, `/sys/bus/usb/devices`
      empty, no USB block device; USB is not supported in the currently flashed 0.6.0 build.
