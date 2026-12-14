#!/usr/bin/env python3
"""Generates Khatty app icons and launch splash assets for Android and iOS
from assets/mascot/qalloum_default.svg.

Run from the repository root:
  python3 tool/generate_icons.py
"""
import json
import subprocess
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
MASCOT_SVG = ROOT / "assets/mascot/qalloum_default.svg"

# Khatty palette
BG_OUTER = (0x2F, 0x73, 0xDA)  # KhattyColors.primary
BG_INNER = (0xFD, 0xF9, 0xF3)  # KhattyColors.creamBg
RING_GOLD = (0xFF, 0xC8, 0x3D)  # KhattyColors.star


def render_svg_png(svg_path: Path, size: int) -> Image.Image:
    with tempfile.NamedTemporaryFile(suffix=".png", delete=False) as tmp:
        out = Path(tmp.name)
    try:
        subprocess.run(
            [
                "rsvg-convert",
                "-w",
                str(size),
                "-h",
                str(size),
                "--keep-aspect-ratio",
                str(svg_path),
                "-o",
                str(out),
            ],
            check=True,
        )
        return Image.open(out).convert("RGBA")
    finally:
        out.unlink(missing_ok=True)


def build_master_icon(size: int = 1024) -> Image.Image:
    """Square opaque 1024x1024 icon (no transparency for App Store compliance)."""
    img = Image.new("RGB", (size, size), BG_OUTER)
    draw = ImageDraw.Draw(img)

    # Warm cream inner circle with golden ring
    pad = int(size * 0.11)
    ring_w = max(4, int(size * 0.025))
    draw.ellipse(
        [pad, pad, size - pad, size - pad],
        fill=BG_INNER,
        outline=RING_GOLD,
        width=ring_w,
    )

    mascot_box = int(size * 0.66)
    mascot = render_svg_png(MASCOT_SVG, mascot_box)
    mx = (size - mascot.width) // 2
    my = (size - mascot.height) // 2 + int(size * 0.015)
    img.paste(mascot, (mx, my), mascot)
    return img


def build_splash_logo(size: int = 384) -> Image.Image:
    """Transparent Qalloum emblem centered on Khatty cream splash screen."""
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    pad = int(size * 0.06)
    draw.ellipse(
        [pad, pad, size - pad, size - pad],
        fill=(0xE6, 0xEF, 0xFD, 255),
        outline=(0xFF, 0xC8, 0x3D, 255),
        width=max(3, int(size * 0.025)),
    )
    mascot = render_svg_png(MASCOT_SVG, int(size * 0.72))
    mx = (size - mascot.width) // 2
    my = (size - mascot.height) // 2 + int(size * 0.015)
    img.paste(mascot, (mx, my), mascot)
    return img


def main() -> None:
    master = build_master_icon(1024)
    splash = build_splash_logo(384)

    # Android launcher icons & splash logos
    android_res = ROOT / "android/app/src/main/res"
    android_sizes = {
        "mipmap-mdpi": (48, 96),
        "mipmap-hdpi": (72, 144),
        "mipmap-xhdpi": (96, 192),
        "mipmap-xxhdpi": (144, 288),
        "mipmap-xxxhdpi": (192, 384),
    }
    for folder, (icon_px, splash_px) in android_sizes.items():
        d = android_res / folder
        d.mkdir(parents=True, exist_ok=True)
        master.resize((icon_px, icon_px), Image.Resampling.LANCZOS).save(
            d / "ic_launcher.png"
        )
        splash.resize((splash_px, splash_px), Image.Resampling.LANCZOS).save(
            d / "launch_image.png"
        )

    # iOS AppIcon.appiconset from Contents.json
    ios_icon_dir = ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset"
    contents = json.loads((ios_icon_dir / "Contents.json").read_text())
    for entry in contents["images"]:
        filename = entry["filename"]
        base_size = float(entry["size"].split("x")[0])
        scale = int(entry["scale"].rstrip("x"))
        px = round(base_size * scale)
        master.resize((px, px), Image.Resampling.LANCZOS).save(
            ios_icon_dir / filename
        )

    # iOS LaunchImage
    ios_launch_dir = ROOT / "ios/Runner/Assets.xcassets/LaunchImage.imageset"
    if ios_launch_dir.exists():
        for name, px in [
            ("LaunchImage.png", 160),
            ("LaunchImage@2x.png", 320),
            ("LaunchImage@3x.png", 480),
        ]:
            splash.resize((px, px), Image.Resampling.LANCZOS).save(
                ios_launch_dir / name
            )

    print("Generated Android and iOS Khatty icons and launch images.")


if __name__ == "__main__":
    main()
