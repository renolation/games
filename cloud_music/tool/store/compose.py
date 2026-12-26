"""Ghép ảnh cửa hàng từ ảnh màn hình. python3 compose.py <ảnh màn hình> <thư mục images ra>"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

SHOTS, OUT = Path(sys.argv[1]), Path(sys.argv[2])
APP = Path(__file__).parents[2]
INK, PAPER, ORANGE, MINT = "#121413", "#F5F7F6", "#FF8B5E", "#6FD3A8"
SAND = "#F6E3C5"

# Ảnh, câu ở trên, màu nền, màu chữ. Màn tối nằm trên nền sáng và ngược lại.
SCREENS = [
    ("player", "Your music, on your\nphone or your server", ORANGE, INK),
    ("library", "Your albums,\nlined up on a shelf", INK, PAPER),
    ("lyrics", "Lyrics that move\nwith the song", MINT, INK),
    ("downloads", "Keep albums on your\nphone for offline", "#143A5E", PAPER),
    ("album", "Discs and tracks\nin the right order", "#0F6B4F", PAPER),
    ("search", "Find any album,\nartist or song", "#5B3A9E", PAPER),
    ("connect", "Connects to Navidrome\nand Subsonic", SAND, INK),
]


def font(size, weight=800):
    face = ImageFont.truetype(str(APP / "assets/fonts/Figtree.ttf"), size)
    face.set_variation_by_axes([weight])
    return face


def rounded(image, radius):
    mask = Image.new("L", (image.width * 4, image.height * 4))
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, mask.width - 1, mask.height - 1), radius * 4, fill=255)
    return mask.resize(image.size, Image.LANCZOS)


def screenshot(name, caption, back, ink):
    canvas = Image.new("RGB", (1080, 1920), back)
    draw = ImageDraw.Draw(canvas)
    draw.multiline_text((540, 184), caption, font=font(76), fill=ink, anchor="mm", align="center", spacing=14)
    screen = Image.open(SHOTS / f"{name}.png").convert("RGB")
    assert screen.size == (800, 1530), screen.size
    canvas.paste(screen, (140, 340), rounded(screen, 44))
    return canvas


def tracked(draw, xy, text, face, spacing, fill):
    """Viết chữ có giãn khoảng cách, giữ nguyên kerning của font."""
    x, y = xy
    for i, char in enumerate(text):
        draw.text((x, y), char, font=face, fill=fill, anchor="ls")
        pair = text[i:i + 2]
        x += face.getlength(pair) - face.getlength(pair[1:]) + spacing


def feature():
    """Đĩa than đặt trên kệ, cùng màu và hình với icon (icon.svg)."""
    k = 4
    amber, brown, cream, groove, label = "#F2A33A", "#7A2E12", "#F9E4C8", "#3F4643", "#FF7A45"
    canvas = Image.new("RGB", (1024 * k, 500 * k), amber)
    draw = ImageDraw.Draw(canvas)

    def circle(r, **style):
        draw.ellipse(((748 - r) * k, (338 - r) * k, (748 + r) * k, (338 + r) * k), **style)

    circle(226, fill=INK)
    for r in (198, 170, 142, 114):
        # PIL vẽ viền vào phía trong, nên nới ra nửa bề dày.
        circle(r + 2.5, outline=groove, width=5 * k)
    circle(84, fill=label)
    circle(18, fill=INK)
    # Kệ che nửa dưới của đĩa.
    draw.rectangle((0, 338 * k, 1024 * k, 500 * k), fill=brown)
    for y, width in ((360, 380), (390, 276), (420, 176), (450, 88)):
        draw.rectangle(
            ((748 - width / 2) * k, (y - 7) * k, (748 + width / 2) * k - 1, (y + 7) * k - 1), fill=cream)
    for text, y in (("Renolation", 172), ("Music", 250)):
        tracked(draw, (62 * k, y * k), text, font(78 * k, 850), -2.5 * k, INK)
    draw.text((62 * k, 410 * k), "Play the music you own", font=font(32 * k, 650), fill=cream, anchor="ls")
    return canvas.resize((1024, 500), Image.LANCZOS)


phone = OUT / "phoneScreenshots"
phone.mkdir(parents=True, exist_ok=True)
for i, screen in enumerate(SCREENS, 1):
    screenshot(*screen).save(phone / f"{i:02}-{screen[0]}.png", optimize=True)
feature().save(OUT / "featureGraphic.png", optimize=True)
icon = Image.open(APP / "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png")
icon.convert("RGBA").resize((512, 512), Image.LANCZOS).save(OUT / "icon.png", optimize=True)
