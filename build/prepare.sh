#!/bin/sh
# Author patches/0020-gn630v-enlarge-overlay.patch for the AlphaWRT tree.
set -eu
REPO=$(cd "${1:?usage: prepare.sh <alphawrt-repo> [outdir]}" && pwd)
OUT=${2:-$REPO/patches}
WORK=${WORK:-$HOME/alphawrt-prep}
BASE=40dae2d99323675511c85f2830b36133158cf448
TREE=https://github.com/Sirherobrine23/openwrt.git
GIT_AM="git -c user.name=AlphaWRT -c user.email=build@alphawrt.invalid am -q --committer-date-is-author-date"

echo "== 1. tree =="
mkdir -p "$WORK"
cd "$WORK"
[ -d openwrt/.git ] || git clone -q --filter=blob:none "$TREE" openwrt
cd openwrt
git cat-file -e "$BASE^{commit}" 2>/dev/null || git fetch -q "$TREE" "$BASE"
git checkout -q -f -B alphawrt-prep "$BASE"
echo "   at $(git rev-parse --short HEAD)"

echo "== 2. existing patches =="
$GIT_AM "$REPO"/patches/*.patch
echo "   applied $(ls "$REPO"/patches/*.patch | wc -l) patch(es)"

DTS=target/linux/airoha/dts/en7523-skyworth_gn630v.dts
AW=target/linux/airoha/en7523/base-files/lib/upgrade/alphawrt.sh

echo "== 3. checks before editing =="
grep -q 'partition@36c0000 {' "$DTS" || { echo "FAIL: DTS anchor moved"; exit 1; }
grep -q 'a:data) echo alphawrt_data ;;' "$AW" || { echo "FAIL: alphawrt.sh anchor moved"; exit 1; }
grep -q 'b:data) echo alphawrt_data_b ;;' "$AW" || { echo "FAIL: alphawrt.sh anchor moved"; exit 1; }
if grep -q 'alphawrt_extra' "$DTS"; then echo "   alphawrt_extra already present"; exit 1; fi

echo "== 4. add the partition (112 MiB at 0x06dc0000) =="
python3 - "$DTS" <<'PY'
import sys, io, re
p = sys.argv[1]
src = io.open(p, encoding="utf-8").read()
m = re.search(r'^([ \t]*)partition@36c0000 \{', src, re.M)
if not m: sys.exit("anchor not found")
ind = m.group(1)
node = (
    ind + "/* 112 MiB of verified-blank flash, after every vendor partition.\n" +
    ind + " * Used in place of the 10 MiB per-bank data partition so the\n" +
    ind + " * overlay is not cramped: see patches/0020. */\n" +
    ind + "partition@6dc0000 {\n" +
    ind + "\tlabel = \"alphawrt_extra\";\n" +
    ind + "\treg = <0x06dc0000 0x07000000>;\n" +
    ind + "};\n\n"
)
io.open(p, "w", encoding="utf-8").write(src[:m.start()] + node + src[m.start():])
print("   inserted partition@6dc0000 before partition@36c0000")
PY

echo "== 5. point both banks at it =="
sed -i 's|a:data) echo alphawrt_data ;;|a:data) echo alphawrt_extra ;;|' "$AW"
sed -i 's|b:data) echo alphawrt_data_b ;;|b:data) echo alphawrt_extra ;;|' "$AW"

echo "== 6. verify =="
grep -n 'alphawrt_extra' "$DTS" "$AW" | sed 's/^/   /'
python3 - "$DTS" <<'PY'
import sys, io, re
src = io.open(sys.argv[1], encoding="utf-8").read()
pairs = re.findall(r'label = "([^"]+)"[\s\S]{0,80}?reg = <0x([0-9a-f]+) 0x([0-9a-f]+)>', src)
if not pairs: sys.exit("no partitions parsed")
spans = sorted([(int(o,16), int(o,16)+int(s,16), n) for n,o,s in pairs])
prev = None
for start, end, name in spans:
    if prev is not None and start < prev: sys.exit("OVERLAP: %s starts at 0x%x, previous ends 0x%x" % (name, start, prev))
    prev = end
print("   %d partitions, no overlaps, flash ends at 0x%x (%.0f MiB)" % (len(spans), prev, prev/1048576))
PY

echo "== 7. emit patch =="
mkdir -p "$OUT"
git diff > "$OUT/0020-gn630v-enlarge-overlay.patch"
git -c user.name=AlphaWRT -c user.email=build@alphawrt.invalid commit -qam "gn630v: enlarge the overlay"
wc -l "$OUT/0020-gn630v-enlarge-overlay.patch" | sed 's/^/   lines: /'
head -5 "$OUT/0020-gn630v-enlarge-overlay.patch" | sed 's/^/   /'
