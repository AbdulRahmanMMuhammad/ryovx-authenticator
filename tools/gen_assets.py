import base64, io, os, sys
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
RES = os.path.join(ROOT, "android", "app", "src", "main", "res")
TURQUOISE = (25, 225, 225)
ICON_BG = (5, 8, 10, 255)


def mask():
    raw = base64.b64decode("".join(open(os.path.join(HERE, "logo_mask.b64")).read().split()))
    return Image.open(io.BytesIO(raw)).convert("L")


def mark(alpha):
    layer = Image.new("RGBA", alpha.size, TURQUOISE + (0,))
    layer.putalpha(alpha)
    return layer


def place(m, size, fraction, background):
    canvas = Image.new("RGBA", (size, size), background)
    width = int(size * fraction)
    scaled = m.resize((width, int(width * m.height / m.width)), Image.LANCZOS)
    canvas.alpha_composite(scaled, ((size - scaled.width) // 2, (size - scaled.height) // 2))
    return canvas


def save(img, *parts):
    path = os.path.join(ROOT, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path, optimize=True)
    print(path)


def main():
    m = mark(mask())
    save(m, "assets", "logo.png")
    cropped = m.crop(m.getbbox())
    save(place(cropped, 432, 0.60, (0, 0, 0, 0)), "android", "app", "src", "main", "res", "drawable-nodpi", "ic_launcher_foreground.png")
    for name, size in (("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)):
        big = place(cropped, size * 4, 0.80, ICON_BG).resize((size, size), Image.LANCZOS)
        save(big, "android", "app", "src", "main", "res", "mipmap-" + name, "ic_launcher.png")


if __name__ == "__main__":
    sys.exit(main())
