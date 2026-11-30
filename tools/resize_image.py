#!/usr/bin/env python3
"""Close small dark seams, then resize to 160 x 120 with sharp edges and padding.

Usage: python3 tools/resize_image.py input.png output.png
Requires Pillow: python3 -m pip install Pillow
"""

from __future__ import annotations

import argparse
from pathlib import Path

try:
    from PIL import Image, ImageOps
except ModuleNotFoundError:
    raise SystemExit("Pillow is required. Install it with: python3 -m pip install Pillow")

WIDTH = 160
HEIGHT = 120


def close_small_gaps(image: Image.Image, max_gap: int) -> Image.Image:
    """Fill narrow dark seams bounded by identical colors, without blending."""
    if max_gap == 0:
        return image
    image = image.copy()
    pixels = image.load()
    for vertical in (False, True):
        length, count = (image.height, image.width) if vertical else image.size
        for line_index in range(count):
            def point(offset: int) -> tuple[int, int]:
                return (line_index, offset) if vertical else (offset, line_index)

            # Read each line before filling so newly copied pixels cannot
            # extend the search and bridge a gap wider than max_gap.
            line = [pixels[point(offset)] for offset in range(length)]
            for start in range(1, length):
                color = line[start - 1]
                if line[start] == color or not any(color[:3]):
                    continue
                for end in range(start, min(length, start + max_gap + 1)):
                    candidate = line[end]
                    if candidate == color:
                        for offset in range(start, end):
                            pixels[point(offset)] = color
                        break
                    # Only replace darker pixels, including the dark borders
                    # around the squares. Keep alpha and other colors intact.
                    if candidate[3:] != color[3:] or any(
                        value > bound for value, bound in zip(candidate[:3], color[:3])
                    ):
                        break
    return image


def resize_image(image: Image.Image, max_gap: int = 5) -> Image.Image:
    """Fit an image, then extend its boundary pixels to fill the output."""
    image = ImageOps.exif_transpose(image)
    # Resolve palette transparency before resizing; paste without a mask so
    # alpha values are copied exactly rather than blended with the canvas.
    mode = "RGBA" if "A" in image.getbands() or "transparency" in image.info else "RGB"
    image = image.convert(mode)
    if max_gap < 0:
        raise ValueError("gap size must be zero or greater")
    image = close_small_gaps(image, max_gap)
    scale = min(WIDTH / image.width, HEIGHT / image.height)
    width = max(1, min(WIDTH, round(image.width * scale)))
    height = max(1, min(HEIGHT, round(image.height * scale)))
    resized = image.resize((width, height), resample=Image.Resampling.NEAREST)

    left = (WIDTH - width) // 2
    top = (HEIGHT - height) // 2
    right = left + width
    bottom = top + height
    output = Image.new(mode, (WIDTH, HEIGHT))
    output.paste(resized, (left, top))

    # First extend columns, then extend the completed rows. This also fills
    # the corners with the nearest corner pixel, without averaging colors.
    if left:
        edge = resized.crop((0, 0, 1, height))
        output.paste(edge.resize((left, height), Image.Resampling.NEAREST), (0, top))
    if right < WIDTH:
        edge = resized.crop((width - 1, 0, width, height))
        output.paste(edge.resize((WIDTH - right, height), Image.Resampling.NEAREST), (right, top))
    if top:
        edge = output.crop((0, top, WIDTH, top + 1))
        output.paste(edge.resize((WIDTH, top), Image.Resampling.NEAREST), (0, 0))
    if bottom < HEIGHT:
        edge = output.crop((0, bottom - 1, WIDTH, bottom))
        output.paste(edge.resize((WIDTH, HEIGHT - bottom), Image.Resampling.NEAREST), (0, bottom))

    return output


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path, help="Input image path")
    parser.add_argument("output", type=Path, help="Output PNG path (.png)")
    parser.add_argument(
        "--close-gaps", type=int, default=5, metavar="PIXELS",
        help="Fill dark seams up to this many source pixels wide (default: 5; 0 disables)",
    )
    args = parser.parse_args()

    try:
        if args.output.suffix.lower() != ".png":
            raise ValueError("output must have a .png extension")
        if args.input.resolve() == args.output.resolve() or (
            args.output.exists() and args.input.samefile(args.output)
        ):
            raise ValueError("input and output must be different files")
        with Image.open(args.input) as image:
            output = resize_image(image, args.close_gaps)
        output.save(args.output, format="PNG")
    except (OSError, ValueError) as error:
        parser.exit(1, f"Error: {error}\n")

    print(f"Saved {WIDTH} x {HEIGHT} image to {args.output}")


if __name__ == "__main__":
    main()
