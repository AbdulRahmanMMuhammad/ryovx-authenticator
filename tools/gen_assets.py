import base64, io, os, sys
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
RES = os.path.join(ROOT, "android", "app", "src", "main", "res")
TURQUOISE = (25, 225, 225)
ICON_BG = (5, 8, 10, 255)


def mask():
    raw = base64.b64decode("".join(open(os.path.join(HERE, "logo_mask.b64")).read().split()))
    return Image.open(io.BytesIO(raw)).convert("L")


def with_lock(alpha):
    k = 4
    big = alpha.resize((alpha.width * k, alpha.height * k), Image.LANCZOS)
    d = ImageDraw.Draw(big)
    u = 1.45 * k
    cx = cy = 256 * k

    def v(n):
        return int(n * u)

    d.ellipse((cx - 78 * k, cy - 78 * k, cx + 78 * k, cy + 78 * k), fill=0)
    w = v(7)
    top = cy - v(2)
    d.rounded_rectangle((cx - v(31), top, cx + v(31), top + v(46)), radius=v(9), outline=255, width=w)
    sw = v(38)
    d.arc((cx - sw // 2, top - v(36), cx + sw // 2, top + v(4)), 180, 360, fill=255, width=w)
    d.line((cx - sw // 2, top - v(16), cx - sw // 2, top + v(2)), fill=255, width=w)
    d.line((cx + sw // 2, top - v(16), cx + sw // 2, top + v(2)), fill=255, width=w)
    d.ellipse((cx - v(6), top + v(12), cx + v(6), top + v(24)), fill=255)
    d.rounded_rectangle((cx - v(3), top + v(20), cx + v(3), top + v(36)), radius=v(3), fill=255)
    return big.resize(alpha.size, Image.LANCZOS)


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
    m = mark(with_lock(mask()))
    save(m, "assets", "logo.png")
    cropped = m.crop(m.getbbox())
    save(place(cropped, 432, 0.60, (0, 0, 0, 0)), "android", "app", "src", "main", "res", "drawable-nodpi", "ic_launcher_foreground.png")
    for name, size in (("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)):
        big = place(cropped, size * 4, 0.80, ICON_BG).resize((size, size), Image.LANCZOS)
        save(big, "android", "app", "src", "main", "res", "mipmap-" + name, "ic_launcher.png")


if __name__ == "__main__":
    sys.exit(main())
