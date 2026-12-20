#!/usr/bin/env python3
from pathlib import Path
from PIL import Image, ImageDraw

SRC = Path("Assets")
DST = SRC / "IconLayers"
DST.mkdir(exist_ok=True)

FILES = {
    "Cadran clair, Greenwich, 2027-03-20@10-10.png": "dial-light.png",
    "Cadran sombre, Greenwich, 2027-03-20@10-10.png": "dial-dark.png",
}

for name, out in FILES.items():
    im = Image.open(SRC / name).convert("RGBA")
    w, h = im.size
    print(name, im.size, "coin (2,2) :", im.getpixel((2, 2)))
    ss = 4
    mask = Image.new("L", (w * ss, h * ss), 0)
    ImageDraw.Draw(mask).ellipse((0, 0, w * ss - 1, h * ss - 1), fill=255)
    im.putalpha(mask.resize((w, h), Image.LANCZOS))
    im.save(DST / out)
    print("  →", DST / out)
