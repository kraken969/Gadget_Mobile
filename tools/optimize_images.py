#!/usr/bin/env python3
"""Resize + convert product photos to WebP for the app.

Usage (from the project root):
    pip install pillow
    python tools/optimize_images.py

Put your ORIGINAL photos in assets/images_src/ (not bundled in the app), named
after the product id, e.g. iphone-18-pro-max.jpg, iphone-18-pro-max-2.png.
The script writes web-ready files to assets/images/ (bundled):
  - longest side capped at 1200 px (cards decode at 480 px, detail at 900 px)
  - WebP, quality 80, transparency kept
Typical result: 1-3 MB originals become 40-150 KB files.
"""
from pathlib import Path
from PIL import Image, ImageOps

SRC = Path("assets/images_src")
DST = Path("assets/images")
MAX_SIDE = 1200
QUALITY = 80
EXTS = {".jpg", ".jpeg", ".png", ".webp", ".bmp", ".tif", ".tiff"}

def main() -> None:
    SRC.mkdir(parents=True, exist_ok=True)
    DST.mkdir(parents=True, exist_ok=True)
    files = [p for p in sorted(SRC.iterdir()) if p.suffix.lower() in EXTS]
    if not files:
        print(f"No images found in {SRC}/ - copy your originals there first.")
        return
    for p in files:
        img = ImageOps.exif_transpose(Image.open(p))
        img.thumbnail((MAX_SIDE, MAX_SIDE), Image.LANCZOS)
        if img.mode not in ("RGB", "RGBA"):
            img = img.convert("RGBA" if "A" in img.getbands() else "RGB")
        out = DST / (p.stem + ".webp")
        img.save(out, "WEBP", quality=QUALITY, method=6)
        print(f"{p.name:40s} {p.stat().st_size/1024:7.0f} KB -> {out.name} {out.stat().st_size/1024:6.0f} KB")

if __name__ == "__main__":
    main()
