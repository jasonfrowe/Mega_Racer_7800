#!/usr/bin/env python3
"""Pictures side by side: sheet.py OUT.png COLUMNS IN.png..."""
import sys
from PIL import Image
ims = [Image.open(p).convert("RGB") for p in sys.argv[3:]]
n, (w, h) = int(sys.argv[2]), ims[0].size
out = Image.new("RGB", (n * w, (len(ims) + n - 1) // n * h))
for i, im in enumerate(ims):
    out.paste(im, (i % n * w, i // n * h))
out.save(sys.argv[1])
