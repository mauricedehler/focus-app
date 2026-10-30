#!/usr/bin/env python3
"""Reproducible build of the FOCUS breathwork landscapes (V9, docs/IMAGE_CREDITS.md).

Downloads the two original photographs from Wikimedia Commons, verifies their SHA-1 against the Commons file pages,
cuts one portrait section (full image height, aspect 1320:2868 = iPhone 18 Pro Max) around the Matterhorn and its
reflection, scales it to 1320 x 2868 px and saves it as JPEG. Nothing else is changed: no colour filter, no
retouching, no generative content, no distortion. Darkening for readability is NOT baked in – the app adds it as a
layer at runtime.

Licence: both originals are CC BY-SA 4.0. The adapted files (crop + scale) are therefore also CC BY-SA 4.0; the JPEG
comment records title, author, source, licence and the change.

Usage (Pillow required):  python3 design/landscapes/make_breath_landscapes.py
"""
import hashlib
import io
import pathlib
import urllib.request

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "Sources/FocusUI/Resources"
SIZE = (1320, 2868)
USER_AGENT = {"User-Agent": "FocusApp-asset-build/1.0 (mauricedehler@icloud.com)"}

LANDSCAPES = {
    "sunrise": {
        "title": "Sunrise on the Matterhorn",
        "author": "Jean Schmitt",
        "page": "https://commons.wikimedia.org/wiki/File:Sunrise_on_the_Matterhorn.jpg",
        "original": "https://upload.wikimedia.org/wikipedia/commons/c/c2/Sunrise_on_the_Matterhorn.jpg",
        "sha1": "dd2493e32ff7edf221a15455e317448015247230",
        "size": (6016, 4016),
        "center_x": 0.50,
    },
    "sunset": {
        "title": "Matterhorn reflecting in Stellisee at sunset",
        "author": "Giles Laurent",
        "page": "https://commons.wikimedia.org/wiki/File:043_Matterhorn_reflecting_in_Stellisee_at_sunset_Photo_by_Giles_Laurent.jpg",
        "original": "https://upload.wikimedia.org/wikipedia/commons/c/c4/043_Matterhorn_reflecting_in_Stellisee_at_sunset_Photo_by_Giles_Laurent.jpg",
        "sha1": "72d9783b9b99227cdd2a4f6a89c1697019dfa271",
        "size": (6877, 4585),
        "center_x": 0.50,
    },
}


def build(name: str, spec: dict) -> None:
    data = urllib.request.urlopen(urllib.request.Request(spec["original"], headers=USER_AGENT), timeout=120).read()
    digest = hashlib.sha1(data).hexdigest()
    if digest != spec["sha1"]:
        raise SystemExit(f"{name}: SHA-1 {digest} does not match the Commons file page ({spec['sha1']})")
    image = Image.open(io.BytesIO(data)).convert("RGB")
    if image.size != spec["size"]:
        raise SystemExit(f"{name}: unexpected size {image.size}")
    width, height = image.size
    crop_width = round(height * SIZE[0] / SIZE[1])                  # full height, iPhone portrait aspect
    left = round(min(max(0, spec["center_x"] * width - crop_width / 2), width - crop_width))
    portrait = image.crop((left, 0, left + crop_width, height)).resize(SIZE, Image.LANCZOS)
    comment = (f"\"{spec['title']}\" by {spec['author']}, Wikimedia Commons ({spec['page']}), CC BY-SA 4.0 "
               f"(https://creativecommons.org/licenses/by-sa/4.0/). Changes: portrait crop ({crop_width}x{height} px at "
               f"x={left}) scaled to {SIZE[0]}x{SIZE[1]} px for FOCUS; adapted file licensed CC BY-SA 4.0.")
    target = OUT / f"breath-landscape-{name}.jpg"
    portrait.save(target, "JPEG", quality=82, optimize=True, progressive=True, comment=comment.encode("utf-8"))
    print(f"{name}: crop {crop_width}x{height} at x={left} -> {target.relative_to(ROOT)} ({target.stat().st_size // 1024} KB)")


if __name__ == "__main__":
    for name, spec in LANDSCAPES.items():
        build(name, spec)
