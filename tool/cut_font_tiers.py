"""Cuts the kit's smaller font tiers from its full faces in assets/fonts/.

Run by tool/build_fonts.sh after it writes the full faces; it can also run
alone on faces already there:

    python tool/cut_font_tiers.py assets/fonts STCharacters.txt

Every tier is cut from the full face in the same directory, so a character
is the same glyph in whichever tier draws it. See ARCHITECTURE.md, "Fonts in
three tiers".

- Tier 0, WabKaiLatin: 文楷's Latin, which the manifest declares and the web
  waits for before its first frame.
- Tier 1, WabZhengKaiCommon and WabKaiCommon: the hanzi in common use in
  Taiwan, the mainland and Japan, with CJK punctuation and kana, which
  WabFontLoader registers on the web before the full faces.

The common hanzi are Big5 level 1, GB2312 level 1, the Traditional forms
OpenCC's STCharacters.txt gives for GB2312 level 1, and JIS X 0208 level 1.
Big5, GB2312 and JIS come from Python's own codecs.

Requires fonttools.
"""

import os
import sys

from fontTools import subset
from fontTools.ttLib import TTFont


def ranges(*pairs):
    return {c for a, b in pairs for c in range(a, b + 1)}


def han(c):
    return 0x3400 <= c <= 0x9FFF or 0xF900 <= c <= 0xFAFF


def decoded(codec, leads, trails, last=None):
    out = set()
    for lead in leads:
        for trail in trails:
            if last is not None and (lead, trail) > last:
                continue
            try:
                text = bytes([lead, trail]).decode(codec)
            except UnicodeDecodeError:
                continue
            if len(text) == 1 and han(ord(text)):
                out.add(ord(text))
    return out


def big5_level1():
    # A440 to C67E: 常用字.
    trails = list(range(0x40, 0x7F)) + list(range(0xA1, 0xFF))
    return decoded('big5', range(0xA4, 0xC7), trails, last=(0xC6, 0x7E))


def gb2312_level1():
    # Rows 16 to 55.
    return decoded('gb2312', range(0xB0, 0xD8), range(0xA1, 0xFF))


def jis_level1():
    # Rows 16 to 47 of JIS X 0208, in EUC-JP.
    return decoded('euc_jp', range(0xB0, 0xD0), range(0xA1, 0xFF))


def traditional_forms(characters, table):
    """The single-character Traditional forms OpenCC gives for [characters]."""
    forms = {}
    with open(table, encoding='utf-8') as f:
        for line in f:
            if not line.strip() or line.startswith('#'):
                continue
            key, values = line.rstrip('\n').split('\t')
            forms[key] = values.split()
    return {
        ord(form)
        for c in characters
        for form in forms.get(chr(c), [])
        if len(form) == 1 and han(ord(form))
    }


# Basic Latin, Latin-1, Latin Extended-A, the pinyin vowels of Extended-B,
# general punctuation, currency, letterlike forms and number forms, arrows.
LATIN = ranges((0x20, 0x7E), (0xA0, 0x17F), (0x1CD, 0x1DC), (0x2000, 0x206F),
               (0x20A0, 0x20BF), (0x2100, 0x215F), (0x2190, 0x21FF))

# The blocks 正楷 is cut to besides hanzi, and kana, which 文楷 has.
MARKS = ranges((0x2E80, 0x2FDF), (0x3000, 0x303F), (0x3100, 0x312F),
               (0x31A0, 0x31BF), (0x3200, 0x33FF), (0xFE30, 0xFE4F),
               (0xFF00, 0xFFEF), (0x3040, 0x30FF), (0x31F0, 0x31FF))


def cut(directory, source, out, family, wanted):
    path = os.path.join(directory, source)
    # Keeps the source's timestamp, so a rerun writes the same bytes.
    font = TTFont(path, recalcTimestamp=False)
    have = set(font.getBestCmap())
    keep = wanted & have

    options = subset.Options()
    options.layout_features = ['*']
    options.name_IDs = ['*']
    options.name_languages = ['*']
    options.notdef_outline = True
    subsetter = subset.Subsetter(options)
    subsetter.populate(unicodes=keep)
    subsetter.subset(font)

    # A modified version under OFL takes its own name.
    style = 'Medium' if font['OS/2'].usWeightClass == 500 else 'Regular'
    for record in font['name'].names:
        if record.nameID in (1, 4):
            record.string = family if style == 'Regular' else f'{family} {style}'
        elif record.nameID == 16:
            record.string = family
        elif record.nameID == 6:
            record.string = f'{family}-{style}'
        elif record.nameID == 3:
            record.string = f'{family}-{style}: subset of {source} by wabisabi'
    target = os.path.join(directory, out)
    font.save(target)

    cut_cmap = set(TTFont(target).getBestCmap())
    if not cut_cmap <= have:
        sys.exit(f'{out} has characters {source} does not')
    if cut_cmap != keep:
        sys.exit(f'{out} lost characters it was cut to')
    print(f'{out}: {len(cut_cmap)} characters, '
          f'{os.path.getsize(target) / 1e6:.2f} MB')


def main():
    directory, table = sys.argv[1:]
    gb = gb2312_level1()
    common = big5_level1() | gb | traditional_forms(gb, table) | jis_level1()
    print(f'common hanzi: {len(common)}')

    for weight in ('Regular', 'Medium'):
        cut(directory, f'WabKai-{weight}.ttf', f'WabKaiLatin-{weight}.ttf',
            'WabKaiLatin', LATIN)
        cut(directory, f'WabKai-{weight}.ttf', f'WabKaiCommon-{weight}.ttf',
            'WabKaiCommon', common | MARKS)
    cut(directory, 'WabZhengKai-Regular.ttf', 'WabZhengKaiCommon-Regular.ttf',
        'WabZhengKaiCommon', common | MARKS)


if __name__ == '__main__':
    main()
