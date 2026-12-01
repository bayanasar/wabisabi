#!/usr/bin/env bash
# build_fonts.sh — regenerate the bundled font set in assets/fonts/.
#
# wabisabi bundles FULL charsets so consumers never depend on system fonts:
#   WabZhengKai-Regular.ttf
#                        全字庫正楷體 (TW-Kai, Ministry of Digital Affairs) —
#                        the default face for Traditional Chinese, cut to the
#                        Big5 hanzi plus CJK punctuation, full-width forms and
#                        bopomofo. No Latin: letters and digits come from
#                        WabKai. Chosen under its SIL OFL 1.1 option.
#   WabKai-Regular.ttf   LXGW WenKai TC Regular (霞鶩文楷) — 繁簡全覆蓋,
#                        WabZhengKai's fallback, and the face for Simplified
#                        Chinese and Latin (SIL OFL 1.1)
#   WabKai-Medium.ttf    LXGW WenKai TC Medium — display / heavier weights
#   WabMono-*.ttf        JetBrains Mono static 400/500 — code, latin labels
#                        (SIL OFL 1.1)
#
# Requirements: curl, unzip, python3 with fonttools (`pip install fonttools`).
# Usage: tool/build_fonts.sh   (writes into assets/fonts/, needs network)

set -euo pipefail
cd "$(dirname "$0")/.."
OUT=assets/fonts
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

WENKAI_VER=v1.522
WENKAI=https://github.com/lxgw/LxgwWenKaiTC/releases/download/$WENKAI_VER
GF=https://github.com/google/fonts/raw/main

echo "== download =="
curl -sL -o "$OUT/WabKai-Regular.ttf"      "$WENKAI/LXGWWenKaiTC-Regular.ttf"
curl -sL -o "$OUT/WabKai-Medium.ttf"       "$WENKAI/LXGWWenKaiTC-Medium.ttf"
curl -sL -o "$OUT/OFL-LXGWWenKaiTC.txt"    "https://raw.githubusercontent.com/lxgw/LxgwWenKaiTC/main/OFL.txt"
curl -sL -o "$WORK/JetBrainsMono-var.ttf"  "$GF/ofl/jetbrainsmono/JetBrainsMono%5Bwght%5D.ttf"
curl -sL -o "$OUT/OFL-JetBrainsMono.txt"   "$GF/ofl/jetbrainsmono/OFL.txt"

curl -sL -o "$WORK/Fonts_Kai.zip"          "https://data.cns11643.gov.tw/opendata/Fonts_Kai.zip"

echo "== cut 全字庫正楷體 to Big5 =="
unzip -q -o "$WORK/Fonts_Kai.zip" TW-Kai.ttf -d "$WORK"
python - "$WORK/TW-Kai.ttf" "$OUT/WabZhengKai-Regular.ttf" "$OUT/OFL-TWKai.txt" \
  "$OUT/OFL-LXGWWenKaiTC.txt" <<'PY'
import sys
from fontTools import subset
from fontTools.ttLib import TTFont

src, out, licence, ofl_from = sys.argv[1:]
font = TTFont(src)
cmap = font.getBestCmap()
notice = next(r.toUnicode() for r in font['name'].names
              if r.nameID == 0 and r.platformID == 3 and r.langID == 0x409)

def han(c):
    return 0x3400 <= c <= 0x9FFF or 0xF900 <= c <= 0xFAFF

# Big5's hanzi: Traditional Chinese as Taiwan writes it, 13,000-odd
# characters. The rest of the BMP's 27,000 would double the size for
# characters WabKai draws anyway.
big5 = set()
for hi in range(0x81, 0xFF):
    for lo in [*range(0x40, 0x7F), *range(0xA1, 0xFF)]:
        try:
            big5.update(ord(ch) for ch in bytes([hi, lo]).decode('big5'))
        except UnicodeDecodeError:
            pass
# CJK punctuation and symbols, bopomofo, enclosed CJK, vertical and
# full-width forms. Nothing Latin, so a mixed line keeps one Latin face.
blocks = [(0x2E80, 0x2FDF), (0x3000, 0x303F), (0x3100, 0x312F),
          (0x31A0, 0x31BF), (0x3200, 0x33FF), (0xFE30, 0xFE4F),
          (0xFF00, 0xFFEF)]
keep = {c for c in cmap if (han(c) and c in big5)
        or any(a <= c <= b for a, b in blocks)}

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
            "wabisabi's tool/build_fonts.sh. Of the two licences the notice\n"
            'offers, wabisabi takes the SIL Open Font License, Version 1.1.\n'
            'This license is copied below, and is also available with a FAQ at:\n'
            'https://openfontlicense.org\n\n\n' + body)
print(f'WabZhengKai: {len(keep)} characters')
PY

echo "== instance static weights =="
python -m fontTools.varLib.instancer "$WORK/JetBrainsMono-var.ttf" wght=400 -o "$OUT/WabMono-Regular.ttf"
python -m fontTools.varLib.instancer "$WORK/JetBrainsMono-var.ttf" wght=500 -o "$OUT/WabMono-Medium.ttf"

echo "== done =="
ls -la "$OUT"
