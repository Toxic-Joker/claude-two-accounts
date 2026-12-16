#!/usr/bin/env python3
"""Make a menu icon for an extra Claude account: the installed app's own icon, recolored, with a badge.

    python3 tools/make-account-icon.py <source.png> <out.png|out.ico> <account name> [hex color]

<source.png> is the app's icon on this computer:
  Linux    /usr/share/icons/hicolor/256x256/apps/claude-desktop.png
  Windows  <Store package folder>\\assets\\Square44x44Logo.targetsize-256.png
The icon is generated on your machine from that file; this repo ships no copy of the logo.

The badge shows the account name ("2", "3", or the first letter of a word like "work").
Without a color, numbers 2-9 get a fixed palette and names get a color picked from their letters.
Needs Pillow (pip install pillow). Exit code 3 means Pillow is missing, so installers can fall back.
"""
import hashlib
import os
import sys

try:
    from PIL import Image, ImageDraw, ImageFont
except ImportError:
    print("make-account-icon: Pillow is not installed (pip install pillow)", file=sys.stderr)
    sys.exit(3)

# Distinct from Claude's orange. Accounts 2..9, in order.
PALETTE = ["2F6FDE", "179A63", "7C4DDB", "0E8C9A", "C2417F", "4B5563", "A16207", "4338CA"]


def color_for(name):
    if name.isdigit() and 2 <= int(name) <= 9:
        return PALETTE[int(name) - 2]
    return PALETTE[hashlib.sha256(name.encode()).digest()[0] % len(PALETTE)]


def badge_text(name):
    return name if len(name) <= 2 else name[0].upper()


def load_font(size):
    for path in (
        "C:/Windows/Fonts/segoeuib.ttf",
        "C:/Windows/Fonts/arialbd.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
        "/usr/share/fonts/dejavu/DejaVuSans-Bold.ttf",
        "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf",
        "/System/Library/Fonts/Supplemental/Arial Bold.ttf",
    ):
        if os.path.exists(path):
            return ImageFont.truetype(path, size)
    try:
        return ImageFont.load_default(size=size)  # Pillow 10.1+
    except TypeError:
        return ImageFont.load_default()


def make(src, out, name, color=None):
    hexc = (color or color_for(name)).lstrip("#")
    tile = tuple(int(hexc[i:i + 2], 16) for i in (0, 2, 4))

    img = Image.open(src).convert("RGBA").resize((256, 256), Image.LANCZOS)
    px = img.load()
    for y in range(256):
        shade = 1.08 - 0.16 * y / 255  # light at the top, darker at the bottom
        base = tuple(min(255, int(c * shade)) for c in tile)
        for x in range(256):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            sat = (max(r, g, b) - min(r, g, b)) / 255  # colored tile ~0.6, white burst ~0
            m = max(0.0, min(1.0, 1 - sat / 0.55))      # 1 = burst, 0 = tile
            px[x, y] = tuple(int(base[i] * (1 - m) + 255 * m) for i in range(3)) + (a,)

    # Badge, bottom right: white disc with a dark ring, text in the tile color.
    label = badge_text(name)
    d = ImageDraw.Draw(img)
    cx, cy, rad = 172, 172, 64
    ring = tuple(int(c * 0.55) for c in tile) + (255,)
    d.ellipse((cx - rad - 6, cy - rad - 6, cx + rad + 6, cy + rad + 6), fill=ring)
    d.ellipse((cx - rad, cy - rad, cx + rad, cy + rad), fill=(255, 255, 255, 255))
    font = load_font(112 if len(label) == 1 else 72)
    d.text((cx, cy + 2), label, font=font, fill=tile + (255,), anchor="mm")

    if out.lower().endswith(".ico"):
        img.save(out, sizes=[(s, s) for s in (16, 20, 24, 32, 40, 48, 64, 128, 256)])
    else:
        img.save(out)
    print("wrote", out)


if __name__ == "__main__":
    if len(sys.argv) not in (4, 5):
        print(__doc__, file=sys.stderr)
        sys.exit(2)
    make(*sys.argv[1:5])
