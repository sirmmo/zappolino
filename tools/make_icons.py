#!/usr/bin/env python3
"""Draws the app icons (a wooden bucket with iron hoops, between Bologna's and Modena's colours):
python3 tools/make_icons.py   (needs Pillow). Writes web/icons/*.png and icon.png (Godot's)."""
import os
from PIL import Image, ImageDraw
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "web", "icons")
os.makedirs(OUT, exist_ok=True)

def draw(size, maskable=False):
    s = 4 * size
    img = Image.new("RGBA", (s, s), (42, 29, 18, 255))
    d = ImageDraw.Draw(img)
    pad = int(s * (0.16 if maskable else 0.06))
    # Two halves: Bologna (white, red cross) and Modena (gold, blue cross), as a backdrop.
    d.rounded_rectangle([pad, pad, s - pad, s - pad], radius=int(s * 0.12), fill=(242, 239, 230))
    d.rounded_rectangle([s // 2, pad, s - pad, s - pad], radius=int(s * 0.12), fill=(243, 194, 37))
    d.rectangle([s // 2, pad, s // 2 + int(s * 0.12), s - pad], fill=(243, 194, 37))
    cw = int(s * 0.07)
    d.rectangle([pad, s * 0.40 - cw, s // 2, s * 0.40 + cw], fill=(196, 26, 26))
    d.rectangle([s // 2, s * 0.40 - cw, s - pad, s * 0.40 + cw], fill=(31, 64, 143))
    # The bucket.
    top, bot = s * 0.30, s * 0.80
    l0, r0 = s * 0.27, s * 0.73
    l1, r1 = s * 0.34, s * 0.66
    d.polygon([(l0, top), (r0, top), (r1, bot), (l1, bot)], fill=(176, 125, 74), outline=(60, 38, 20))
    for k in range(1, 5):
        x0 = l0 + (l1 - l0) * 0 + (r0 - l0) * k / 5
        x1 = l1 + (r1 - l1) * k / 5
        d.line([(x0, top), (x1, bot)], fill=(120, 80, 45), width=max(1, s // 120))
    for t in (0.12, 0.5, 0.88):
        y = top + (bot - top) * t
        xl = l0 + (l1 - l0) * t
        xr = r0 + (r1 - r0) * t
        d.line([(xl, y), (xr, y)], fill=(45, 45, 50), width=max(2, s // 40))
    d.ellipse([l0, top - s * 0.04, r0, top + s * 0.04], fill=(70, 90, 100), outline=(60, 38, 20), width=max(1, s // 100))
    d.arc([l0 + s * 0.02, top - s * 0.25, r0 - s * 0.02, top + s * 0.15], 190, 350, fill=(45, 45, 50), width=max(2, s // 45))
    return img.resize((size, size), Image.LANCZOS)

for name, size, mask in [("icon-192.png", 192, False), ("icon-512.png", 512, False), ("maskable-512.png", 512, True),
                         ("apple-touch-icon.png", 180, True), ("favicon-32.png", 32, False)]:
    draw(size, mask).save(os.path.join(OUT, name))
draw(256).save(os.path.join(ROOT, "icon.png"))
print("icons written")
