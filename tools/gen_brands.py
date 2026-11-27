import base64, hashlib, json, os, re, subprocess, sys, tempfile, tarfile
import pymupdf
from PIL import Image

VERSION = '16.38.1'
INTEGRITY = 'sha512-q4JnGp1cgeASp4jzEsmSh/7BD/e2y7aYO8XST+QBEvOJ5wzZ/9WRmKsI+QUwkfPUSiXC+sfh2+QetD38zl3N0g=='
SIZE = 96
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'assets', 'brands')
EXTRA = {
    'x': ['twitter'],
    'google': ['gmail', 'google account'],
    'epicgames': ['epic games'],
    'playstation': ['sony', 'psn'],
    'digitalocean': ['digital ocean'],
    'protonmail': ['proton mail'],
    'icloud': ['apple id'],
    'facebook': ['meta'],
}
GENERIC = set('''mail home box one bit arc bun ada ant pay work note notes mobile cloud social news app apps team chat video
music game games shop store bank money wallet login account secure vpn email web data file files link page pages post search
find go my the new air art sky sun star blue red green gold open free fast easy smart simple super plus pro max mini lite
core base hub lab labs works studio cloud tech net online service services system systems group global world digital media
live play pass key id auth code dev docs doc sign cash card credit coin coins trade market shop shopping food drive photo
photos map maps call talk meet fit health car cars bike travel trip flight flights hotel hotels job jobs tv radio book books'''.split())

def fetch(tmp):
    subprocess.run(['npm', 'pack', 'simple-icons@' + VERSION, '--silent'], cwd=tmp, check=True, stdout=subprocess.DEVNULL)
    tgz = os.path.join(tmp, 'simple-icons-%s.tgz' % VERSION)
    digest = 'sha512-' + base64.b64encode(hashlib.sha512(open(tgz, 'rb').read()).digest()).decode()
    if digest != INTEGRITY:
        raise SystemExit('integrity mismatch for simple-icons ' + VERSION)
    with tarfile.open(tgz) as t:
        t.extractall(tmp, filter='data')
    return os.path.join(tmp, 'package')

def norm(s):
    return re.sub(r'[^a-z0-9]+', ' ', s.lower()).strip()

def main():
    src = sys.argv[1] if len(sys.argv) > 1 else None
    tmp = tempfile.mkdtemp()
    pkg = src or fetch(tmp)
    data = json.load(open(os.path.join(pkg, 'data', 'simple-icons.json')))
    os.makedirs(OUT, exist_ok=True)
    for f in os.listdir(OUT):
        if f.endswith('.png'):
            os.remove(os.path.join(OUT, f))
    rows = []
    for e in sorted(data, key=lambda x: x['slug']):
        s = e['slug']
        p = os.path.join(pkg, 'icons', s + '.svg')
        if not os.path.exists(p):
            continue
        svg = open(p).read().replace('<path ', '<path fill="#fff" ')
        try:
            pg = pymupdf.open(stream=svg.encode(), filetype='svg')[0]
            z = SIZE / max(pg.rect.width, pg.rect.height)
            pix = pg.get_pixmap(matrix=pymupdf.Matrix(z, z), alpha=True)
            a = Image.frombytes('RGBA', (pix.width, pix.height), pix.samples).getchannel('A')
            Image.merge('LA', (Image.new('L', a.size, 255), a)).save(os.path.join(OUT, s + '.png'), optimize=True)
        except Exception as ex:
            print('skip', s, ex)
            continue
        names = {norm(e['title']), norm(s)} | {norm(x) for x in EXTRA.get(s, [])} | {norm(a) for a in e.get('aliases', {}).get('aka', [])}
        names = sorted(n for n in names if n)
        rows.append((s, e['hex'], names))
    lines = ['const List<(String, int, List<String>)> brandData = [']
    for s, h, n in rows:
        lines.append("  ('%s', 0xFF%s, [%s])," % (s, h, ', '.join("'%s'" % x for x in n)))
    lines.append('];')
    lines.append('')
    lines.append('const Set<String> brandGeneric = {%s};' % ', '.join("'%s'" % g for g in sorted(GENERIC)))
    open(os.path.join(ROOT, 'lib', 'utils', 'BrandsData.utils.dart'), 'w').write('\n'.join(lines) + '\n')
    lic = open(os.path.join(pkg, 'LICENSE.md')).read()
    open(os.path.join(OUT, 'LICENSE-simple-icons.md'), 'w').write(lic)
    open(os.path.join(OUT, 'COVERAGE.md'), 'w').write(
        'Simple Icons %s (CC0 1.0). %d glyphs, rendered as white 96 px masks and tinted at runtime.\n'
        'Names without a glyph use a coloured initial tile. Brand names and logos belong to their owners; no trademark clearance is claimed.\n' % (VERSION, len(rows)))
    print(len(rows))

main()
