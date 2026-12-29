# -*- coding: utf-8 -*-
"""把 10 套图标内嵌进 app.js：热更新只替换 JS/CSS，内嵌数据保证旧桌面壳也能立即显示与切换新图标。"""
import os, re, io, base64, json
from PIL import Image
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC=os.path.join(ROOT,'build_assets','appicons')
WEB=os.path.join(ROOT,'web','assets','appicons')
JS=os.path.join(ROOT,'web','assets','payload','app.js')
IDS=['classic','sakura','mint','sky','lavender','midnight','kraft','coffee','pixel','minimal']

def b64img(im, fmt, **kw):
    b=io.BytesIO(); im.save(b, fmt, **kw); return base64.b64encode(b.getvalue()).decode()

art={}; dock={}
for k in IDS:
    im=Image.open(os.path.join(SRC,k+'_1024.png')).convert('RGB').resize((512,512),Image.Resampling.LANCZOS)
    art[k]='data:image/jpeg;base64,'+b64img(im,'JPEG',quality=92,optimize=True)
    d=Image.open(os.path.join(WEB,k+'_dock.png')).convert('RGBA').resize((256,256),Image.Resampling.LANCZOS)
    dock[k]='data:image/png;base64,'+b64img(d,'PNG',optimize=True)

s=open(JS,encoding='utf-8').read()
s=re.sub(r'^const APP_ICON_ART=\{.*?\};\n', '', s, count=1, flags=re.M)
s=re.sub(r'^const APP_ICON_DOCK=\{.*?\};\n', '', s, count=1, flags=re.M)
line='const APP_ICON_ART='+json.dumps(art,separators=(',',':'))+';\nconst APP_ICON_DOCK='+json.dumps(dock,separators=(',',':'))+';\n'
anchor='const APP_ICONS=['
assert anchor in s
s=s.replace(anchor, line+anchor, 1)
open(JS,'w',encoding='utf-8').write(s)
print('embedded art',sum(len(v) for v in art.values())//1024,'KB, dock',sum(len(v) for v in dock.values())//1024,'KB, total',len(s.encode())//1024,'KB')
