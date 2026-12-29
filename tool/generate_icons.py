"""Generates the WarrantyWallet launcher icon assets.

Usage (from the project root):

    python -m pip install pillow
    python tool/generate_icons.py
    dart run flutter_launcher_icons

Outputs (all 1024 x 1024 PNG):
    assets/icon/app_icon.png               legacy launcher icon
    assets/icon/app_icon_foreground.png    Android adaptive foreground
    assets/icon/app_icon_background.png    Android adaptive background
    assets/icon/app_icon_monochrome.png    Android 13+ themed icon
"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "icon"
SIZE = 1024
SS = 4  # supersampling factor for smooth edges
S = SIZE * SS

GRADIENT_TOP = (30, 136, 229)    # #1E88E5
GRADIENT_BOTTOM = (13, 71, 161)  # #0D47A1
PRIMARY = (21, 101, 192)         # #1565C0


def lerp(a, b, t):
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


def gradient_image(size):
    """Diagonal blue gradient (top-left light to bottom-right deep)."""
    small = 256
    img = Image.new("RGB", (small, small))
    px = img.load()
    for y in range(small):
        for x in range(small):
            t = (x + y) / (2 * (small - 1))
            px[x, y] = lerp(GRADIENT_TOP, GRADIENT_BOTTOM, t)
    return img.resize((size, size), Image.Resampling.BICUBIC).convert("RGBA")


def add_highlight(img, size):
    """Soft translucent glow in the top-left corner."""
    glow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(glow)
    draw.ellipse(
        (-size * 0.22, -size * 0.28, size * 0.55, size * 0.48),
        fill=(255, 255, 255, 46),
    )
    draw.ellipse(
        (size * 0.62, size * 0.66, size * 1.25, size * 1.3),
        fill=(255, 255, 255, 16),
    )
    glow = glow.filter(ImageFilter.GaussianBlur(size * 0.055))
    return Image.alpha_composite(img, glow)


def bezier(p0, p1, p2, steps=28):
    points = []
    for i in range(1, steps + 1):
        t = i / steps
        x = (1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t * t * p2[0]
        y = (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t * t * p2[1]
        points.append((x, y))
    return points


def shield_polygon(cx, cy, w, h):
    """A rounded shield silhouette centred on (cx, cy)."""
    half_w = w / 2
    top = cy - h / 2
    bottom = cy + h / 2
    left_top = (cx - half_w, top + h * 0.10)
    right_top = (cx + half_w, top + h * 0.10)
    right_shoulder = (cx + half_w, cy + h * 0.02)
    left_shoulder = (cx - half_w, cy + h * 0.02)
    tip = (cx, bottom)

    points = []
    # Slightly arched top edge from left to right.
    points.append(left_top)
    points.extend(bezier(left_top, (cx, top - h * 0.05), right_top))
    # Straight right side down to the shoulder.
    points.append(right_shoulder)
    # Curved right flank down to the pointed bottom.
    points.extend(bezier(right_shoulder, (cx + half_w, cy + h * 0.34), tip))
    # Curved left flank back up to the shoulder.
    points.extend(bezier(tip, (cx - half_w, cy + h * 0.34), left_shoulder))
    return points


def check_points(cx, cy, w):
    return [
        (cx - w * 0.25, cy + 0.00 * w),
        (cx - w * 0.06, cy + 0.19 * w),
        (cx + w * 0.27, cy - 0.17 * w),
    ]


def draw_check(draw, points, color, thickness):
    """Thick rounded check mark."""
    draw.line(points, fill=color, width=thickness, joint="curve")
    radius = thickness / 2
    for x, y in points:
        draw.ellipse((x - radius, y - radius, x + radius, y + radius), fill=color)


def shield_layer(size, cx, cy, w, h, check_color=PRIMARY, shadow=False):
    """Renders a white shield with a check mark on a transparent canvas."""
    layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    thickness = max(4, round(w * 0.105))

    if shadow:
        shadow_layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        ImageDraw.Draw(shadow_layer).polygon(
            shield_polygon(cx, cy + h * 0.035, w, h),
            fill=(6, 32, 82, 110),
        )
        shadow_layer = shadow_layer.filter(
            ImageFilter.GaussianBlur(size * 0.018)
        )
        layer = Image.alpha_composite(layer, shadow_layer)
        draw = ImageDraw.Draw(layer)

    draw.polygon(shield_polygon(cx, cy, w, h), fill=(255, 255, 255, 255))
    if check_color is not None:
        draw_check(
            draw,
            check_points(cx, cy + h * 0.015, w),
            check_color + (255,) if len(check_color) == 3 else check_color,
            thickness,
        )
    return layer


def rounded_mask(size, radius):
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, size - 1, size - 1), radius=radius, fill=255
    )
    return mask


def main():
    OUT.mkdir(parents=True, exist_ok=True)

    # ------------------------------------------------------------------
    # Adaptive background: full-bleed gradient (the launcher masks it).
    # ------------------------------------------------------------------
    background = add_highlight(gradient_image(SIZE), SIZE)
    background.convert("RGB").save(OUT / "app_icon_background.png")

    # ------------------------------------------------------------------
    # Adaptive foreground: transparent, shield inside the safe zone.
    # ------------------------------------------------------------------
    foreground_hi = shield_layer(
        S, S / 2, S * 0.50, S * 0.39, S * 0.46, check_color=PRIMARY
    )
    foreground = foreground_hi.resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    foreground.save(OUT / "app_icon_foreground.png")

    # ------------------------------------------------------------------
    # Themed monochrome icon: shield with the check cut out.
    # ------------------------------------------------------------------
    mono_hi = shield_layer(S, S / 2, S * 0.50, S * 0.39, S * 0.46, check_color=None)
    mono_draw = ImageDraw.Draw(mono_hi)
    draw_check(
        mono_draw,
        check_points(S / 2, S * 0.50 + S * 0.46 * 0.015, S * 0.39),
        (0, 0, 0, 0),
        round(S * 0.39 * 0.105),
    )
    mono = mono_hi.resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    mono.save(OUT / "app_icon_monochrome.png")

    # ------------------------------------------------------------------
    # Legacy launcher icon: rounded gradient tile + shield with shadow.
    # ------------------------------------------------------------------
    tile = add_highlight(gradient_image(S), S)
    icon_hi = shield_layer(
        S, S / 2, S * 0.485, S * 0.44, S * 0.52, check_color=PRIMARY, shadow=True
    )
    tile = Image.alpha_composite(tile, icon_hi)
    tile.putalpha(rounded_mask(S, round(S * 0.225)))
    icon = tile.resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    icon.save(OUT / "app_icon.png")

    print("Generated icon assets in", OUT)


if __name__ == "__main__":
    main()
