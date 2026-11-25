import json,os,subprocess,re
b=os.path.dirname(os.path.abspath(__file__))
src=os.path.join(b,'brands_src')
root=os.path.dirname(b)
data={e['slug']:e for e in json.load(open(os.path.join(src,'data.json')))}
extra={'x':['twitter'],'google':['gmail','google account'],'microsoft':['outlook','office 365','microsoft 365','azure'],'amazon':['aws','amazon web services'],'facebook':['meta'],'epicgames':['epic games'],'playstation':['sony','psn'],'digitalocean':['digital ocean'],'protonmail':['proton mail'],'icloud':['apple id'],'openai':['chatgpt']}
rows=[]
for f in sorted(os.listdir(src)):
    if not f.endswith('.svg'):continue
    s=f[:-4]
    e=data.get(s)
    if not e:
        raise SystemExit('source without data entry: '+s)
    out=os.path.join(root,'assets','brands',s+'.png')
    svg=open(os.path.join(src,f)).read().replace('<path ','<path fill="#fff" ')
    try:
        import fitz
        doc=fitz.open(stream=svg.encode(),filetype='svg')
        pg=doc[0]
        z=96/max(pg.rect.width,pg.rect.height)
        pix=pg.get_pixmap(matrix=fitz.Matrix(z,z),alpha=True)
        pix.save(out)
    except Exception as ex:
        print('skip',s,ex)
        continue
    names={e['title'].lower(),s}|{x.lower() for x in extra.get(s,[])}|{a.lower() for a in e.get('aliases',{}).get('aka',[])}
    rows.append((s,e['hex'],sorted(names)))
o=['const List<(String, int, List<String>)> brandData = [']
for s,h,n in rows:
    o.append("  ('%s', 0xFF%s, [%s])," % (s,h,', '.join("'%s'"%x.replace("'","") for x in n)))
o.append('];')
open(os.path.join(root,'lib','utils','BrandsData.utils.dart'),'w').write('\n'.join(o)+'\n')
open(os.path.join(root,'assets','brands','COVERAGE.md'),'w').write('Simple Icons 16.38.1 (CC0 1.0). Bundled glyphs: '+', '.join(r[0] for r in rows)+'\nNot bundled: any brand without a glyph here uses a coloured initial tile. Requested glyphs that Simple Icons no longer provides (adobe, amazon, linkedin, microsoft, nintendo, openai, slack, yahoo) are not included and no substitute shapes were drawn. No trademark clearance is claimed.\n')
print(len(rows))
