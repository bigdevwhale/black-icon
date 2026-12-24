"""Processes generated dark-tempera UI sheets into clean alpha-transparent PNG textures for Godot 4.5.1.
Uses edge-connected flood-fill keying on pure black backgrounds with anti-aliased feathering
so dark interior details of wood, iron, wax, and black mirror-water remain 100% solid.
"""
import sys
from collections import deque
from pathlib import Path
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / "art"


def key_edge_black(im: Image.Image, thresh: int = 24, soft: int = 44) -> Image.Image:
    rgba = im.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()
    visited = bytearray(w * h)
    bg_mask = Image.new("L", (w, h), 255)
    mpx = bg_mask.load()
    q = deque()

    def lum(r: int, g: int, b: int) -> int:
        return max(r, g, b)

    # Seed from all 4 outer borders
    for x in range(w):
        for y in (0, h - 1):
            idx = y * w + x
            r, g, b, _ = px[x, y]
            if lum(r, g, b) <= soft and not visited[idx]:
                visited[idx] = 1
                q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            idx = y * w + x
            r, g, b, _ = px[x, y]
            if lum(r, g, b) <= soft and not visited[idx]:
                visited[idx] = 1
                q.append((x, y))

    while q:
        cx, cy = q.popleft()
        r, g, b, _ = px[cx, cy]
        l = lum(r, g, b)
        if l <= thresh:
            mpx[cx, cy] = 0
        else:
            # Soft ramp near object contour
            mpx[cx, cy] = int(255 * (l - thresh) / max(1, (soft - thresh)))
            continue

        for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
            if 0 <= nx < w and 0 <= ny < h:
                nidx = ny * w + nx
                if not visited[nidx]:
                    nr, ng, nb, _ = px[nx, ny]
                    if lum(nr, ng, nb) <= soft:
                        visited[nidx] = 1
                        q.append((nx, ny))

    # Slight 0.6px blur on alpha mask for silky anti-aliased edges
    smooth = bg_mask.filter(ImageFilter.GaussianBlur(radius=0.65))
    rgba.putalpha(smooth)
    return rgba


def trim_and_pad(im: Image.Image, pad: int = 4) -> Image.Image:
    bbox = im.getbbox()
    if not bbox:
        return im
    x0 = max(0, bbox[0] - pad)
    y0 = max(0, bbox[1] - pad)
    x1 = min(im.width, bbox[2] + pad)
    y1 = min(im.height, bbox[3] + pad)
    return im.crop((x0, y0, x1, y1))


def process_icons_4x4(src_path: Path) -> None:
    im = Image.open(src_path).convert("RGB")
    w, h = im.size
    cw, ch = w // 4, h // 4
    out_sheet = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    for row in range(4):
        for col in range(4):
            margin_x = int(cw * 0.03)
            margin_y = int(ch * 0.03)
            cell = im.crop((
                col * cw + margin_x,
                row * ch + margin_y,
                (col + 1) * cw - margin_x,
                (row + 1) * ch - margin_y,
            ))
            keyed = key_edge_black(cell, thresh=22, soft=48)
            trimmed = trim_and_pad(keyed, pad=4)
            # Fit cleanly centered inside 128x128 cell
            trimmed.thumbnail((116, 116), Image.LANCZOS)
            ox = col * 128 + (128 - trimmed.width) // 2
            oy = row * 128 + (128 - trimmed.height) // 2
            out_sheet.paste(trimmed, (ox, oy), trimmed)
    out_sheet.save(ART / "ui_icons.png", optimize=True)
    print("Saved art/ui_icons.png", out_sheet.size)


def process_plaques_2x3(src_path: Path) -> None:
    im = Image.open(src_path).convert("RGB")
    w, h = im.size
    cw, ch = w // 2, h // 3
    names = [
        ("ui_btn_crimson.png", 0, 0, (380, 92)),
        ("ui_btn_wood.png", 1, 0, (380, 92)),
        ("ui_banner_intent.png", 0, 1, (340, 76)),
        ("ui_panel_wood.png", 1, 1, (540, 340)),
        ("ui_seam_stitch.png", 0, 2, (360, 88)),
        ("ui_props_table.png", 1, 2, (420, 240)),
    ]
    for fname, col, row, max_sz in names:
        mx = int(cw * 0.025)
        my = int(ch * 0.025)
        cell = im.crop((col * cw + mx, row * ch + my, (col + 1) * cw - mx, (row + 1) * ch - my))
        keyed = key_edge_black(cell, thresh=20, soft=44)
        trimmed = trim_and_pad(keyed, pad=3)
        trimmed.thumbnail(max_sz, Image.LANCZOS)
        trimmed.save(ART / fname, optimize=True)
        print(f"Saved art/{fname}", trimmed.size)


def process_card_frames_3x1(src_path: Path) -> None:
    im = Image.open(src_path).convert("RGB")
    w, h = im.size
    cw = w // 3
    names = ["ui_frame_lik.png", "ui_frame_iznanka.png", "ui_frame_phobia.png"]
    for col, fname in enumerate(names):
        mx = int(cw * 0.02)
        my = int(h * 0.02)
        cell = im.crop((col * cw + mx, my, (col + 1) * cw - mx, h - my))
        keyed = key_edge_black(cell, thresh=18, soft=38)
        trimmed = trim_and_pad(keyed, pad=2)
        resized = trimmed.resize((240, 352), Image.LANCZOS)

        # Also punch out the interior upper illustration window (if dark/empty) so the card art shows through,
        # leaving a feathered inner bevel shadow!
        px = resized.load()
        fw, fh = resized.size
        win_x0, win_x1 = int(fw * 0.085), int(fw * 0.915)
        win_y0, win_y1 = int(fh * 0.065), int(fh * 0.565)
        feather = 7
        for y in range(win_y0, win_y1):
            for x in range(win_x0, win_x1):
                r, g, b, a = px[x, y]
                dist_edge = min(x - win_x0, win_x1 - 1 - x, y - win_y0, win_y1 - 1 - y)
                if dist_edge >= feather:
                    px[x, y] = (r, g, b, 0)
                else:
                    na = int(a * (1.0 - dist_edge / float(feather)) * 0.85)
                    px[x, y] = (r, g, b, na)

        resized.save(ART / fname, optimize=True)
        print(f"Saved art/{fname}", resized.size)


if __name__ == "__main__":
    mode = sys.argv[1]
    src = Path(sys.argv[2])
    if mode == "icons":
        process_icons_4x4(src)
    elif mode == "plaques":
        process_plaques_2x3(src)
    elif mode == "frames":
        process_card_frames_3x1(src)
