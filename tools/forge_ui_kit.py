"""Forges a complete, cohesive Northern Folk-Horror («Чёрная Икона») Textured UI Kit
using real sampled woodgrain, tarnished gold-leaf oklad, crimson cross-stitch linen, and
painted props from art/*.jpg combined with 2D heightmap Blinn-Phong normal-lit relief
(3D wax seal, hammered brass plaques, torn birch-bark intent scrolls, twisted 3-ply
crimson thread seam, recessed wooden icon card frames, and relief metal/enamel icons).
"""
import math
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / "art"


def fbm_noise(h: int, w: int, scales=(64, 32, 16, 8, 4), weights=(0.36, 0.26, 0.18, 0.12, 0.08), seed: int = 42) -> np.ndarray:
    rng = np.random.default_rng(seed)
    acc = np.zeros((h, w), dtype=np.float32)
    for sc, wt in zip(scales, weights):
        gh = max(2, h // sc + 2)
        gw = max(2, w // sc + 2)
        grid = rng.random((gh, gw), dtype=np.float32)
        img = Image.fromarray((grid * 255.0).astype(np.uint8), mode="L").resize((w, h), Image.BICUBIC)
        acc += (np.asarray(img, dtype=np.float32) / 255.0) * wt
    acc = (acc - acc.min()) / max(1e-6, (acc.max() - acc.min()))
    return acc


def sample_wood_patch(w: int, h: int, seed: int = 7) -> np.ndarray:
    """Extracts and blends dark charred woodgrain texture from stitch_table.jpg + directional grain."""
    st = Image.open(ART / "stitch_table.jpg").convert("RGB")
    # Top strip of stitch_table.jpg is rich dark cracked charred wood planks
    crop = st.crop((80, 0, 880, 175)).resize((w, h), Image.BICUBIC)
    arr = np.asarray(crop, dtype=np.float32) / 255.0
    # Add horizontal fine wood-fiber streaks
    streaks = fbm_noise(h, w, scales=(8, 4, 2), weights=(0.5, 0.3, 0.2), seed=seed)
    streaks_h = np.asarray(
        Image.fromarray((streaks * 255).astype(np.uint8)).resize((max(4, w // 10), h), Image.BILINEAR).resize((w, h), Image.BICUBIC),
        dtype=np.float32,
    ) / 255.0
    wood = arr * 0.65 + streaks_h[..., None] * np.array([0.14, 0.10, 0.07], dtype=np.float32)
    return np.clip(wood, 0.0, 1.0)


def normal_shade(height: np.ndarray, light_dir=(-0.55, -0.65, 0.52), strength: float = 4.0) -> tuple[np.ndarray, np.ndarray]:
    """Computes diffuse and specular maps from a 2D heightfield."""
    gy, gx = np.gradient(height.astype(np.float32) * strength)
    nx = -gx
    ny = -gy
    nz = np.ones_like(height, dtype=np.float32)
    norm = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-6
    nx /= norm
    ny /= norm
    nz /= norm

    lx, ly, lz = light_dir
    ln = math.sqrt(lx * lx + ly * ly + lz * lz)
    lx, ly, lz = lx / ln, ly / ln, lz / ln

    diff = np.clip(nx * lx + ny * ly + nz * lz, 0.0, 1.0)
    # Half-vector with view (0, 0, 1)
    hx, hy, hz = lx, ly, lz + 1.0
    hn = math.sqrt(hx * hx + hy * hy + hz * hz)
    hx, hy, hz = hx / hn, hy / hn, hz / hn
    spec = np.power(np.clip(nx * hx + ny * hy + nz * hz, 0.0, 1.0), 22.0)
    return diff, spec


def dist_from_mask_edge(mask_bool: np.ndarray, max_d: int = 24) -> np.ndarray:
    """Fast Chamfer/erosion distance field inside a boolean mask (0 outside, up to max_d inside)."""
    img = Image.fromarray((mask_bool.astype(np.uint8) * 255), mode="L")
    acc = np.zeros(mask_bool.shape, dtype=np.float32)
    cur = img
    for _ in range(max_d):
        cur = cur.filter(ImageFilter.MinFilter(3))
        acc += (np.asarray(cur, dtype=np.float32) > 127).astype(np.float32)
    return acc


# ==================== 1. NORTHERN BIRCH-BARK & LINEN TRAIL MAP ====================
def build_trail_map_if_needed() -> None:
    out_path = ART / "trail_map.jpg"
    if out_path.exists() and out_path.stat().st_size > 80000:
        print("trail_map.jpg already exists, keeping.")
        return

    W, H = 1280, 720
    st = Image.open(ART / "stitch_table.jpg").convert("RGB")
    # Dark wood & embroidered linen base
    base = st.resize((W, H), Image.BICUBIC)
    base_np = (np.asarray(base, dtype=np.float32) / 255.0) * 0.42

    # Unrolled weathered dark birch-bark / Pomor parchment scroll in center
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    n_edge = fbm_noise(H, W, scales=(48, 24, 12), weights=(0.5, 0.3, 0.2), seed=101)
    margin_x = 108.0 + (n_edge - 0.5) * 34.0
    margin_y = 66.0 + (n_edge - 0.5) * 28.0
    in_scroll = (xx > margin_x) & (xx < (W - margin_x)) & (yy > margin_y) & (yy < (H - margin_y))

    scroll_mask = Image.fromarray((in_scroll.astype(np.uint8) * 255), mode="L").filter(ImageFilter.GaussianBlur(2.2))
    sm = np.asarray(scroll_mask, dtype=np.float32) / 255.0

    # Shadow under scroll onto linen/wood
    sh_mask = np.asarray(scroll_mask.filter(ImageFilter.GaussianBlur(14.0)), dtype=np.float32) / 255.0
    base_np *= (1.0 - sh_mask[..., None] * 0.62)

    # Dark aged birch-bark & smoke-stained vellum pigment
    paper_n = fbm_noise(H, W, scales=(96, 48, 16, 4), weights=(0.4, 0.3, 0.2, 0.1), seed=202)
    # Birch lenticels (horizontal dark dashes)
    lent = fbm_noise(H, W // 8, scales=(6, 3), weights=(0.6, 0.4), seed=303)
    lent = np.asarray(Image.fromarray((lent * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC), dtype=np.float32) / 255.0
    lent_marks = np.clip((lent - 0.77) * 5.0, 0.0, 1.0)

    bark_col = (
        np.array([0.165, 0.132, 0.102], dtype=np.float32)
        + (paper_n[..., None] - 0.5) * np.array([0.075, 0.062, 0.048], dtype=np.float32)
        - lent_marks[..., None] * np.array([0.065, 0.055, 0.045], dtype=np.float32)
    )
    # Burnt darkened edge patina around scroll perimeter
    ed = dist_from_mask_edge(in_scroll, max_d=24) / 24.0
    bark_col *= (0.46 + 0.54 * ed[..., None])

    comp = base_np * (1.0 - sm[..., None]) + np.clip(bark_col, 0.0, 1.0) * sm[..., None]
    out = Image.fromarray((np.clip(comp, 0.0, 1.0) * 255).astype(np.uint8), mode="RGB")

    # Faint charcoal-ink river & northern compass lines on the scroll
    draw = ImageDraw.Draw(out, "RGBA")
    river_pts = [(190, 560), (350, 470), (540, 495), (710, 390), (890, 330), (1080, 210)]
    draw.line(river_pts, fill=(32, 26, 22, 85), width=5)
    draw.line([(p[0], p[1] + 5) for p in river_pts], fill=(60, 52, 42, 55), width=2)
    # Subtle compass cross in upper-left of scroll
    cx, cy = 215, 165
    draw.ellipse((cx - 34, cy - 34, cx + 34, cy + 34), outline=(140, 112, 68, 70), width=2)
    draw.line((cx - 44, cy, cx + 44, cy), fill=(140, 112, 68, 75), width=2)
    draw.line((cx, cy - 44, cx, cy + 44), fill=(140, 112, 68, 75), width=2)

    out.save(out_path, quality=86, optimize=True)
    print("Forged art/trail_map.jpg")


# ==================== 2. CARVED WOOD, LACQUER & TORN BIRCH PLAQUES ====================
def forge_button_plaque(fname: str, crimson_lacquer: bool) -> None:
    W, H = 400, 96
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    noise = fbm_noise(H, W, scales=(32, 16, 6), weights=(0.5, 0.3, 0.2), seed=19 if crimson_lacquer else 53)

    # Hand-hewn clasped wooden plank silhouette with organic chipped wood contour
    dx = np.minimum(xx, W - 1 - xx)
    dy = np.minimum(yy, H - 1 - yy)
    chamfer = (dx + dy * 1.15) > (34.0 + (noise - 0.5) * 7.5)
    inside = (dx > (6.0 + (noise - 0.5) * 4.5)) & (dy > (5.0 + (noise - 0.5) * 4.0)) & chamfer

    ed = dist_from_mask_edge(inside, max_d=16)
    rim_band = (ed > 0) & (ed <= 5.5)
    groove_band = (ed > 5.5) & (ed <= 8.0)

    wood = sample_wood_patch(W, H, seed=31 if crimson_lacquer else 67)
    if crimson_lacquer:
        # Deep worn cinnabar lacquer over dark larch grain
        lum = wood.mean(axis=2, keepdims=True)
        col = np.array([0.46, 0.105, 0.088], dtype=np.float32) * (0.58 + 0.85 * lum)
        # Worn dark charred wood showing through near edges
        wear = np.clip(1.0 - ed / 15.0, 0.0, 1.0) * noise
        col = col * (1.0 - wear[..., None] * 0.65) + wood * 0.32 * (wear[..., None] * 0.65)
    else:
        col = wood * np.array([0.52, 0.42, 0.34], dtype=np.float32) + np.array([0.045, 0.033, 0.025], dtype=np.float32)

    # Heightmap for 3D wood bevel + hammered tarnished brass outer binding
    hmap = np.clip(ed / 12.0, 0.0, 1.0) * 0.55 + wood.mean(axis=2) * 0.25
    hmap[rim_band] = 0.88 + noise[rim_band] * 0.18
    hmap[groove_band] = 0.22

    # Forged rivets on left and right ends
    for rx in (36.0, W - 36.0):
        dist_r = np.sqrt((xx - rx) ** 2 + (yy - H * 0.5) ** 2)
        riv = dist_r < 6.5
        hmap[riv] = 1.15 + np.clip(1.0 - dist_r[riv] / 6.5, 0.0, 1.0) * 0.45
        rim_band = rim_band | riv

    diff, spec = normal_shade(hmap, strength=3.4)
    brass_base = np.array([0.62, 0.48, 0.25], dtype=np.float32) * (0.68 + 0.52 * noise[..., None])
    col = np.where(rim_band[..., None], brass_base, col)
    col = col * (0.52 + 0.68 * diff[..., None]) + spec[..., None] * np.where(rim_band[..., None], 0.45, 0.08)
    col[groove_band] *= 0.48

    alpha = Image.fromarray((inside.astype(np.uint8) * 255), mode="L").filter(ImageFilter.GaussianBlur(0.8))
    rgb = Image.fromarray((np.clip(col, 0.0, 1.0) * 255).astype(np.uint8), mode="RGB")
    rgba = rgb.convert("RGBA")
    rgba.putalpha(alpha)
    rgba.save(ART / fname, optimize=True)
    print(f"Forged art/{fname}")


def forge_torn_intent_scroll() -> None:
    """Torn dark birch-bark / blood-stained parchment scroll strip exclusively for Enemy Intents."""
    W, H = 360, 72
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    n1 = fbm_noise(H, W, scales=(24, 12, 5, 2), weights=(0.35, 0.3, 0.2, 0.15), seed=88)
    dx = np.minimum(xx, W - 1 - xx)
    dy = np.minimum(yy, H - 1 - yy)

    # Ragged fibrous torn paper/birch contour (distinctly NOT a clasped button!)
    notch = np.abs(yy - H * 0.5) * 0.45
    inside = (dx > (10.0 + notch + (n1 - 0.5) * 18.0)) & (dy > (5.0 + (n1 - 0.5) * 9.5))

    ed = dist_from_mask_edge(inside, max_d=14) / 14.0
    # Warm dark soot-and-blood stained parchment
    base = (
        np.array([0.23, 0.155, 0.125], dtype=np.float32)
        + (n1[..., None] - 0.5) * np.array([0.08, 0.055, 0.04], dtype=np.float32)
    )
    # Dark burnt & bloodied torn edge patina
    burnt = np.array([0.11, 0.045, 0.04], dtype=np.float32)
    col = burnt * (1.0 - ed[..., None]) + base * ed[..., None]
    diff, _ = normal_shade(n1 * 0.4 + ed * 0.6, strength=2.2)
    col *= (0.68 + 0.45 * diff[..., None])

    alpha = Image.fromarray((inside.astype(np.uint8) * 255), mode="L").filter(ImageFilter.GaussianBlur(0.75))
    rgba = Image.fromarray((np.clip(col, 0.0, 1.0) * 255).astype(np.uint8), mode="RGB").convert("RGBA")
    rgba.putalpha(alpha)
    rgba.save(ART / "ui_banner_intent.png", optimize=True)
    print("Forged art/ui_banner_intent.png")


def forge_wooden_panel() -> None:
    """Aged charred-larch wooden kiote board without sterile vector lines."""
    W, H = 640, 440
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    n = fbm_noise(H, W, scales=(48, 20, 8), weights=(0.45, 0.35, 0.2), seed=144)
    dx = np.minimum(xx, W - 1 - xx)
    dy = np.minimum(yy, H - 1 - yy)
    inside = (dx > (6.0 + (n - 0.5) * 6.0)) & (dy > (6.0 + (n - 0.5) * 6.0)) & ((dx + dy) > (24.0 + (n - 0.5) * 8.0))

    ed = dist_from_mask_edge(inside, max_d=22)
    wood = sample_wood_patch(W, H, seed=145) * np.array([0.36, 0.29, 0.23], dtype=np.float32)

    # Subtle vertical plank joints
    for px_x in (160, 320, 480):
        seam = np.exp(-((xx - px_x + (n - 0.5) * 4.0) ** 2) / 3.0)
        wood *= (1.0 - seam[..., None] * 0.45)

    # Carved outer wooden molding & tarnished bronze corner brackets
    molding = (ed > 0) & (ed <= 10.0)
    trench = (ed > 10.0) & (ed <= 14.0)
    corner = ((xx < 52) | (xx > W - 52)) & ((yy < 52) | (yy > H - 52)) & molding

    hmap = wood.mean(axis=2) * 0.35 + np.clip(ed / 16.0, 0.0, 1.0) * 0.4
    hmap[molding] = 0.78 + n[molding] * 0.2
    hmap[trench] = 0.16
    hmap[corner] = 1.05 + n[corner] * 0.2

    diff, spec = normal_shade(hmap, strength=3.2)
    col = wood.copy()
    col[molding] = wood[molding] * 1.45 + np.array([0.09, 0.065, 0.035], dtype=np.float32)
    col[corner] = np.array([0.52, 0.40, 0.21], dtype=np.float32) * (0.7 + 0.5 * n[corner, None])
    col = col * (0.56 + 0.62 * diff[..., None]) + spec[..., None] * np.where(corner[..., None], 0.38, 0.06)
    col[trench] *= 0.44

    alpha = Image.fromarray((inside.astype(np.uint8) * 255), mode="L").filter(ImageFilter.GaussianBlur(0.9))
    rgba = Image.fromarray((np.clip(col, 0.0, 1.0) * 255).astype(np.uint8), mode="RGB").convert("RGBA")
    rgba.putalpha(alpha)
    rgba.save(ART / "ui_panel_wood.png", optimize=True)
    print("Forged art/ui_panel_wood.png")


# ==================== 3. 3D NORMAL-LIT EMBOSSED CRIMSON BEESWAX SEAL ====================
def forge_wax_seal() -> None:
    S = 220
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    cx, cy = S * 0.5, S * 0.5
    ang = np.arctan2(yy - cy, xx - cx)
    r = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2)

    n = fbm_noise(S, S, scales=(28, 14, 6), weights=(0.5, 0.3, 0.2), seed=777)
    # Organic molten wax lobe radius
    outer_r = 88.0 + 5.5 * np.sin(ang * 5.0 + 0.4) + 3.8 * np.cos(ang * 8.0 - 0.9) + (n - 0.5) * 7.5
    inside = r <= outer_r

    # Puffy raised outer wax ridge (r between 62 and outer_r), sunken inner stamp (r < 62)
    ridge_t = np.clip((r - 58.0) / np.maximum(1.0, outer_r - 58.0), 0.0, 1.0)
    ridge_profile = np.maximum(0.0, np.sin(ridge_t * math.pi)) ** 0.75  # Smooth rounded torus bulge!
    inner_bowl = np.clip(1.0 - r / 60.0, 0.0, 1.0) * 0.12

    # Stamped raised brass-impression ring & faint 8-ray orthodox star inside the wax
    stamp_ring = np.exp(-((r - 53.0) ** 2) / 5.5) * 0.34
    stamp_ring2 = np.exp(-((r - 47.0) ** 2) / 3.0) * 0.22
    hmap = np.where(r >= 58.0, ridge_profile * 0.95, 0.18 + inner_bowl + stamp_ring + stamp_ring2) + n * 0.07
    hmap[~inside] = 0.0

    diff, spec = normal_shade(hmap, light_dir=(-0.55, -0.65, 0.55), strength=5.5)
    # Rich subsurface-like beeswax crimson pigment
    wax_deep = np.array([0.34, 0.055, 0.05], dtype=np.float32)
    wax_mid = np.array([0.64, 0.125, 0.105], dtype=np.float32)
    wax_warm = np.array([0.85, 0.26, 0.19], dtype=np.float32)

    col = wax_deep * (1.0 - diff[..., None]) + wax_mid * diff[..., None]
    col += wax_warm * (np.clip(diff - 0.55, 0.0, 1.0)[..., None] * 0.55)
    # Warm waxy sheen highlight on the puffed outer rim
    col += np.array([1.0, 0.80, 0.62], dtype=np.float32) * (spec[..., None] * 0.52)
    # Deep ambient occlusion in the inner stamp trench (r ~ 58)
    ao = 1.0 - 0.42 * np.exp(-((r - 58.5) ** 2) / 14.0)
    col *= ao[..., None]
    # Subtle gold-dust rub on the raised inner stamp ring
    col += np.array([0.45, 0.34, 0.16], dtype=np.float32) * (stamp_ring[..., None] * 0.85)

    alpha = Image.fromarray((inside.astype(np.uint8) * 255), mode="L").filter(ImageFilter.GaussianBlur(0.9))
    rgba = Image.fromarray((np.clip(col, 0.0, 1.0) * 255).astype(np.uint8), mode="RGB").convert("RGBA")
    rgba.putalpha(alpha)
    rgba.save(ART / "ui_wax_seal.png", optimize=True)
    print("Forged art/ui_wax_seal.png")


# ==================== 4. REAL TWISTED 3-PLY CRIMSON THREAD SEAM ====================
def forge_thread_seam() -> None:
    """Realistic coarse crimson linen cross-stitches, needle puncture pits & molten wax drop."""
    W, H = 320, 92
    canvas = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(canvas, "RGBA")

    # Dark jagged crack shadow along center y = H/2
    cy = H // 2
    crack_pts = [(0, cy + 1), (55, cy - 2), (115, cy + 2), (160, cy), (215, cy - 2), (270, cy + 1), (W, cy)]
    draw.line(crack_pts, fill=(6, 4, 4, 235), width=6)
    draw.line([(x, y - 1) for x, y in crack_pts], fill=(48, 22, 18, 140), width=2)

    sh_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sh_draw = ImageDraw.Draw(sh_layer, "RGBA")
    yarn_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    y_draw = ImageDraw.Draw(yarn_layer, "RGBA")

    def draw_yarn_segment(p0, p1):
        sh_draw.line((p0[0] + 2, p0[1] + 4, p1[0] + 2, p1[1] + 4), fill=(4, 2, 2, 165), width=6)
        for px_pt in (p0, p1):
            draw.ellipse((px_pt[0] - 4, px_pt[1] - 4, px_pt[0] + 4, px_pt[1] + 4), fill=(8, 4, 4, 245))
        steps = 22
        for i in range(steps):
            t0 = i / steps
            t1 = (i + 1) / steps
            x0 = p0[0] + (p1[0] - p0[0]) * t0
            y0 = p0[1] + (p1[1] - p0[1]) * t0
            x1 = p0[0] + (p1[0] - p0[0]) * t1
            y1 = p0[1] + (p1[1] - p0[1]) * t1
            twist = 0.70 + 0.30 * math.sin(t0 * math.pi * 7.0)
            r = int(185 * twist + 45)
            g = int(32 * twist + 8)
            b = int(28 * twist + 8)
            y_draw.line((x0, y0, x1, y1), fill=(r, g, b, 255), width=5)
            y_draw.line((x0 - 0.7, y0 - 0.7, x1 - 0.7, y1 - 0.7), fill=(252, 120, 104, 180), width=2)

    # Irregular organic hand-sewn cross & whip stitches
    stitch_centers = [38, 86, 132, 188, 236, 282]
    offsets = [(-9, -15, 11, 16), (-11, -13, 8, 17), (-8, -16, 10, 14), (-10, -14, 9, 16), (-9, -16, 11, 15), (-10, -13, 8, 15)]
    for sx, (dx0, dy0, dx1, dy1) in zip(stitch_centers, offsets):
        draw_yarn_segment((sx + dx0, cy + dy0), (sx + dx1, cy + dy1))
        draw_yarn_segment((sx + dx1 - 2, cy + dy0 + 2), (sx + dx0 + 2, cy + dy1 - 1))

    sh_blur = sh_layer.filter(ImageFilter.GaussianBlur(1.5))
    canvas = Image.alpha_composite(canvas, sh_blur)
    canvas = Image.alpha_composite(canvas, yarn_layer)
    draw = ImageDraw.Draw(canvas, "RGBA")

    # Loose trailing crimson thread tail near center knot
    draw.line([(160, cy), (172, cy + 18), (186, cy + 29), (195, cy + 33)], fill=(155, 28, 24, 230), width=3)

    # Paste a miniature 3D normal-lit wax knot droplet right at center (160, cy)
    seal = Image.open(ART / "ui_wax_seal.png").resize((34, 34), Image.LANCZOS)
    canvas.paste(seal, (160 - 17, cy - 17), seal)

    canvas.save(ART / "ui_seam_stitch.png", optimize=True)
    print("Forged art/ui_seam_stitch.png")


# ==================== 5. TEXTURED WOOD & TARNISHED RIZA CARD FRAMES ====================
def forge_card_frames() -> None:
    """Creates 3 physical wooden icon-board frames (Lik, Iznanka, Phobia) + Cost & Stat hardware."""
    W, H = 260, 380
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)

    # Sample real embossed gilded oklad texture from cards2.jpg cell (0, 3) ("Шестикрылый оклад")
    c2 = Image.open(ART / "cards2.jpg").convert("RGB")
    cw2, ch2 = c2.width // 4, c2.height // 4
    oklad_sample = np.asarray(c2.crop((8, 3 * ch2 + 8, cw2 - 8, 4 * ch2 - 8)).resize((W, H), Image.BICUBIC), dtype=np.float32) / 255.0

    variants = [
        ("ui_frame_lik.png", "lik", 311),
        ("ui_frame_iznanka.png", "iznanka", 312),
        ("ui_frame_phobia.png", "phobia", 313),
    ]

    for fname, kind, seed in variants:
        n = fbm_noise(H, W, scales=(36, 16, 6), weights=(0.45, 0.35, 0.2), seed=seed)
        dx = np.minimum(xx, W - 1 - xx)
        dy = np.minimum(yy, H - 1 - yy)
        inside = (dx > (3.5 + (n - 0.5) * 3.5)) & (dy > (3.5 + (n - 0.5) * 3.5)) & ((dx + dy) > (16.0 + (n - 0.5) * 5.0))
        ed = dist_from_mask_edge(inside, max_d=18)

        # Upper illustration cutout window
        wx0, wx1 = 17, W - 17
        wy0, wy1 = 17, int(H * 0.585)
        in_win = (xx >= wx0) & (xx < wx1) & (yy >= wy0) & (yy < wy1)

        # Nameplate molding bar directly below window
        ny0, ny1 = wy1, wy1 + 40
        in_name = (xx >= 14) & (xx < W - 14) & (yy >= ny0) & (yy < ny1)

        wood = sample_wood_patch(W, H, seed=seed + 10)
        riza_border = (ed > 0) & (ed <= 13.0)
        win_bevel = (~in_win) & (xx >= wx0 - 5) & (xx < wx1 + 5) & (yy >= wy0 - 5) & (yy < wy1 + 5)

        if kind == "lik":
            board_col = wood * np.array([0.34, 0.26, 0.19], dtype=np.float32) + np.array([0.03, 0.02, 0.015], dtype=np.float32)
            metal_col = oklad_sample * np.array([0.92, 0.78, 0.48], dtype=np.float32) * 0.75 + np.array([0.22, 0.17, 0.08], dtype=np.float32)
            name_col = wood * np.array([0.44, 0.33, 0.22], dtype=np.float32)
        elif kind == "iznanka":
            board_col = wood * np.array([0.36, 0.12, 0.15], dtype=np.float32) + np.array([0.05, 0.01, 0.02], dtype=np.float32)
            metal_col = oklad_sample * np.array([0.85, 0.26, 0.32], dtype=np.float32) * 0.72 + np.array([0.22, 0.05, 0.07], dtype=np.float32)
            name_col = wood * np.array([0.48, 0.14, 0.19], dtype=np.float32)
        else:
            board_col = wood * np.array([0.22, 0.29, 0.32], dtype=np.float32) + np.array([0.02, 0.04, 0.05], dtype=np.float32)
            metal_col = oklad_sample * np.array([0.55, 0.72, 0.78], dtype=np.float32) * 0.70 + np.array([0.10, 0.16, 0.19], dtype=np.float32)
            name_col = wood * np.array([0.24, 0.33, 0.36], dtype=np.float32)

        hmap = wood.mean(axis=2) * 0.3 + np.clip(ed / 14.0, 0.0, 1.0) * 0.35
        hmap[riza_border] = 0.85 + oklad_sample.mean(axis=2)[riza_border] * 0.35
        hmap[win_bevel] = 0.92
        hmap[in_name] = 0.62

        # Corner nails
        for cx_n in (14.0, W - 14.0):
            for cy_n in (14.0, H - 14.0, float(wy1)):
                d_n = np.sqrt((xx - cx_n) ** 2 + (yy - cy_n) ** 2)
                nail = d_n < 4.2
                hmap[nail] = 1.25
                riza_border = riza_border | nail

        diff, spec = normal_shade(hmap, strength=3.6)
        col = board_col.copy()
        col = np.where(in_name[..., None], name_col, col)
        col = np.where((riza_border | win_bevel)[..., None], metal_col, col)
        col = col * (0.54 + 0.66 * diff[..., None]) + spec[..., None] * np.where((riza_border | win_bevel)[..., None], 0.36, 0.06)

        # Dark groove around nameplate
        groove = (xx >= 14) & (xx < W - 14) & ((np.abs(yy - ny0) < 2.0) | (np.abs(yy - ny1) < 2.0))
        col[groove] *= 0.38

        # Build alpha: outer cut + transparent art window with soft inner cast shadow!
        a_np = inside.astype(np.float32) * 255.0
        for y in range(wy0, wy1):
            for x in range(wx0, wx1):
                d_in = min(x - wx0, wx1 - 1 - x, y - wy0, wy1 - 1 - y)
                if d_in >= 7:
                    a_np[y, x] = 0.0
                else:
                    # Inner shadow falling from wooden frame onto the painting!
                    col[y, x] = np.array([0.02, 0.015, 0.01], dtype=np.float32)
                    a_np[y, x] = (1.0 - d_in / 7.0) * 215.0

        alpha = Image.fromarray(np.clip(a_np, 0, 255).astype(np.uint8), mode="L")
        rgba = Image.fromarray((np.clip(col, 0.0, 1.0) * 255).astype(np.uint8), mode="RGB").convert("RGBA")
        rgba.putalpha(alpha)
        rgba.save(ART / fname, optimize=True)
        print(f"Forged art/{fname}")

    # Forge thick 3D hammered brass Cost Medallion (80x80)
    S = 80
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    n = fbm_noise(S, S, scales=(16, 8, 4), weights=(0.5, 0.3, 0.2), seed=505)
    md = np.abs(xx - S * 0.5) + np.abs(yy - S * 0.5)
    rad = 34.0 + (n - 0.5) * 2.5
    ins = md <= rad
    rim_m = ins & (md >= rad - 8.5)
    hm = np.where(rim_m, 0.95 + n * 0.2, 0.35 + n * 0.08)
    hm[~ins] = 0.0
    diff, spec = normal_shade(hm, strength=4.2)
    c_body = np.array([0.16, 0.11, 0.08], dtype=np.float32)
    c_brass = np.array([0.74, 0.57, 0.29], dtype=np.float32) * (0.75 + 0.4 * n[..., None])
    col = np.where(rim_m[..., None], c_brass, c_body)
    col = col * (0.55 + 0.65 * diff[..., None]) + spec[..., None] * np.where(rim_m[..., None], 0.48, 0.1)
    rgba = Image.fromarray((np.clip(col, 0.0, 1.0) * 255).astype(np.uint8), mode="RGB").convert("RGBA")
    rgba.putalpha(Image.fromarray((ins.astype(np.uint8) * 255), mode="L").filter(ImageFilter.GaussianBlur(0.6)))
    rgba.save(ART / "ui_cost_medallion.png", optimize=True)

    # Forge recessed iron-and-brass Stat Plate (160x52)
    SW, SH = 160, 52
    yy, xx = np.mgrid[0:SH, 0:SW].astype(np.float32)
    n = fbm_noise(SH, SW, scales=(16, 6), weights=(0.6, 0.4), seed=606)
    dx = np.minimum(xx, SW - 1 - xx)
    dy = np.minimum(yy, SH - 1 - yy)
    ins = (dx > 2.5) & (dy > 2.5) & ((dx + dy) > 10.0)
    ed = dist_from_mask_edge(ins, max_d=10)
    rim_s = (ed > 0) & (ed <= 4.0)
    hm = np.where(rim_s, 0.85 + n * 0.15, 0.22 + n * 0.08)
    diff, spec = normal_shade(hm, strength=3.0)
    col = np.where(
        rim_s[..., None],
        np.array([0.54, 0.42, 0.23], dtype=np.float32),
        np.array([0.09, 0.07, 0.055], dtype=np.float32),
    )
    col = col * (0.58 + 0.58 * diff[..., None]) + spec[..., None] * 0.22
    rgba = Image.fromarray((np.clip(col, 0.0, 1.0) * 255).astype(np.uint8), mode="RGB").convert("RGBA")
    rgba.putalpha(Image.fromarray((ins.astype(np.uint8) * 255), mode="L").filter(ImageFilter.GaussianBlur(0.5)))
    rgba.save(ART / "ui_stat_plate.png", optimize=True)
    print("Forged art/ui_cost_medallion.png and art/ui_stat_plate.png")


# ==================== 6. 16 RELIEF METAL/TEMPERA ICONS & DIEGETIC TABLE PROPS ====================
def forge_relief_icons_and_props() -> None:
    """Builds 4x4 (512x512) 3D normal-lit embossed metal/enamel icons + extracts painted Candle & Black-Water Bowl props."""
    CELL = 128
    sheet = Image.new("RGBA", (CELL * 4, CELL * 4), (0, 0, 0, 0))

    # Icon mask drawers on a 128x128 canvas -> converted to 3D normal-lit relief enamel/metal!
    icons_spec = [
        # (col, row, name, rgb_tint)
        (0, 0, "heart", (0.82, 0.20, 0.18)),
        (1, 0, "ward", (0.52, 0.72, 0.80)),
        (2, 0, "sword", (0.82, 0.76, 0.68)),
        (3, 0, "will", (0.95, 0.74, 0.30)),
        (0, 1, "candle", (0.92, 0.72, 0.34)),
        (1, 1, "mirror", (0.56, 0.74, 0.82)),
        (2, 1, "bell", (0.78, 0.62, 0.33)),
        (3, 1, "thread", (0.88, 0.24, 0.22)),
        (0, 2, "blight", (0.50, 0.76, 0.44)),
        (1, 2, "burn", (0.95, 0.54, 0.20)),
        (2, 2, "daze", (0.76, 0.60, 0.88)),
        (3, 2, "silver", (0.84, 0.82, 0.76)),
        (0, 3, "deck", (0.76, 0.60, 0.34)),
        (1, 3, "eye", (0.86, 0.72, 0.42)),
        (2, 3, "oklad", (0.88, 0.71, 0.36)),
        (3, 3, "skull", (0.78, 0.73, 0.65)),
    ]

    for col, row, name, tint in icons_spec:
        m_img = Image.new("L", (CELL, CELL), 0)
        d = ImageDraw.Draw(m_img)
        if name == "heart":
            d.ellipse((22, 24, 68, 70), fill=255)
            d.ellipse((60, 24, 106, 70), fill=255)
            d.polygon([(23, 54), (105, 54), (64, 108)], fill=255)
        elif name == "ward":
            d.polygon([(64, 14), (104, 30), (98, 76), (64, 112), (30, 76), (24, 30)], fill=255)
            d.line((64, 30, 64, 94), fill=110, width=8)
            d.line((42, 54, 86, 54), fill=110, width=8)
        elif name == "sword":
            d.polygon([(104, 18), (84, 24), (36, 72), (48, 84), (96, 36)], fill=255)
            d.polygon([(26, 60), (60, 94), (52, 102), (18, 68)], fill=220)
            d.polygon([(34, 82), (18, 98), (26, 106), (42, 90)], fill=200)
        elif name == "will":
            d.polygon([(64, 12), (92, 58), (82, 98), (64, 112), (46, 98), (36, 58)], fill=255)
            d.polygon([(64, 38), (78, 68), (64, 96), (50, 68)], fill=170)
        elif name == "candle":
            d.rounded_rectangle((46, 50, 82, 112), radius=5, fill=240)
            d.polygon([(64, 12), (80, 36), (64, 46), (48, 36)], fill=255)
        elif name == "mirror":
            d.ellipse((30, 16, 98, 104), fill=255)
            d.ellipse((42, 30, 86, 90), fill=95)
            d.ellipse((55, 51, 73, 69), fill=245)
        elif name == "bell":
            d.polygon([(48, 24), (80, 24), (100, 88), (28, 88)], fill=255)
            d.rectangle((22, 84, 106, 95), fill=255)
            d.ellipse((54, 94, 74, 114), fill=235)
        elif name == "thread":
            d.line((24, 104, 102, 22), fill=240, width=11)
            d.arc((24, 26, 104, 98), start=15, end=275, fill=255, width=10)
        elif name == "blight":
            d.ellipse((44, 18, 84, 58), fill=255)
            d.ellipse((20, 54, 58, 92), fill=245)
            d.ellipse((70, 54, 108, 92), fill=245)
            d.line((64, 54, 64, 110), fill=220, width=9)
        elif name == "burn":
            d.polygon([(66, 12), (98, 56), (90, 96), (64, 112), (34, 94), (30, 54), (50, 66)], fill=255)
        elif name == "daze":
            pts = []
            for i in range(16):
                ang = i * math.pi / 8.0
                rad = 48 if i % 2 == 0 else 22
                pts.append((64 + math.cos(ang) * rad, 64 + math.sin(ang) * rad))
            d.polygon(pts, fill=255)
        elif name == "silver":
            d.ellipse((24, 28, 104, 100), fill=255)
            d.ellipse((36, 40, 92, 88), fill=150)
            d.polygon([(64, 44), (74, 64), (64, 84), (54, 64)], fill=255)
        elif name == "deck":
            d.rounded_rectangle((36, 18, 98, 100), radius=6, fill=255)
            d.rounded_rectangle((24, 30, 86, 112), radius=6, fill=215)
            d.line((55, 48, 55, 92), fill=110, width=7)
            d.line((38, 66, 72, 66), fill=110, width=7)
        elif name == "eye":
            d.polygon([(14, 64), (44, 34), (84, 34), (114, 64), (84, 94), (44, 94)], fill=255)
            d.ellipse((46, 46, 82, 82), fill=110)
            d.ellipse((56, 56, 72, 72), fill=255)
        elif name == "oklad":
            pts = []
            for i in range(16):
                ang = i * math.pi / 8.0
                rad = 50 if i % 4 == 0 else (32 if i % 2 == 0 else 16)
                pts.append((64 + math.cos(ang) * rad, 64 + math.sin(ang) * rad))
            d.polygon(pts, fill=255)
        else:
            d.ellipse((30, 22, 98, 86), fill=255)
            d.rectangle((44, 76, 84, 106), fill=240)
            d.ellipse((40, 46, 56, 62), fill=60)
            d.ellipse((72, 46, 88, 62), fill=60)

        mask_blur = m_img.filter(ImageFilter.GaussianBlur(2.4))
        m_np = np.asarray(mask_blur, dtype=np.float32) / 255.0
        ins = np.asarray(m_img, dtype=np.uint8) > 40
        ed = dist_from_mask_edge(ins, max_d=14) / 14.0
        n = fbm_noise(CELL, CELL, scales=(16, 6), weights=(0.6, 0.4), seed=900 + col * 4 + row)

        hmap = m_np * 0.55 + ed * 0.55 + n * 0.12
        diff, spec = normal_shade(hmap, strength=4.5)
        base_c = np.array(tint, dtype=np.float32) * (0.72 + 0.42 * n[..., None])
        # Tarnished brass outer rim around every relief icon so they feel forged in the same workshop!
        rim_zone = ins & (ed < 0.24)
        brass = np.array([0.72, 0.56, 0.30], dtype=np.float32)
        col_np = np.where(rim_zone[..., None], brass * 0.65 + base_c * 0.35, base_c)
        col_np = col_np * (0.48 + 0.72 * diff[..., None]) + spec[..., None] * 0.46

        alpha = Image.fromarray((ins.astype(np.uint8) * 255), mode="L").filter(ImageFilter.GaussianBlur(0.8))
        icon_rgba = Image.fromarray((np.clip(col_np, 0.0, 1.0) * 255).astype(np.uint8), mode="RGB").convert("RGBA")
        icon_rgba.putalpha(alpha)
        sheet.paste(icon_rgba, (col * CELL, row * CELL), icon_rgba)

    sheet.save(ART / "ui_icons.png", optimize=True)
    print("Forged art/ui_icons.png (16 3D relief icons)")

    # Extract genuine painted Beeswax Candle & Black-Water Chalice/Bowl props from cards1.jpg!
    c1 = Image.open(ART / "cards1.jpg").convert("RGB")
    cw, ch = c1.width // 4, c1.height // 4

    # Cell (2, 0) in cards1.jpg is the melting yellow beeswax candle in an iron candlestick!
    candle_cell = c1.crop((2 * cw + 10, 10, 3 * cw - 10, ch - 10)).resize((180, 180), Image.LANCZOS)
    # Soft vignette oval alpha so it blends naturally onto the dark wooden table corner
    yy, xx = np.mgrid[0:180, 0:180].astype(np.float32)
    c_np = np.asarray(candle_cell, dtype=np.float32) / 255.0
    lum = c_np.max(axis=2)
    rad_d = np.sqrt(((xx - 90.0) / 76.0) ** 2 + ((yy - 96.0) / 82.0) ** 2)
    a_c = np.clip((1.08 - rad_d) * 2.2, 0.0, 1.0) * np.clip((lum - 0.07) * 5.2, 0.0, 1.0)
    c_rgba = candle_cell.convert("RGBA")
    c_rgba.putalpha(Image.fromarray((a_c * 255).astype(np.uint8), mode="L").filter(ImageFilter.GaussianBlur(1.4)))
    c_rgba.save(ART / "ui_prop_candle.png", optimize=True)

    # Cell (0, 3) in cards1.jpg is the tarnished silver chalice brimming with black mirror-water!
    bowl_cell = c1.crop((10, 3 * ch + 10, cw - 10, 4 * ch - 10)).resize((180, 180), Image.LANCZOS)
    b_np = np.asarray(bowl_cell, dtype=np.float32) / 255.0
    lum_b = b_np.max(axis=2)
    rad_b = np.sqrt(((xx - 90.0) / 76.0) ** 2 + ((yy - 94.0) / 82.0) ** 2)
    a_b = np.clip((1.08 - rad_b) * 2.2, 0.0, 1.0) * np.clip((lum_b - 0.08) * 5.0, 0.0, 1.0)
    b_rgba = bowl_cell.convert("RGBA")
    b_rgba.putalpha(Image.fromarray((a_b * 255).astype(np.uint8), mode="L").filter(ImageFilter.GaussianBlur(1.4)))
    b_rgba.save(ART / "ui_prop_bowl.png", optimize=True)
    print("Extracted painted diegetic props: ui_prop_candle.png & ui_prop_bowl.png")


if __name__ == "__main__":
    build_trail_map_if_needed()
    forge_button_plaque("ui_btn_crimson.png", crimson_lacquer=True)
    forge_button_plaque("ui_btn_wood.png", crimson_lacquer=False)
    forge_torn_intent_scroll()
    forge_wooden_panel()
    forge_wax_seal()
    forge_thread_seam()
    forge_card_frames()
    forge_relief_icons_and_props()
    print("ALL NORTHERN FOLK-HORROR UI KIT TEXTURES FORGED!")
