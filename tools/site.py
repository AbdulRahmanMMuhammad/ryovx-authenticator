import html, os, shutil

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DOCS = os.path.join(ROOT, 'docs')
OUT = os.path.join(ROOT, 'site')
LANGS = [('en', 'English', 'ltr'), ('ar', 'العربية', 'rtl'), ('ja', '日本語', 'ltr'), ('zh', '中文', 'ltr'), ('ru', 'Русский', 'ltr')]
TITLES = {'eula': 'End User License Agreement', 'privacy': 'Privacy Policy'}
repo = os.environ.get('GITHUB_REPOSITORY', 'ryovx/ryovx-authenticator')

def fill(s):
    return s.replace('{{REPO}}', repo)

def legal(kind):
    tabs = ''.join('<a href="#%s">%s</a>' % (c, n) for c, n, _ in LANGS)
    secs = []
    for c, n, d in LANGS:
        text = open(os.path.join(ROOT, 'legal', '%s-%s.md' % (kind, c)), encoding='utf-8').read()
        body = html.escape(text.replace('# ', '', 2) if text.startswith('# ') else text)
        secs.append('<section id="%s" lang="%s" dir="%s"><p>%s</p></section>' % (c, c, d, body))
    return '''<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>%s - Ryovx Authenticator</title><link rel="icon" href="mark.svg" type="image/svg+xml"><link rel="stylesheet" href="style.css"></head>
<body><header class="nav"><a class="brand" href="./"><img src="mark.svg" alt="" width="32" height="32"><span>Ryovx Authenticator</span></a><nav><a href="./">Home</a><a href="eula.html">EULA</a><a href="privacy.html">Privacy</a></nav></header>
<main class="legal"><h1>%s</h1><p class="warn">The non-English texts are unreviewed machine translations. Contact: <a href="https://wa.me/@MsgRyovx">WhatsApp</a></p><div class="tabs">%s</div>%s</main></body></html>
''' % (TITLES[kind], TITLES[kind], tabs, ''.join(secs))

shutil.rmtree(OUT, ignore_errors=True)
os.makedirs(OUT)
for f in os.listdir(DOCS):
    p = os.path.join(DOCS, f)
    if f.endswith('.html'):
        open(os.path.join(OUT, f), 'w', encoding='utf-8').write(fill(open(p, encoding='utf-8').read()))
    else:
        shutil.copy(p, OUT)
for k in TITLES:
    open(os.path.join(OUT, k + '.html'), 'w', encoding='utf-8').write(legal(k))
open(os.path.join(OUT, '.nojekyll'), 'w').write('')
print('ok')
