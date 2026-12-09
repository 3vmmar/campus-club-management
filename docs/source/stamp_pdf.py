"""Add the running header and page numbers to every page except the cover.

Usage: python stamp_pdf.py <file.pdf> "<report title>"
"""
import os
import sys

import pymupdf

path, title = sys.argv[1], sys.argv[2]
doc = pymupdf.open(path)
n = len(doc)
grey = (0.38, 0.42, 0.47)
for i, page in enumerate(doc):
    if i == 0:
        continue
    w, h = page.rect.width, page.rect.height
    page.insert_text((42, 30), 'CSAI 202 - Introduction to Database Systems', fontsize=8, fontname='helv', color=grey)
    right = f'{title} - Team 0001'
    page.insert_text((w - 42 - pymupdf.get_text_length(right, 'helv', 8), 30), right, fontsize=8, fontname='helv', color=grey)
    page.draw_line((42, 35), (w - 42, 35), color=(0.85, 0.87, 0.9), width=0.6)
    left = 'Campus Club & Event Management System'
    num = f'Page {i + 1} of {n}'
    page.insert_text((42, h - 22), left, fontsize=8, fontname='helv', color=grey)
    page.insert_text((w - 42 - pymupdf.get_text_length(num, 'helv', 8), h - 22), num, fontsize=8, fontname='helv', color=grey)
doc.save(path + '.tmp', garbage=3, deflate=True)
doc.close()
os.replace(path + '.tmp', path)
print(f'stamped {n} pages: {path}')
