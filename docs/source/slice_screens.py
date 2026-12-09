"""Split tall full-page screenshots into page-sized slices for the PDF reports.

Cuts are made on blank rows of the content area so no line of text is cut.
Usage: python slice_screens.py <screenshots dir> <output dir>
"""
import json
import os
import sys

from PIL import Image

SRC, OUT = sys.argv[1], sys.argv[2]
TARGET = 1180          # preferred slice height (px) at 1366 px width
WINDOW = 260           # search this far above the target for a blank row
SIDEBAR = 265          # content area starts right of the 260 px sidebar
os.makedirs(OUT, exist_ok=True)


def blank(img, y):
    row = img.crop((SIDEBAR, y, img.width, y + 1)).getcolors(4096)
    return row is not None and len(row) == 1


slices = {}
for name in sorted(os.listdir(SRC)):
    if not name.endswith('.png'):
        continue
    img = Image.open(os.path.join(SRC, name)).convert('RGB')
    parts, top = [], 0
    while img.height - top > TARGET + 200:
        cut = top + TARGET
        for y in range(top + TARGET, top + TARGET - WINDOW, -1):
            if blank(img, y):
                cut = y
                break
        parts.append((top, cut))
        top = cut
    parts.append((top, img.height))
    files = []
    for i, (a, b) in enumerate(parts):
        fn = name[:-4] + (f'_{i + 1}' if len(parts) > 1 else '') + '.png'
        img.crop((0, a, img.width, b)).save(os.path.join(OUT, fn), optimize=True)
        files.append(fn)
    slices[name] = files
with open(os.path.join(OUT, 'slices.json'), 'w', encoding='utf-8') as f:
    json.dump(slices, f, indent=1)
print(f'{len(slices)} screenshots -> {sum(len(v) for v in slices.values())} slices')
