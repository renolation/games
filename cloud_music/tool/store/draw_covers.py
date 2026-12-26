"""Vẽ 8 bìa album tự đặt cho ảnh cửa hàng. python3 draw_covers.py <thư mục ra>

6 bìa đầu là bản nét của test/screens/covers: hình chỉ có vài màu phẳng nên
phóng to từng màu rồi chọn màu trội, mép không bị nhòe.
"""
import math
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

OUT = Path(sys.argv[1])
SOURCE = Path(__file__).parents[2] / "test/screens/covers"
SIZE, BIG = 800, 1600


def sharpen(path):
    small = Image.open(path).convert("RGB")
    counts = sorted(small.getcolors(1 << 20), reverse=True)
    colours = []
    for count, colour in counts:
        far = all(sum(abs(a - b) for a, b in zip(colour, c)) > 60 for c in colours)
        if far and count > 150:
            colours.append(colour)
    best, result = None, Image.new("RGB", (BIG, BIG), colours[0])
    for colour in colours:
        diff = ImageChops.difference(small, Image.new("RGB", small.size, colour))
        r, g, b = diff.split()
        near = ImageChops.add(ImageChops.add(r, g), b).point(lambda v: 255 - min(255, v))
        near = near.resize((BIG, BIG), Image.BICUBIC)
        if best is None:
            best = near
            continue
        mask = ImageChops.subtract(near, best).point(lambda v: 255 if v else 0)
        result.paste(colour, mask=mask)
        best = ImageChops.lighter(best, near)
    return result


def ridge():
    image = Image.new("RGB", (BIG, BIG), "#F6E3C5")
    draw = ImageDraw.Draw(image)
    draw.ellipse((980, 240, 1300, 560), fill="#E4572E")
    for top, colour, shift in ((760, "#5BA199", 0), (980, "#2B6F6B", 420), (1220, "#143F43", 160)):
        points = [(-shift + i * 400, top + (0 if i % 2 else 300)) for i in range(8)]
        draw.polygon([*points, (BIG + 900, BIG), (-900, BIG)], fill=colour)
    return image


def signal():
    image = Image.new("RGB", (BIG, BIG), "#1F1B3A")
    draw = ImageDraw.Draw(image)
    for i in range(9):
        height = 260 + 900 * abs(math.sin(i * 0.9 + 0.5))
        x = 170 + i * 146
        colour = "#FF7A9A" if i % 3 else "#FFD166"
        draw.rounded_rectangle((x, 800 - height / 2, x + 84, 800 + height / 2), 42, fill=colour)
    return image


OUT.mkdir(parents=True, exist_ok=True)
images = {p.stem: sharpen(p) for p in SOURCE.glob("*.png")} | {"ridge": ridge(), "signal": signal()}
for name, image in images.items():
    image.resize((SIZE, SIZE), Image.LANCZOS).save(OUT / f"{name}.png")
