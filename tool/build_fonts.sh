#!/usr/bin/env bash
# build_fonts.sh — regenerate the bundled font set in assets/fonts/.
#
# wabisabi bundles FULL charsets so consumers never depend on system fonts,
# and cuts smaller tiers from them (tool/cut_font_tiers.py) so the web need
# not wait for the full ones:
#   WabZhengKai-Regular.ttf
#                        全字庫正楷體 (TW-Kai, Ministry of Digital Affairs) —
#                        the default face for Traditional Chinese, cut to its
#                        hanzi in the BMP, plus CJK punctuation, full-width
#                        forms and bopomofo. No Latin: letters and digits
#                        come from WabKai. Chosen under its SIL OFL 1.1
#                        option.
#   WabKai-Regular.ttf   LXGW WenKai TC Regular (霞鶩文楷) — 繁簡全覆蓋,
#                        WabZhengKai's fallback, and the face for Simplified
#                        Chinese and Latin (SIL OFL 1.1)
#   WabKai-Medium.ttf    LXGW WenKai TC Medium — display / heavier weights
#   WabMono-*.ttf        JetBrains Mono static 400/500 — code, latin labels
#                        (SIL OFL 1.1)
#   WabKaiLatin-*.ttf    文楷's Latin, the only Kai in the manifest
#   WabZhengKaiCommon-Regular.ttf, WabKaiCommon-*.ttf
#                        the hanzi in common use, with CJK punctuation and
#                        kana; registered on the web before the full faces
#
# Requirements: curl, unzip, python3 with fonttools (`pip install fonttools`).
# Usage: tool/build_fonts.sh   (writes into assets/fonts/, needs network)

set -euo pipefail
cd "$(dirname "$0")/.."
OUT=assets/fonts
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

WENKAI_VER=v1.522
# 全字庫正楷體 comes from an unversioned URL, so the archive is pinned by its
# hash: the one published 2026-11-04, whose TW-Kai.ttf is Version 11510.1.
# A different archive stops the build. Look at the new font and its notice
# before taking it, then update the hash.
TWKAI_ZIP_SHA256=c602f1518f496252184ffd38f3cc8dc0a2d50fef4815e9340edda71dd501920f
# OpenCC's data/dictionary/STCharacters.txt (Apache-2.0) at this commit.
OPENCC_COMMIT=fae2a0a911c30764e669a7d8b0591cd8e852934a
OPENCC_ST_SHA256=a0ca1601c70648cf48b33c3c6210ccbecc5c7eead4b4c3daf76587ba2c03582b
WENKAI=https://github.com/lxgw/LxgwWenKaiTC/releases/download/$WENKAI_VER
GF=https://github.com/google/fonts/raw/main

echo "== download =="
curl -sL -o "$OUT/WabKai-Regular.ttf"      "$WENKAI/LXGWWenKaiTC-Regular.ttf"
curl -sL -o "$OUT/WabKai-Medium.ttf"       "$WENKAI/LXGWWenKaiTC-Medium.ttf"
curl -sL -o "$OUT/OFL-LXGWWenKaiTC.txt"    "https://raw.githubusercontent.com/lxgw/LxgwWenKaiTC/main/OFL.txt"
curl -sL -o "$WORK/JetBrainsMono-var.ttf"  "$GF/ofl/jetbrainsmono/JetBrainsMono%5Bwght%5D.ttf"
curl -sL -o "$OUT/OFL-JetBrainsMono.txt"   "$GF/ofl/jetbrainsmono/OFL.txt"

curl -sL -o "$WORK/Fonts_Kai.zip"          "https://data.cns11643.gov.tw/opendata/Fonts_Kai.zip"
actual=$(python -c 'import hashlib, sys; print(hashlib.sha256(open(sys.argv[1], "rb").read()).hexdigest())' "$WORK/Fonts_Kai.zip")
if [ "$actual" != "$TWKAI_ZIP_SHA256" ]; then
  echo "Fonts_Kai.zip is not the pinned archive (sha256 $actual); see TWKAI_ZIP_SHA256" >&2
  exit 1
fi

echo "== cut 全字庫正楷體 to its BMP hanzi =="
unzip -q -o "$WORK/Fonts_Kai.zip" TW-Kai.ttf -d "$WORK"
python - "$WORK/TW-Kai.ttf" "$OUT/WabZhengKai-Regular.ttf" "$OUT/OFL-TWKai.txt" \
  "$OUT/OFL-LXGWWenKaiTC.txt" "$TWKAI_ZIP_SHA256" <<'PY'
import sys
from fontTools import subset
from fontTools.ttLib import TTFont

src, out, licence, ofl_from, archive_sha = sys.argv[1:]
font = TTFont(src)
cmap = font.getBestCmap()
def english(name_id):
    return next(r.toUnicode() for r in font['name'].names
                if r.nameID == name_id and r.platformID == 3
                and r.langID == 0x409)
notice = english(0)
version = english(5)

def han(c):
    return 0x3400 <= c <= 0x9FFF or 0xF900 <= c <= 0xFAFF

# Every hanzi the font has in the BMP, 27,000-odd. A cut to Big5's 13,000
# was half the size, but left out forms Traditional text writes: 裏, 峯, 啓,
# 羣, and the old forms of almanac texts such as 寃, 徳, 歳, 衆, 説, 絶. Each
# fell to 文楷 inside a 正楷 line.
# CJK punctuation and symbols, bopomofo, enclosed CJK, vertical and
# full-width forms. Nothing Latin, so a mixed line keeps one Latin face.
blocks = [(0x2E80, 0x2FDF), (0x3000, 0x303F), (0x3100, 0x312F),
          (0x31A0, 0x31BF), (0x3200, 0x33FF), (0xFE30, 0xFE4F),
          (0xFF00, 0xFFEF)]
keep = {c for c in cmap if han(c) or any(a <= c <= b for a, b in blocks)}

options = subset.Options()
options.layout_features = ['*']
options.name_IDs = ['*']
options.name_languages = ['*']
options.notdef_outline = True
subsetter = subset.Subsetter(options)
subsetter.populate(unicodes=keep)
subsetter.subset(font)

# A modified version under OFL takes its own name.
for record in font['name'].names:
    if record.nameID in (1, 4, 16):
        record.string = 'WabZhengKai'
    elif record.nameID == 6:
        record.string = 'WabZhengKai-Regular'
    elif record.nameID == 3:
        record.string = 'WabZhengKai-Regular: subset of TW-Kai by wabisabi'
font.save(out)

body = open(ofl_from, encoding='utf-8').read()
body = body[body.index('-----------------------------------------------------------'):]
with open(licence, 'w', encoding='utf-8') as f:
    f.write(notice.strip() + '\n\n'
            'WabZhengKai is a subset of TW-Kai (全字庫正楷體), renamed, made by\n'
            "wabisabi's tool/build_fonts.sh from TW-Kai.ttf, " + version + ',\n'
            'in Fonts_Kai.zip (sha256 ' + archive_sha + ').\n'
            'Of the two licences the notice offers, wabisabi takes the SIL Open\n'
            'Font License, Version 1.1. This license is copied below, and is\n'
            'also available with a FAQ at:\n'
            'https://openfontlicense.org\n\n\n' + body)
print(f'WabZhengKai: {len(keep)} characters')
PY

echo "== cut the smaller tiers =="
# OpenCC's Simplified-to-Traditional table chooses the Traditional forms of
# GB2312's level 1 for the common cut. Only the choice of characters comes
# from it; nothing of it is shipped. Pinned by commit and hash.
curl -sL -o "$WORK/STCharacters.txt" \
  "https://raw.githubusercontent.com/BYVoid/OpenCC/$OPENCC_COMMIT/data/dictionary/STCharacters.txt"
actual=$(python -c 'import hashlib, sys; print(hashlib.sha256(open(sys.argv[1], "rb").read()).hexdigest())' "$WORK/STCharacters.txt")
if [ "$actual" != "$OPENCC_ST_SHA256" ]; then
  echo "STCharacters.txt is not the pinned table (sha256 $actual); see OPENCC_ST_SHA256" >&2
  exit 1
fi
python tool/cut_font_tiers.py "$OUT" "$WORK/STCharacters.txt"

echo "== instance static weights =="
python -m fontTools.varLib.instancer "$WORK/JetBrainsMono-var.ttf" wght=400 -o "$OUT/WabMono-Regular.ttf"
python -m fontTools.varLib.instancer "$WORK/JetBrainsMono-var.ttf" wght=500 -o "$OUT/WabMono-Medium.ttf"

echo "== done =="
ls -la "$OUT"
