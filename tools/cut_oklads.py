"""Cuts a 4x4 oklad sheet on pure black into art/ui_oklads.png (128 px cells, transparent).
Usage: python tools/cut_oklads.py oklads.png [more.png]
The second sheet (first 8 cells of a 4x4 grid) follows the first 13 signs. "-" keeps the signs already in the game.
"""
import sys
from pathlib import Path

from PIL import Image

from cut_ui import ART, key_edge_black, trim_and_pad

target = Path(ART) / "ui_oklads.png"
out = Image.new("RGBA", (512, 768), (0, 0, 0, 0))


def cut(sheet: str, count: int, first: int) -> None:
    im = Image.open(sheet).convert("RGB")
    cw, ch = im.width / 4, im.height / 4
    for i in range(count):
        col, row = i % 4, i // 4
        cell = im.crop((round(col * cw), round(row * ch), round((col + 1) * cw), round((row + 1) * ch)))
        icon = trim_and_pad(key_edge_black(cell, thresh=16, soft=40))
        icon.thumbnail((122, 122), Image.LANCZOS)
        x, y = (first + i) % 4 * 128, (first + i) // 4 * 128
        out.paste(icon, (x + (128 - icon.width) // 2, y + (128 - icon.height) // 2), icon)


if sys.argv[1] == "-":
    out.paste(Image.open(target).convert("RGBA").crop((0, 0, 512, 512)), (0, 0))
else:
    cut(sys.argv[1], 13, 0)
if len(sys.argv) > 2:
    cut(sys.argv[2], 8, 13)
out.save(target, optimize=True)
