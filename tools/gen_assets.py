import os
import math, os, sys
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'build', 'brand')
TURQ = (0x40, 0xE0, 0xD0, 255)
BG = (0x0B, 0x12, 0x20, 255)
WHITE = (255, 255, 255, 255)
SS = 4

# mark geometry in a 108 unit adaptive space, centered at (54,54)
# approved mark (same ratios as the splash ring, radius 53 -> R): clockwise ring, 304 deg sweep, opening faces +x (toward the v), 3 stars in a row
K = 24.0 / 53.0
R, STK = 24.0, 13.0 * K
A0, A1 = 28.0, 332.0   # arc runs clockwise (increasing screen angle) from A0 to A1
HEAD_W, HEAD_H = 22.0 * K, 24.0 * K
STAR_R, STAR_IN = 11.5 * K, 0.45
STAR_DX, STAR_DY = 26.0 * K, 3.0 * K

def pt(a, r, c=(54, 54)):
    return (c[0] + r * math.cos(math.radians(a)), c[1] + r * math.sin(math.radians(a)))

def arc_points(n=160):
    return [pt(A0 + (A1 - A0) * i / n, R) for i in range(n + 1)]

def head_poly():
    e = pt(A1, R)
    a = math.radians(A1)
    d = (-math.sin(a), math.cos(a))
    p = (-d[1], d[0])
    tip = (e[0] + d[0] * HEAD_H * 0.62, e[1] + d[1] * HEAD_H * 0.62)
    b = (e[0] - d[0] * HEAD_H * 0.38, e[1] - d[1] * HEAD_H * 0.38)
    return [tip, (b[0] + p[0] * HEAD_W / 2, b[1] + p[1] * HEAD_W / 2), (b[0] - p[0] * HEAD_W / 2, b[1] - p[1] * HEAD_W / 2)]

def star_poly(c, r, inner):
    pts = []
    for i in range(10):
        rr = r if i % 2 == 0 else r * inner
        a = -90 + i * 36
        pts.append((c[0] + rr * math.cos(math.radians(a)), c[1] + rr * math.sin(math.radians(a))))
    return pts

def stars():
    return [star_poly((54 + i * STAR_DX, 54 + STAR_DY), STAR_R, STAR_IN) for i in (-1, 0, 1)]

def draw_mark(d, k, ox, oy, color):
    f = lambda p: ((p[0] * k) + ox, (p[1] * k) + oy)
    n = 240
    outer = [f(pt(A0 + (A1 - A0) * i / n, R + STK / 2)) for i in range(n + 1)]
    inner = [f(pt(A0 + (A1 - A0) * i / n, R - STK / 2)) for i in range(n + 1)][::-1]
    d.polygon(outer + inner, fill=color)
    r = STK * k / 2
    a = f(pt(A0, R))
    d.ellipse([a[0] - r, a[1] - r, a[0] + r, a[1] + r], fill=color)
    d.polygon([f(p) for p in head_poly()], fill=color)
    for s in stars():
        d.polygon([f(p) for p in s], fill=color)

def render_notif(size):
    global STK, STAR_R, STAR_DX, HEAD_W, HEAD_H, R
    old = (STK, STAR_R, STAR_DX, HEAD_W, HEAD_H, R)
    STK, STAR_R, STAR_DX, HEAD_W, HEAD_H, R = 8.6, 6.4, 13.4, 20.0, 22.0, 26.0
    try:
        return render(size, 'mono', 1.0, WHITE)
    finally:
        STK, STAR_R, STAR_DX, HEAD_W, HEAD_H, R = old

def render(size, kind, mark_scale=1.0, color=TURQ):
    """kind: fg (transparent), bg, mono, full (bg + mark)"""
    S = size * SS
    img = Image.new('RGBA', (S, S), BG if kind in ('bg', 'full') else (0, 0, 0, 0))
    if kind == 'bg':
        return img.resize((size, size), Image.LANCZOS)
    d = ImageDraw.Draw(img)
    k = S / 108.0 * mark_scale
    off = S * (1 - mark_scale) / 2
    draw_mark(d, k, off, off, color if kind != 'full' else TURQ)
    return img.resize((size, size), Image.LANCZOS)

def mask(size, shape):
    S = size * SS
    m = Image.new('L', (S, S), 0)
    d = ImageDraw.Draw(m)
    if shape == 'circle':
        d.ellipse([0, 0, S - 1, S - 1], fill=255)
    elif shape == 'rounded':
        d.rounded_rectangle([0, 0, S - 1, S - 1], radius=int(S * 0.22), fill=255)
    elif shape == 'squircle':
        pts = []
        for i in range(720):
            t = 2 * math.pi * i / 720
            c, s = math.cos(t), math.sin(t)
            x = math.copysign(abs(c) ** (2 / 4.0), c); y = math.copysign(abs(s) ** (2 / 4.0), s)
            pts.append((S / 2 + x * (S - 1) / 2, S / 2 + y * (S - 1) / 2))
        d.polygon(pts, fill=255)
    elif shape == 'square':
        d.rectangle([0, 0, S - 1, S - 1], fill=255)
    return m.resize((size, size), Image.LANCZOS)

def shaped(size, shape, scale=1.2):
    base = render(size, 'full', scale)
    out = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    out.paste(base, (0, 0), mask(size, shape))
    return out

def save(img, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path, optimize=True)

dens = {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}
for n, m in dens.items():
    r = f'{OUT}/android/res/mipmap-{n}/'
    save(render(int(108 * m), 'fg', 0.78), r + 'ic_launcher_foreground.png')
    save(render(int(108 * m), 'mono', 0.78, (255, 255, 255, 255)), r + 'ic_launcher_monochrome.png')
    save(render(int(108 * m), 'bg'), r + 'ic_launcher_background.png')
    save(shaped(int(48 * m), 'circle', 1.35), r + 'ic_launcher.png')
    save(shaped(int(48 * m), 'circle', 1.35), r + 'ic_launcher_round.png')
    save(render_notif(int(24 * m)), f'{OUT}/android/res/drawable-{n}/ic_stat_ryovx.png')
save(shaped(512, 'square', 1.2), f'{OUT}/playstore/ic_launcher_512_fullbleed.png')
save(shaped(512, 'rounded', 1.2), f'{OUT}/playstore/ic_launcher_512_rounded_preview.png')
for sh in ('circle', 'squircle', 'rounded', 'square'):
    save(shaped(512, sh), f'{OUT}/shapes/ic_launcher_{sh}_512.png')
save(render(1024, 'fg', 1.0), f'{OUT}/mark/ryovx_mark_turquoise_1024.png')
save(render(1024, 'mono', 1.0, WHITE), f'{OUT}/mark/ryovx_mark_white_1024.png')
save(render(1024, 'mono', 1.0, (0, 0, 0, 255)), f'{OUT}/mark/ryovx_mark_black_1024.png')

# adaptive xml
xml = f'{OUT}/android/res/mipmap-anydpi-v26/'
os.makedirs(xml, exist_ok=True)
body = '''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome"/>
</adaptive-icon>
'''
open(xml + 'ic_launcher.xml', 'w').write(body)
open(xml + 'ic_launcher_round.xml', 'w').write(body)

# svg originals
def f2(v): return '%.2f' % v
def path_d(pts, close=True):
    return 'M' + ' L'.join(f'{f2(x)} {f2(y)}' for x, y in pts) + (' Z' if close else '')
s0, s1 = pt(A0, R), pt(A1, R)
def svg_mark_body(col):
    g = f'<path d="M{f2(s0[0])} {f2(s0[1])} A{R} {R} 0 1 1 {f2(s1[0])} {f2(s1[1])}" fill="none" stroke="{col}" stroke-width="{STK}" stroke-linecap="round"/>\n'
    g += f'<path d="{path_d(head_poly())}" fill="{col}"/>\n'
    for s in stars():
        g += f'<path d="{path_d(s)}" fill="{col}"/>\n'
    return g
def wrap(vb, inner, extra=''):
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{vb}" width="{vb.split()[2]}" height="{vb.split()[3]}">\n{extra}{inner}</svg>\n'
os.makedirs(f'{OUT}/svg', exist_ok=True)
open(f'{OUT}/svg/ryovx_mark.svg', 'w').write(wrap('0 0 108 108', svg_mark_body('#40E0D0')))
open(f'{OUT}/svg/ic_launcher_foreground.svg', 'w').write(wrap('0 0 108 108', '<g transform="translate(54 54) scale(1.0) translate(-54 -54)">\n' + svg_mark_body('#40E0D0') + '</g>\n'))
open(f'{OUT}/svg/ic_launcher_background.svg', 'w').write(wrap('0 0 108 108', '<rect width="108" height="108" fill="#0B1220"/>\n'))
open(f'{OUT}/svg/ic_launcher_monochrome.svg', 'w').write(wrap('0 0 108 108', '<g transform="translate(54 54) scale(1.0) translate(-54 -54)">\n' + svg_mark_body('#000000') + '</g>\n'))
open(f'{OUT}/svg/ic_stat_ryovx_24.svg', 'w').write(wrap('0 0 108 108', '<g transform="translate(54 54) scale(0.95) translate(-54 -54)">\n' + svg_mark_body('#FFFFFF') + '</g>\n'))

# android vector drawables (path data, same geometry)
vd = lambda col, w=108: f'''<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="{w}dp" android:height="{w}dp" android:viewportWidth="108" android:viewportHeight="108">
    <path android:strokeColor="{col}" android:strokeWidth="{STK}" android:strokeLineCap="round" android:pathData="M{f2(s0[0])},{f2(s0[1])} A{R},{R} 0 1,1 {f2(s1[0])},{f2(s1[1])}"/>
    <path android:fillColor="{col}" android:pathData="{path_d(head_poly())}"/>
''' + ''.join(f'    <path android:fillColor="{col}" android:pathData="{path_d(s)}"/>\n' for s in stars()) + '</vector>\n'
os.makedirs(f'{OUT}/android/res/drawable', exist_ok=True)
open(f'{OUT}/android/res/drawable/ryovx_mark_vector.xml', 'w').write(vd('#FF40E0D0'))

# shapes sheet
sheet = Image.new('RGBA', (4 * 256 + 50, 306), (40, 40, 44, 255))
for i, sh in enumerate(('circle', 'squircle', 'rounded', 'square')):
    sheet.paste(shaped(256, sh), (10 + i * 266, 25), shaped(256, sh))
save(sheet, f'{OUT}/shapes/launcher_shapes_preview.png')
print('ok')

import shutil
res = os.path.join(ROOT, 'android', 'app', 'src', 'main', 'res')
for n in dens:
    d = os.path.join(res, f'drawable-{n}')
    os.makedirs(d, exist_ok=True)
    shutil.copy(f'{OUT}/android/res/drawable-{n}/ic_stat_ryovx.png', d)
shutil.copy(f'{OUT}/android/res/drawable/ryovx_mark_vector.xml', os.path.join(res, 'drawable'))
icon = os.path.join(ROOT, 'assets', 'icon')
os.makedirs(icon, exist_ok=True)
save(render(1024, 'fg', 1.3), os.path.join(icon, 'foreground.png'))
save(render(1024, 'mono', 1.3, (255, 255, 255, 255)), os.path.join(icon, 'mono.png'))
save(shaped(1024, 'circle', 1.45), os.path.join(icon, 'legacy.png'))
