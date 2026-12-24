"""Cuts a 2x2 sheet on pure black (Face, Reverse, Chimera, Phobia) into art/ui_signs.png, a row of 128 px cells and the same row in 32 px for cards.
Usage: python tools/cut_signs.py signs.png
"""
import sys
from pathlib import Path

from PIL import Image

from cut_ui import ART, key_edge_black, trim_and_pad

im = Image.open(sys.argv[1]).convert("RGB")
w, h = im.width // 2, im.height // 2
out = Image.new("RGBA", (512, 160), (0, 0, 0, 0))
for i in range(4):
    x, y = i % 2 * w, i // 2 * h
    icon = trim_and_pad(key_edge_black(im.crop((x, y, x + w, y + h)), thresh=16, soft=40))
    icon.thumbnail((126, 126), Image.LANCZOS)
    out.paste(icon, (i * 128 + (128 - icon.width) // 2, (128 - icon.height) // 2), icon)
out.paste(out.crop((0, 0, 512, 128)).resize((128, 32), Image.LANCZOS), (0, 128))
out.save(Path(ART) / "ui_signs.png", optimize=True)
