"""Extracts a clean, halo-free dripping beeswax candle body + charred wick prop
(`art/ui_prop_candle.png`) WITHOUT the frozen static painted flame or muddy background oval,
so Godot renders a true 60 FPS living procedural flame, molten wax glow, sparks, and smoke
directly from the wick tip!
"""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / "art"


def main() -> None:
    c1 = Image.open(ART / "cards1.jpg").convert("RGB")
    cw, ch = c1.width // 4, c1.height // 4
    cell = c1.crop((2 * cw + 10, 10, 3 * cw - 10, ch - 10)).resize((180, 180), Image.LANCZOS)
    arr = np.asarray(cell, dtype=np.float32) / 255.0
    h, w, _ = arr.shape
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)

    r, g, b = arr[..., 0], arr[..., 1], arr[..., 2]
    lum = arr.max(axis=2)
    warmth = r - b

    # Organic tapered wax pillar envelope (no square corners!)
    half_w = 24.5 + np.clip((yy - 68.0) * 0.05, 0.0, 5.0)
    rim_curve = 64.5 + 4.8 * np.exp(-((xx - 90.0) / 14.5) ** 2)
    in_pillar = (
        (np.abs(xx - 90.0) <= half_w)
        & (yy >= rim_curve)
        & (yy <= 156.0)
        & ((warmth > 0.13) | (lum > 0.30))
    )

    # Smooth elliptical iron saucer dish & wax drips at base
    saucer_d = np.sqrt(((xx - 90.0) / 50.0) ** 2 + ((yy - 149.0) / 13.5) ** 2)
    in_saucer = (saucer_d <= 1.0) & (yy >= 136.0) & (lum > 0.20)
    base_drips = (np.abs(xx - 90.0) <= 32.0) & (yy >= 145.0) & (yy <= 168.0) & (warmth > 0.11) & (lum > 0.34)

    mask_img = Image.fromarray(((in_pillar | in_saucer | base_drips).astype(np.uint8) * 255), mode="L")
    mask_img = mask_img.filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.MinFilter(3))
    draw_m = ImageDraw.Draw(mask_img)
    # Fill solid interior of wax cylinder
    draw_m.polygon([(69, 69), (90, 72), (110, 68), (109, 149), (70, 149)], fill=255)
    # Protruding charred braided wick rising from crater center (90, 72) up to (89, 57)
    draw_m.line([(90, 73), (89, 57)], fill=255, width=4)
    mask_smooth = mask_img.filter(ImageFilter.GaussianBlur(1.2))

    out_rgb = arr.copy()
    wick_zone = (np.abs(xx - 89.5) <= 2.6) & (yy >= 56) & (yy <= 73)
    out_rgb[wick_zone] = np.array([0.11, 0.08, 0.06], dtype=np.float32)

    a_np = (np.asarray(mask_smooth, dtype=np.float32) / 255.0) * np.clip((172.0 - yy) / 10.0, 0.0, 1.0)
    rgba = Image.fromarray((np.clip(out_rgb, 0.0, 1.0) * 255).astype(np.uint8), mode="RGB").convert("RGBA")
    rgba.putalpha(Image.fromarray((np.clip(a_np, 0.0, 1.0) * 255).astype(np.uint8), mode="L"))
    rgba.save(ART / "ui_prop_candle.png", optimize=True)
    print("Saved clean organic wax body + wick prop to art/ui_prop_candle.png")


if __name__ == "__main__":
    main()
