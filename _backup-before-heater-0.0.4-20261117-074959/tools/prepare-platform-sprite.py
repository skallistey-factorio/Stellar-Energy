from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image, ImageDraw


def main() -> int:
    if len(sys.argv) != 3:
        print("usage: prepare-platform-sprite.py SOURCE_JPG TARGET_PNG", file=sys.stderr)
        return 2

    source = Path(sys.argv[1])
    target = Path(sys.argv[2])
    image = Image.open(source).convert("RGB")
    if image.size != (1024, 1024):
        raise ValueError(f"expected 1024x1024 source, got {image.size}")

    # The platform occupies the central square of the generated 1024px canvas.
    # Crop that square; do not stretch the source artwork independently on either axis.
    crop_box = (80, 80, 928, 928)
    cropped = image.crop(crop_box)

    # The JPG contains a checkerboard preview background rather than real alpha.
    # Keep the platform and its pipe exits, while making only the rounded outer
    # corners transparent.
    mask = Image.new("L", cropped.size, 0)
    draw = ImageDraw.Draw(mask)
    w, h = cropped.size
    corner = 35
    draw.polygon(
        [
            (corner, 0),
            (w - corner, 0),
            (w - 1, corner),
            (w - 1, h - corner),
            (w - corner, h - 1),
            (corner, h - 1),
            (0, h - corner),
            (0, corner),
        ],
        fill=255,
    )
    cropped.putalpha(mask)
    result = cropped.resize((640, 640), Image.Resampling.LANCZOS)
    target.parent.mkdir(parents=True, exist_ok=True)
    result.save(target, format="PNG", optimize=True)
    print(f"saved {target} ({result.width}x{result.height}, {result.mode})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
