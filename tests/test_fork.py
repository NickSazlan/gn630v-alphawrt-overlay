"""Fork-specific checks: overlay patch, PON UI fix, persistence and releases."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(rel):
    return (ROOT / rel).read_text(encoding="utf-8", errors="replace")


def test_overlay_patch_is_present():
    patch = read("patches/0020-gn630v-enlarge-overlay.patch")
    assert 'label = "alphawrt_extra"' in patch
    assert "reg = <0x06dc0000 0x07000000>" in patch
    assert "a:data) echo alphawrt_extra ;;" in patch
    assert "b:data) echo alphawrt_extra ;;" in patch


def test_simple_ui_uses_xpon_agent():
    rpc = read("package/alphawrt-ui/root/www/alphawrt/lib/rpc.js")
    assert "export async function ponStatus()" in rpc
    assert "xpon.agent" in rpc
    for page in ("home.js", "fibre.js", "setup.js"):
        text = read("package/alphawrt-ui/root/www/alphawrt/pages/" + page)
        assert "ponStatus" in text
        assert "omci.agent" not in text


def test_luci_pages_use_xpon_agent():
    files = [
        "package/luci-app-alphawrt/htdocs/luci-static/resources/view/alphawrt/fibre.js",
        "package/luci-app-alphawrt/htdocs/luci-static/resources/view/status/include/15_pon.js",
    ]
    for path in files:
        text = read(path)
        assert "xpon.agent" in text
        assert "object: 'omci.agent'" not in text
        for method in ("ploam", "hw_status", "telemetry", "omci_status"):
            assert "'" + method + "'" in text


def test_acls_allow_xpon_agent():
    for path in (
        "package/alphawrt-ui/root/usr/share/rpcd/acl.d/alphawrt-ui.json",
        "package/luci-app-alphawrt/root/usr/share/rpcd/acl.d/luci-app-alphawrt.json",
    ):
        acl = json.loads(read(path))
        role = next(iter(acl.values()))
        xpon = role["read"]["ubus"]["xpon.agent"]
        assert set(xpon) == {"ploam", "hw_status", "telemetry", "status", "omci_status"}


def test_pihole_gravity_lives_on_flash():
    wrapper = read("package/alphawrt-pihole/root/usr/local/bin/pihole")
    assert "DB=/etc/pihole/gravity.db" in wrapper
    assert "DB=$DIR/gravity.db" not in wrapper


def test_homelab_keep_list():
    keep = read("package/alphawrt-pihole/root/lib/upgrade/keep.d/gn630v-homelab")
    paths = {line.strip() for line in keep.splitlines() if line.strip() and not line.startswith("#")}
    for required in (
        "/etc/pihole/gravity.db",
        "/etc/haproxy.cfg",
        "/etc/haproxy",
        "/etc/config/acme",
        "/etc/acme",
        "/etc/ssl/acme",
        "/usr/lib/acme",
        "/usr/sbin/haproxy",
        "/usr/share/rpcd/acl.d/yet-another-luci-app.json",
    ):
        assert required in paths


def test_release_workflow_exists():
    workflow = read(".github/workflows/build.yml")
    assert "release:" in workflow
    assert "contents: write" in workflow
    assert "gh release create" in workflow
    assert "sha256sum -c SHA256SUMS" in workflow


def test_usb_patch_and_kmods():
    patch = read("patches/0021-gn630v-enable-usb.patch")
    assert "&usb0 {" in patch
    assert 'status = "okay";' in patch
    cfg = read("config/gn630v.config")
    for pkg in (
        "kmod-usb-storage",
        "kmod-usb-storage-uas",
        "kmod-fs-exfat",
        "kmod-fs-vfat",
        "kmod-fs-ntfs3",
        "kmod-nls-cp437",
        "kmod-nls-iso8859-1",
        "kmod-nls-utf8",
    ):
        assert f"CONFIG_PACKAGE_{pkg}=y" in cfg


def test_fork_docs_exist():
    notes = read("FORK-NOTES.md")
    assert "0020-gn630v-enlarge-overlay.patch" in notes
    assert "LAB-VALIDATION.md" in notes
    lab = read("docs/LAB-VALIDATION.md")
    assert "GN630V AX3000" in lab
    assert "alphawrt_extra" in lab
