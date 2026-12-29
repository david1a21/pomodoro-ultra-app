# -*- coding: utf-8 -*-
"""重新设计 10 套应用图标（1024 全幅方形，圆角与 Dock 留白由 make_icons.py 统一处理）。
   前 9 套为独立设计：奶油番茄 / 樱花闹钟 / 薄荷清茶 / 晴空热气球 / 薰衣草夜 / 午夜暖灯 / 复古牛皮 / 咖啡时光 / 像素番茄；
   最后一套 minimal（极简时钟）保留原有番茄时钟造型。"""
import os, subprocess, tempfile
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'build_assets', 'appicons')
WEB = os.path.join(ROOT, 'web', 'assets', 'appicons')
os.makedirs(OUT, exist_ok=True); os.makedirs(WEB, exist_ok=True)
CHROME = '/usr/local/bin/chromium'


def head(bg):
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">
<defs>
<filter id="sh" x="-40%" y="-40%" width="180%" height="180%"><feDropShadow dx="0" dy="26" stdDeviation="28" flood-color="#3a2418" flood-opacity=".24"/></filter>
<filter id="shs" x="-40%" y="-40%" width="180%" height="180%"><feDropShadow dx="0" dy="14" stdDeviation="16" flood-color="#2a1a12" flood-opacity=".22"/></filter>
<filter id="glow" x="-80%" y="-80%" width="260%" height="260%"><feGaussianBlur stdDeviation="46"/></filter>
<radialGradient id="bgGlow" cx=".3" cy=".22" r=".9"><stop offset="0" stop-color="#fff" stop-opacity=".55"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient>
<linearGradient id="bg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{bg[0]}"/><stop offset="1" stop-color="{bg[1]}"/></linearGradient>
</defs>
<rect width="1024" height="1024" fill="url(#bg)"/><rect width="1024" height="1024" fill="url(#bgGlow)"/>'''


def leaf_path(cx, cy, r, ang, w=64, l=150):
    # 一片尖叶：从 (cx,cy) 沿 ang 度方向伸出
    import math
    a=math.radians(ang); ux,uy=math.cos(a),math.sin(a); nx,ny=-uy,ux
    tx,ty=cx+ux*l, cy+uy*l
    mx,my=cx+ux*l*.52, cy+uy*l*.52
    c1x,c1y=mx+nx*w, my+ny*w; c2x,c2y=mx-nx*w, my-ny*w
    return f'M {cx:.1f} {cy:.1f} Q {c1x:.1f} {c1y:.1f} {tx:.1f} {ty:.1f} Q {c2x:.1f} {c2y:.1f} {cx:.1f} {cy:.1f} Z'


def leaf_cluster(cx, cy, r, colors=('#57a84e','#7cc35e','#43913f')):
    import math
    out=''
    for i,(ang,c) in enumerate([(-150,colors[2]),(-32,colors[2]),(-92,colors[0]),(-120,colors[1]),(-60,colors[1])]):
        out+=f'<path d="{leaf_path(cx,cy,r,ang,58,170)}" fill="{c}"/>'
    out+=f'<path d="M {cx-8} {cy+6} Q {cx+2} {cy-46} {cx+10} {cy-84}" stroke="#3e7d3a" stroke-width="22" stroke-linecap="round" fill="none"/>'
    return out


def svg_classic():
    return head(('#fff9f1','#ffd6b0')) + '''
<defs>
<radialGradient id="tom" cx=".34" cy=".28" r=".82"><stop offset="0" stop-color="#ff9472"/><stop offset=".45" stop-color="#f55334"/><stop offset="1" stop-color="#c92a1c"/></radialGradient>
</defs>
<ellipse cx="512" cy="790" rx="235" ry="46" fill="#c96a3d" opacity=".28" filter="url(#glow)"/>
<g filter="url(#sh)">
<path d="M 512 318 C 640 300 782 388 806 548 C 832 724 700 832 512 832 C 324 832 192 724 218 548 C 242 388 384 300 512 318 Z" fill="url(#tom)"/>
<ellipse cx="402" cy="452" rx="92" ry="62" fill="#fff" opacity=".26" transform="rotate(-28 402 452)"/>
<ellipse cx="640" cy="520" rx="34" ry="54" fill="#fff" opacity=".10" transform="rotate(18 640 520)"/>
''' + leaf_cluster(512, 350, 1) + '''
</g></svg>'''


def svg_sakura():
    petal='''<g transform="translate(%(x)f %(y)f) rotate(%(r)f) scale(%(s)f)">
<path d="M 0 -46 C 30 -34 44 -8 34 22 C 26 32 12 28 6 42 C 3 49 -3 49 -6 42 C -12 28 -26 32 -34 22 C -44 -8 -30 -34 0 -46 Z" fill="%(c)s"/>
<path d="M 0 -34 L 0 20" stroke="#ffd4e5" stroke-width="3" opacity=".65"/></g>'''
    petals=''
    for x,y,r,s,c in [(150,210,-24,1.25,'#ff9fc4'),(880,170,34,1.1,'#ffb3d1'),(860,730,-38,1.35,'#ff8fb9'),(130,690,48,1.15,'#ffa8ca'),(760,360,70,.72,'#ffc2da'),(300,770,-66,.8,'#ffb8d4'),(210,370,12,.55,'#ffd0e2')]:
        petals+=petal%dict(x=x,y=y,r=r,s=s,c=c)
    return head(('#fff3f8','#ffc3dd')) + '''
<defs>
<linearGradient id="rim" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#ff8ab5"/><stop offset="1" stop-color="#e9548e"/></linearGradient>
<radialGradient id="face" cx=".38" cy=".3" r=".85"><stop offset="0" stop-color="#fffdfb"/><stop offset="1" stop-color="#ffe9ef"/></radialGradient>
<linearGradient id="bell" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffa6c8"/><stop offset="1" stop-color="#e35d92"/></linearGradient>
</defs>
''' + petals + '''
<ellipse cx="512" cy="808" rx="250" ry="42" fill="#d25788" opacity=".24" filter="url(#glow)"/>
<g filter="url(#sh)">
<path d="M 318 748 L 288 824 M 706 748 L 736 824" stroke="#d85b8d" stroke-width="30" stroke-linecap="round"/>
<circle cx="304" cy="356" r="84" fill="url(#bell)"/><circle cx="720" cy="356" r="84" fill="url(#bell)"/>
<rect x="282" y="330" width="460" height="52" rx="26" fill="#e45a90"/>
<circle cx="512" cy="556" r="252" fill="#e35a8c"/>
<circle cx="512" cy="556" r="222" fill="url(#face)"/>
<circle cx="512" cy="556" r="222" fill="none" stroke="#ffc4d9" stroke-width="10" opacity=".7"/>
<g stroke="#f08bb1" stroke-width="8" stroke-linecap="round" opacity=".65">
''' + ''.join(f'<line x1="{512+168*__import__("math").cos(__import__("math").radians(a)):.1f}" y1="{556+168*__import__("math").sin(__import__("math").radians(a)):.1f}" x2="{512+186*__import__("math").cos(__import__("math").radians(a)):.1f}" y2="{556+186*__import__("math").sin(__import__("math").radians(a)):.1f}"/>' for a in range(0,360,30)) + '''
</g>
<path d="M 512 556 L 512 410" stroke="#4a353c" stroke-width="28" stroke-linecap="round"/>
<path d="M 512 556 L 630 628" stroke="#4a353c" stroke-width="28" stroke-linecap="round"/>
<circle cx="512" cy="556" r="24" fill="#4a353c"/>
<circle cx="512" cy="306" r="26" fill="#e35a8c"/>
</g>
<g transform="translate(512 285)">''' + leaf_cluster(0, 14, 1, ('#66b25c','#84cd6b','#4f9d4c')).replace(leaf_path(0,14,1,-150,58,170),leaf_path(0,14,1,-150,44,128)).replace(leaf_path(0,14,1,-32,58,170),leaf_path(0,14,1,-32,44,128)).replace(leaf_path(0,14,1,-92,58,170),leaf_path(0,14,1,-92,44,132)).replace(leaf_path(0,14,1,-120,58,170),leaf_path(0,14,1,-120,44,128)).replace(leaf_path(0,14,1,-60,58,170),leaf_path(0,14,1,-60,44,128)) + '''</g>
</svg>'''


def svg_mint():
    return head(('#ecfcf5','#9fe9d2')) + '''
<defs>
<linearGradient id="cup" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#ffffff"/><stop offset="1" stop-color="#e2f5ee"/></linearGradient>
<linearGradient id="tea" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#57c7a0"/><stop offset="1" stop-color="#229c7b"/></linearGradient>
</defs>
<ellipse cx="512" cy="812" rx="300" ry="46" fill="#2b8c70" opacity=".22" filter="url(#glow)"/>
<g filter="url(#sh)">
<ellipse cx="500" cy="738" rx="308" ry="94" fill="#ffffff"/>
<ellipse cx="500" cy="724" rx="262" ry="70" fill="#d9f2e9"/>
<path d="M 274 414 C 274 620 320 730 500 730 C 680 730 726 620 726 414 Z" fill="url(#cup)"/>
<path d="M 274 414 C 274 460 726 460 726 414 C 726 372 640 352 500 352 C 360 352 274 372 274 414 Z" fill="#ffffff"/>
<ellipse cx="500" cy="410" rx="206" ry="48" fill="#8bdfc3"/>
<ellipse cx="500" cy="410" rx="184" ry="38" fill="url(#tea)"/>
<path d="M 720 458 C 842 446 868 612 720 632" fill="none" stroke="#ffffff" stroke-width="44" stroke-linecap="round"/>
<g transform="translate(500 540)">
<circle r="96" fill="#ffffff" opacity=".94"/>
<circle r="96" fill="none" stroke="#2fb58f" stroke-width="12"/>
<path d="M 0 0 L 0 -54" stroke="#25594c" stroke-width="16" stroke-linecap="round"/>
<path d="M 0 0 L 42 26" stroke="#25594c" stroke-width="16" stroke-linecap="round"/>
<circle r="11" fill="#25594c"/>
</g>
</g>
<g fill="none" stroke="#ffffff" stroke-linecap="round" opacity=".9">
<path d="M 392 310 C 360 258 424 236 392 180" stroke-width="22"/>
<path d="M 500 288 C 470 236 534 212 502 156" stroke-width="22"/>
<path d="M 608 310 C 578 260 642 236 612 184" stroke-width="22"/>
</g>
</svg>'''


def svg_sky():
    cloud='<g fill="#ffffff" opacity="%(o)s"><ellipse cx="%(x)d" cy="%(y)d" rx="%(w)d" ry="34"/><circle cx="%(x2)d" cy="%(y2)d" r="54"/><circle cx="%(x3)d" cy="%(y2)d" r="40"/></g>'
    clouds=''
    for x,y,w,o in [(160,210,130,.92),(760,790,160,.9),(690,210,90,.55),(240,720,110,.55)]:
        clouds+=cloud%dict(x=x,y=y,w=w,o=o,x2=x-w//2+10,y2=y-28,x3=x+w//2-20)
    return head(('#dff2ff','#69b2ee')) + '''
<defs>
<linearGradient id="bal" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#ffffff"/><stop offset="1" stop-color="#ffd9c7"/></linearGradient>
<linearGradient id="stripe" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#ff8b63"/><stop offset="1" stop-color="#f25432"/></linearGradient>
</defs>
''' + clouds + '''
<g filter="url(#sh)">
<path d="M 512 244 C 660 244 760 380 760 520 C 760 640 676 704 604 714 L 420 714 C 348 704 264 640 264 520 C 264 380 364 244 512 244 Z" fill="url(#bal)"/>
<path d="M 512 244 C 590 244 660 320 700 430 C 640 476 560 502 460 500 C 370 498 310 456 320 410 C 352 306 424 244 512 244 Z" fill="url(#stripe)" opacity=".92"/>
<path d="M 424 712 L 442 780 L 582 780 L 600 712 Z" fill="#f4f8ff"/>
<path d="M 460 780 L 512 716 L 564 780" fill="none" stroke="#c5d9ee" stroke-width="8"/>
<rect x="438" y="780" width="148" height="104" rx="22" fill="#c98b58"/>
<rect x="438" y="780" width="148" height="28" rx="14" fill="#a86a3d"/>
</g>
<g transform="translate(512 528)">
<circle r="118" fill="#ffffff" opacity=".95"/>
<circle r="118" fill="none" stroke="#ff8762" stroke-width="18"/>
<g stroke="#2f6fa8" stroke-width="8" stroke-linecap="round" opacity=".4">
''' + ''.join(f'<line x1="{92*__import__("math").cos(__import__("math").radians(a)):.1f}" y1="{92*__import__("math").sin(__import__("math").radians(a)):.1f}" x2="{104*__import__("math").cos(__import__("math").radians(a)):.1f}" y2="{104*__import__("math").sin(__import__("math").radians(a)):.1f}"/>' for a in range(0,360,45)) + '''
</g>
<path d="M 0 0 L 0 -68" stroke="#24486d" stroke-width="20" stroke-linecap="round"/>
<path d="M 0 0 L 50 32" stroke="#24486d" stroke-width="20" stroke-linecap="round"/>
<circle r="14" fill="#24486d"/>
</g>
<path d="M 512 924 L 690 856 L 512 936 L 334 856 Z" fill="#ffffff" opacity=".34"/>
</svg>'''


def svg_lavender():
    import random
    random.seed(7)
    stars=''.join(f'<circle cx="{random.randint(70,954)}" cy="{random.randint(60,640)}" r="{random.choice([4,6,8,10])}" fill="#fff6cf" opacity="{random.uniform(.45,.95):.2f}"/>' for _ in range(28))
    spikes=''
    for dx,dy,sc,rot in [(-172,20,.95,-18),(-104,50,.82,-8),(-38,82,.68,3),(44,92,.72,9),(108,56,.82,17),(168,16,1.0,25)]:
        x=512+dx; y=890+dy*0.1
        spikes+=f'<g transform="translate({x} {y}) rotate({rot}) scale({sc})"><path d="M 0 0 Q 8 -150 -6 -340" stroke="#7863bd" stroke-width="8" fill="none" stroke-linecap="round"/>'
        cols=['#b6a2f2','#9a82e4','#8870d6']
        for k in range(9):
            yy=-74-k*28; xx=-1+k*.5; cc=cols[k%3]
            spikes+=f'<ellipse cx="{xx-11}" cy="{yy}" rx="11" ry="17" fill="{cc}" transform="rotate(-24 {xx-11} {yy})"/><ellipse cx="{xx+11}" cy="{yy-10}" rx="11" ry="17" fill="{cc}" transform="rotate(24 {xx+11} {yy-10})"/>'
        spikes+='</g>'
    return head(('#f3edff','#a98ef0')) + stars + '''
<defs>
<radialGradient id="moon" cx=".35" cy=".3" r=".8"><stop offset="0" stop-color="#fffbe8"/><stop offset="1" stop-color="#ffe6a8"/></radialGradient>
</defs>
''' + spikes + '''
<circle cx="512" cy="470" r="300" fill="#fff3c9" opacity=".24" filter="url(#glow)"/>
<g filter="url(#sh)">
<path d="M 612 198 C 458 238 360 382 394 540 C 426 690 570 774 716 726 C 604 680 540 568 544 448 C 548 346 582 272 612 198 Z" fill="url(#moon)"/>
<circle cx="448" cy="440" r="34" fill="#f4d58a" opacity=".45"/><circle cx="486" cy="592" r="22" fill="#f4d58a" opacity=".4"/><circle cx="618" cy="590" r="17" fill="#f4d58a" opacity=".38"/>
</g>
<g filter="url(#shs)" transform="translate(636 468)">
<circle r="112" fill="#7b62cc"/><circle r="94" fill="#fff9ec"/>
<g stroke="#a48ce8" stroke-width="7" stroke-linecap="round">''' + ''.join(f'<line x1="{70*__import__("math").cos(__import__("math").radians(a)):.1f}" y1="{70*__import__("math").sin(__import__("math").radians(a)):.1f}" x2="{80*__import__("math").cos(__import__("math").radians(a)):.1f}" y2="{80*__import__("math").sin(__import__("math").radians(a)):.1f}"/>' for a in range(0,360,45)) + '''</g>
<path d="M 0 0 L 0 -52" stroke="#4a3c82" stroke-width="17" stroke-linecap="round"/><path d="M 0 0 L 36 24" stroke="#4a3c82" stroke-width="17" stroke-linecap="round"/><circle r="11" fill="#4a3c82"/>
</g>
</svg>'''


def svg_midnight():
    return head(('#1c2438','#080b14')) + '''
<defs>
<radialGradient id="halo" cx=".5" cy=".5" r=".5"><stop offset="0" stop-color="#ff8a4c" stop-opacity=".62"/><stop offset=".55" stop-color="#ff6a3d" stop-opacity=".22"/><stop offset="1" stop-color="#ff6a3d" stop-opacity="0"/></radialGradient>
<radialGradient id="lamp" cx=".42" cy=".34" r=".82"><stop offset="0" stop-color="#ffd08a"/><stop offset=".42" stop-color="#ff8a45"/><stop offset="1" stop-color="#d8431f"/></radialGradient>
</defs>
<g fill="#fff6da" opacity=".7"><circle cx="160" cy="170" r="5"/><circle cx="850" cy="150" r="6"/><circle cx="800" cy="680" r="4"/><circle cx="190" cy="640" r="4"/><circle cx="300" cy="280" r="3"/><circle cx="740" cy="300" r="3"/></g>
<circle cx="512" cy="560" r="380" fill="url(#halo)"/>
<path d="M 512 0 L 512 204" stroke="#2f3b55" stroke-width="8"/>
<g filter="url(#shs)">
<path d="M 512 214 C 636 198 752 282 770 414 C 790 562 682 668 512 672 C 342 668 234 562 254 414 C 272 282 388 198 512 214 Z" fill="url(#lamp)"/>
<ellipse cx="408" cy="356" rx="80" ry="54" fill="#fff5d6" opacity=".36" transform="rotate(-24 408 356)"/>
<path d="M 512 214 L 512 160" stroke="#6cae5a" stroke-width="22" stroke-linecap="round"/>
<path d="M 512 190 Q 438 140 380 168 Q 448 212 512 196 Z" fill="#63a955"/>
<path d="M 512 190 Q 590 136 652 170 Q 580 214 512 196 Z" fill="#79be63"/>
<path d="M 430 236 L 594 236" stroke="#6a2a16" stroke-width="18" stroke-linecap="round" opacity=".55"/>
</g>
<g opacity=".85">
<path d="M 330 780 Q 512 840 694 780" stroke="#ff8b4e" stroke-width="10" fill="none" stroke-linecap="round" opacity=".35"/>
<path d="M 390 838 Q 512 878 634 838" stroke="#ff8b4e" stroke-width="8" fill="none" stroke-linecap="round" opacity=".2"/>
</g>
<g transform="translate(512 500)" opacity=".92">
<circle r="128" fill="none" stroke="#fff0cf" stroke-width="16" opacity=".85"/>
<path d="M 0 0 L 0 -78" stroke="#fff7e6" stroke-width="20" stroke-linecap="round"/><path d="M 0 0 L 56 34" stroke="#fff7e6" stroke-width="20" stroke-linecap="round"/><circle r="14" fill="#fff7e6"/>
</g>
</svg>'''


def svg_kraft():
    return head(('#f5e7cd','#d2ad78')) + '''
<defs>
<pattern id="grain" width="26" height="26" patternUnits="userSpaceOnUse"><circle cx="4" cy="6" r="1.6" fill="#8a6236" opacity=".16"/><circle cx="18" cy="17" r="1.3" fill="#fff4dd" opacity=".35"/><path d="M 8 20 l 6 -4" stroke="#8a6236" stroke-width="1.2" opacity=".12"/></pattern>
<circle id="dashed" cx="512" cy="512" r="470" fill="none" stroke="#8a6236" stroke-width="6" stroke-dasharray="4 22" stroke-linecap="round" opacity=".35"/>
<linearGradient id="brass" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#7a4a2b"/><stop offset="1" stop-color="#3d2315"/></linearGradient>
<radialGradient id="kface" cx=".38" cy=".3" r=".82"><stop offset="0" stop-color="#fffaf0"/><stop offset="1" stop-color="#f1ddbd"/></radialGradient>
</defs>
<rect width="1024" height="1024" fill="url(#grain)"/><use href="#dashed"/>
<ellipse cx="512" cy="836" rx="270" ry="42" fill="#6b4624" opacity=".28" filter="url(#glow)"/>
<g filter="url(#sh)">
<path d="M 318 774 L 270 858 M 706 774 L 754 858" stroke="#4a2c1b" stroke-width="32" stroke-linecap="round"/>
<circle cx="322" cy="354" r="90" fill="url(#brass)"/><circle cx="702" cy="354" r="90" fill="url(#brass)"/>
<path d="M 322 300 Q 512 210 702 300" fill="none" stroke="#3f2617" stroke-width="34" stroke-linecap="round"/>
<rect x="456" y="236" width="112" height="38" rx="19" fill="#3f2617"/>
<circle cx="512" cy="566" r="268" fill="url(#brass)"/>
<circle cx="512" cy="566" r="232" fill="url(#kface)"/>
<circle cx="512" cy="566" r="232" fill="none" stroke="#d2ad78" stroke-width="10"/>
<g stroke="#5a3a22" stroke-width="12" stroke-linecap="round">
''' + ''.join(f'<line x1="{512+180*__import__("math").cos(__import__("math").radians(a)):.1f}" y1="{566+180*__import__("math").sin(__import__("math").radians(a)):.1f}" x2="{512+{0:0,90:0,180:0,270:0}.get(a,154)*__import__("math").cos(__import__("math").radians(a)):.1f}" y2="{566+{0:0,90:0,180:0,270:0}.get(a,154)*__import__("math").sin(__import__("math").radians(a)):.1f}"/>' for a in range(0,360,30)) + '''
</g>
<path d="M 512 566 L 512 408" stroke="#3a2416" stroke-width="26" stroke-linecap="round"/>
<path d="M 512 566 L 640 646" stroke="#3a2416" stroke-width="26" stroke-linecap="round"/>
<circle cx="512" cy="566" r="26" fill="#e04d2e"/>
<text x="512" y="442" font-family="Georgia,serif" font-size="44" font-weight="700" fill="#e04d2e" text-anchor="middle">12</text>
<text x="650" y="582" font-family="Georgia,serif" font-size="44" font-weight="700" fill="#e04d2e" text-anchor="middle">3</text>
<text x="512" y="728" font-family="Georgia,serif" font-size="44" font-weight="700" fill="#e04d2e" text-anchor="middle">6</text>
<text x="374" y="582" font-family="Georgia,serif" font-size="44" font-weight="700" fill="#e04d2e" text-anchor="middle">9</text>
</g>
</svg>'''


def svg_coffee():
    return head(('#ffe9cd','#d39a62')) + '''
<defs>
<linearGradient id="saucer" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fffaf2"/><stop offset="1" stop-color="#f0d8b8"/></linearGradient>
<radialGradient id="coffee" cx=".42" cy=".38" r=".7"><stop offset="0" stop-color="#b37848"/><stop offset=".7" stop-color="#8a5230"/><stop offset="1" stop-color="#6b3a20"/></radialGradient>
</defs>
<circle cx="512" cy="512" r="430" fill="#fff6e7" opacity=".24"/>
<g fill="none" stroke="#ffffff" stroke-linecap="round" opacity=".85">
<path d="M 394 338 C 360 280 428 250 396 182" stroke-width="24"/>
<path d="M 512 310 C 480 254 546 224 514 158" stroke-width="24"/>
<path d="M 630 338 C 596 282 664 250 634 186" stroke-width="24"/>
</g>
<g filter="url(#sh)">
<ellipse cx="512" cy="748" rx="332" ry="126" fill="url(#saucer)"/>
<ellipse cx="512" cy="728" rx="272" ry="96" fill="#e7c9a5" opacity=".55"/>
<circle cx="512" cy="556" r="286" fill="#fffaf1"/>
<circle cx="512" cy="556" r="246" fill="url(#coffee)"/>
<circle cx="512" cy="556" r="246" fill="none" stroke="#e7c39c" stroke-width="16" opacity=".75"/>
<path d="M 512 650 C 430 596 418 500 478 482 C 498 476 512 492 512 508 C 512 492 526 476 546 482 C 606 500 594 596 512 650 Z" fill="#f8e4cc" opacity=".92"/>
<path d="M 512 632 C 450 588 442 516 488 502 C 500 498 512 510 512 522 C 512 510 524 498 536 502 C 582 516 574 588 512 632 Z" fill="#c38a5e" opacity=".75"/>
<g transform="translate(512 330)">
<path d="M 0 20 Q -64 -12 -104 12 Q -50 58 0 28 Z" fill="#5c9f4c"/>
<path d="M 0 20 Q 64 -12 104 12 Q 50 58 0 28 Z" fill="#74b85f"/>
</g>
</g>
<circle cx="400" cy="676" r="20" fill="#fffaf1"/><circle cx="624" cy="676" r="20" fill="#fffaf1"/>
</svg>'''


def svg_pixel():
    # 16x16 像素网格，每格 64px；番茄主体居中
    grid=[]
    def px(x,y,w,h,c,o=1):
        grid.append(f'<rect x="{64*x}" y="{64*y}" width="{64*w}" height="{64*h}" fill="{c}" opacity="{o}"/>')
    def P(cells,c,o=1):
        for x,y in cells: px(x,y,1,1,c,o)
    # 背景淡网格
    grid.append('<g opacity=".12" stroke="#9fb5e8" stroke-width="2">'+''.join(f'<path d="M {64*i} 0 V 1024"/><path d="M 0 {64*i} H 1024"/>' for i in range(1,16))+'</g>')
    # 像素阴影
    P([(3+i,13) for i in range(10)],'#060a16',.6)
    # 番茄身体（像素圆形）
    rows={3:[5,6,7,8,9,10],4:[4,5,6,7,8,9,10,11],5:[3,4,5,6,7,8,9,10,11,12],6:[3,4,5,6,7,8,9,10,11,12],7:[2,3,4,5,6,7,8,9,10,11,12,13],8:[2,3,4,5,6,7,8,9,10,11,12,13],9:[2,3,4,5,6,7,8,9,10,11,12,13],10:[3,4,5,6,7,8,9,10,11,12],11:[3,4,5,6,7,8,9,10,11,12],12:[4,5,6,7,8,9,10,11],13:[5,6,7,8,9,10]}
    for y,xs in rows.items():
        for x in xs: px(x,y,1,1,'#e8452c')
    # 高光/暗部
    P([(4,5),(5,4),(6,4),(4,6),(5,5),(6,5),(7,5)],'#ff8a66')
    P([(8,4),(6,5),(7,5)],'#ffb199',.9)
    P([(11,10),(12,10),(11,11),(12,11),(10,12),(11,12),(9,12),(8,12)],'#b92a1a',.8)
    P([(5,11),(4,10),(4,9),(12,8)],'#c93220',.55)
    # 叶子
    P([(7,2),(8,2),(6,3),(9,3),(5,3),(10,3)],'#5fb356')
    P([(7,1),(8,1)],'#7fd170')
    # 像素时钟：奶油色圆表盘 + 深色指针
    dial=[(6,7),(6,8),(6,9),(7,6),(7,7),(7,8),(7,9),(7,10),(8,6),(8,7),(8,8),(8,9),(8,10),(9,7),(9,8),(9,9)]
    P(dial,'#fff8e8')
    P([(8,8),(8,7),(8,6),(8,5),(9,8),(10,8)],'#3c2418')
    P([(7,7),(7,8),(9,7)],'#d9b98e',.7)
    # 装饰像素星
    P([(2,2),(3,2),(2,3)],'#ffd86b'); P([(13,3),(14,3),(13,4)],'#79e0c8'); P([(12,2)],'#ffd86b')
    return head(('#26345a','#0f1830')) + '<g shape-rendering="crispEdges">'+''.join(grid)+'</g></svg>'


SVGS = {
    'classic': svg_classic,
    'sakura': svg_sakura,
    'mint': svg_mint,
    'sky': svg_sky,
    'lavender': svg_lavender,
    'midnight': svg_midnight,
    'kraft': svg_kraft,
    'coffee': svg_coffee,
    'pixel': svg_pixel,
}

IDS = ['classic', 'sakura', 'mint', 'sky', 'lavender', 'midnight', 'kraft', 'minimal', 'coffee', 'pixel']


def render_all(items):
    """items: [(id, svg)] —— 用固定 1024 视口逐张渲染，避免无头浏览器底部留白。"""
    import json, shutil
    td=tempfile.mkdtemp()
    jobs=[]
    for tid, svg in items:
        hp=os.path.join(td,tid+'.html')
        open(hp,'w',encoding='utf-8').write('<!doctype html><meta charset="utf-8"><style>html,body{margin:0;padding:0;overflow:hidden;background:#fff}svg{display:block;width:1024px;height:1024px}</style>'+svg)
        jobs.append({'html':hp,'png':os.path.join(OUT,tid+'_1024.png')})
    jp=os.path.join(td,'jobs.json'); open(jp,'w').write(json.dumps(jobs))
    js=os.path.join(td,'r.js')
    open(js,'w').write("""
const puppeteer=require('/home/user/Doubao/chats/38460979225456898/tools/test/node_modules/puppeteer-core');
const fs=require('fs');
(async()=>{const jobs=JSON.parse(fs.readFileSync(process.argv[2],'utf8'));
const b=await puppeteer.launch({executablePath:'/usr/local/bin/chromium',headless:true,args:['--no-sandbox','--disable-gpu']});
const p=await b.newPage(); await p.setViewport({width:1024,height:1024,deviceScaleFactor:1});
for(const j of jobs){await p.goto('file://'+j.html,{waitUntil:'load'}); await p.screenshot({path:j.png,clip:{x:0,y:0,width:1024,height:1024}});}
await b.close();})();
""")
    subprocess.run(['node',js,jp],check=True)
    shutil.rmtree(td,ignore_errors=True)


def main():
    render_all([(tid, fn()) for tid, fn in SVGS.items()])
    for tid in SVGS:
        im=Image.open(os.path.join(OUT, tid+'_1024.png')).convert('RGB')
        assert im.size==(1024,1024), im.size
        assert im.getpixel((512,1010))!=(255,255,255) or tid=='minimal'
        im.resize((256,256), Image.Resampling.LANCZOS).save(os.path.join(WEB, tid+'.png'), 'PNG', optimize=True)
        print('icon:', tid)
    # 保留 minimal 原有番茄时钟造型，仅同步一份 256 预览
    mim=Image.open(os.path.join(OUT,'minimal_1024.png')).convert('RGB')
    mim.resize((256,256), Image.Resampling.LANCZOS).save(os.path.join(WEB,'minimal.png'), 'PNG', optimize=True)
    print('icon: minimal (preserved)')


if __name__ == '__main__':
    main()
