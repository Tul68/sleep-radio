#!/usr/bin/env python3
"""Generate original store artwork for Sleep Radio (MIT, 2026 18247)."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
STORE = ROOT / "store"
STORE.mkdir(exist_ok=True)

BG_TOP = (13, 18, 36)
BG_BOTTOM = (28, 36, 72)
AMBER = (244, 200, 137)
COOL = (155, 180, 255)
TEXT = (240, 243, 255)
MUTED = (156, 169, 206)

FONT_ZH = Path("C:/Windows/Fonts/msyhbd.ttc")
FONT_EN = Path("C:/Windows/Fonts/segoeuib.ttf")


def gradient(w: int, h: int) -> Image.Image:
    img = Image.new("RGB", (w, h))
    draw = ImageDraw.Draw(img)
    for y in range(h):
        t = y / max(1, h - 1)
        color = tuple(int(a + (b - a) * t) for a, b in zip(BG_TOP, BG_BOTTOM))
        draw.line([(0, y), (w, y)], fill=color)
    return img


def glow_layer(size, center, radius, color, alpha=110):
    layer = Image.new("RGBA", size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    cx, cy = center
    d.ellipse((cx - radius, cy - radius, cx + radius, cy + radius),
              fill=(*color, alpha))
    return layer.filter(ImageFilter.GaussianBlur(radius * 0.45))


def crescent(layer, center, radius):
    """Draw a warm crescent moon on an RGBA layer using a subtractive mask."""
    cx, cy = center
    mask = Image.new("L", layer.size, 0)
    md = ImageDraw.Draw(mask)
    md.ellipse((cx - radius, cy - radius, cx + radius, cy + radius), fill=255)
    cut = radius * 0.42
    md.ellipse((cx - radius + cut, cy - radius - cut * 0.35,
                cx + radius + cut, cy + radius - cut * 0.35), fill=0)
    moon = Image.new("RGBA", layer.size, (*AMBER, 255))
    layer.paste(moon, (0, 0), mask)
    return layer


def waves(layer, center, radii, color, width, start=-42, end=48):
    d = ImageDraw.Draw(layer)
    cx, cy = center
    for r in radii:
        d.arc((cx - r, cy - r, cx + r, cy + r),
              start=start, end=end, fill=(*color, 220), width=width)


def stars(layer, w, h, seed_points):
    d = ImageDraw.Draw(layer)
    for x, y, r in seed_points:
        d.ellipse((x - r, y - r, x + r, y + r), fill=(*TEXT, 190))


def font(path: Path, size: int):
    return ImageFont.truetype(str(path), size) if path.exists() else ImageFont.load_default()


def make_icon():
    s = 1024
    base = gradient(s, s).convert("RGBA")
    base.alpha_composite(glow_layer((s, s), (s * 0.46, s * 0.44), 330, AMBER, 85))
    base.alpha_composite(glow_layer((s, s), (s * 0.58, s * 0.62), 380, COOL, 55))
    overlay = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    crescent(overlay, (s * 0.44, s * 0.44), 205)
    waves(overlay, (s * 0.44, s * 0.44), [310, 375, 440], COOL, 18)
    stars(overlay, s, s, [
        (160, 180, 7), (840, 210, 6), (790, 780, 8),
        (210, 820, 5), (900, 560, 5), (110, 520, 4),
    ])
    base.alpha_composite(overlay)
    base.convert("RGB").resize((512, 512), Image.Resampling.LANCZOS).save(
        STORE / "icon.png", optimize=True)


def make_cover():
    w, h = 1920, 1080
    base = gradient(w, h).convert("RGBA")
    base.alpha_composite(glow_layer((w, h), (1370, 470), 430, AMBER, 90))
    base.alpha_composite(glow_layer((w, h), (1420, 620), 520, COOL, 55))
    overlay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    crescent(overlay, (1370, 470), 235)
    waves(overlay, (1370, 470), [350, 435, 520, 605], COOL, 16)
    stars(overlay, w, h, [
        (360, 170, 7), (760, 240, 5), (1080, 140, 6),
        (1780, 220, 6), (1680, 860, 7), (1120, 900, 5),
        (220, 880, 5), (960, 780, 4),
    ])
    d = ImageDraw.Draw(overlay)
    d.text((180, 320), "睡眠电台", font=font(FONT_ZH, 136), fill=(*TEXT, 255))
    d.text((188, 495), "SLEEP RADIO", font=font(FONT_EN, 66), fill=(*AMBER, 255))
    d.rounded_rectangle((186, 610, 760, 682), radius=36,
                        fill=(*COOL, 40), outline=(*COOL, 130), width=3)
    d.text((220, 624), "助眠  ·  网络收音机",
           font=font(FONT_ZH, 34), fill=(*MUTED, 255))
    base.alpha_composite(overlay)
    base.convert("RGB").save(STORE / "cover.png", optimize=True)


def make_pattern():
    s = 512
    layer = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for r in [110, 170, 230]:
        d.arc((256 - r, 256 - r, 256 + r, 256 + r),
              start=200, end=340, fill=(*COOL, 26), width=3)
    for x, y in [(64, 78), (420, 120), (90, 400), (450, 440), (256, 40)]:
        d.ellipse((x - 3, y - 3, x + 3, y + 3), fill=(*AMBER, 32))
    layer.save(STORE / "pattern.png", optimize=True)


if __name__ == "__main__":
    make_icon()
    make_cover()
    make_pattern()
    print("Generated icon.png, cover.png, pattern.png")
