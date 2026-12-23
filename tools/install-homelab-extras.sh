#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
# One-time install of the homelab extras that do not fit in the 16 MiB rootfs.
# Run on the router after flashing a fresh image; afterwards keep.d preserves
# the installed files across sysupgrade.
set -eu

# The airoha/en7523 target feed may be missing (404); still install from available feeds.
apk update --force-missing-repositories || true
apk add --force-missing-repositories \
	haproxy acme-acmesh acme-acmesh-dnsapi acme-common

/etc/init.d/haproxy enable
/etc/init.d/acme enable
/etc/init.d/socat enable
/etc/init.d/openssl enable

echo "homelab extras installed; configure /etc/haproxy.cfg and /etc/config/acme"
