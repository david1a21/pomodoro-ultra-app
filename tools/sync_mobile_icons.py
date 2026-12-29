# -*- coding: utf-8 -*-
"""将 build_assets/appicons/<id>_1024.png 同步到 iOS / Android 多图标资源。"""
import os, json, shutil
from PIL import Image, ImageDraw

ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC=os.path.join(ROOT,'build_assets','appicons')
IOS=os.path.join(ROOT,'mobile','ios','App','App','Assets.xcassets')
RES=os.path.join(ROOT,'mobile','android','app','src','main','res')
IDS=[('classic','AppIcon'),('sakura','AppIconSakura'),('mint','AppIconMint'),('sky','AppIconSky'),('lavender','AppIconLavender'),('midnight','AppIconMidnight'),('kraft','AppIconKraft'),('minimal','AppIconMinimal'),('coffee','AppIconCoffee'),('pixel','AppIconPixel')]
DENS=[('mdpi',48),('hdpi',72),('xhdpi',96),('xxhdpi',144),('xxxhdpi',192)]

def rounded_icon(im, size, radius_ratio=.22):
    im=im.resize((size,size), Image.Resampling.LANCZOS).convert('RGBA')
    ss=size*4
    m=Image.new('L',(ss,ss),0); ImageDraw.Draw(m).rounded_rectangle([0,0,ss-1,ss-1],radius=int(ss*radius_ratio),fill=255)
    im.putalpha(m.resize((size,size), Image.Resampling.LANCZOS)); return im

def hexc(rgb): return '#%02x%02x%02x'%rgb

for tid, setname in IDS:
    src=Image.open(os.path.join(SRC, tid+'_1024.png')).convert('RGB')
    # iOS alternate app icon：1024 不透明方形
    d=os.path.join(IOS, setname+'.appiconset'); os.makedirs(d, exist_ok=True)
    fn='AppIcon-512@2x.png' if setname=='AppIcon' else 'AppIcon-1024.png'
    src.resize((1024,1024), Image.Resampling.LANCZOS).save(os.path.join(d,fn),'PNG',optimize=True)
    if not os.path.exists(os.path.join(d,'Contents.json')):
        json.dump({'images':[{'filename':'AppIcon-1024.png','idiom':'universal','platform':'ios','size':'1024x1024'}],'info':{'author':'xcode','version':1}}, open(os.path.join(d,'Contents.json'),'w'), indent=2)
    # Android legacy mipmaps（圆角透明底）
    for dens, sz in DENS:
        md=os.path.join(RES,'mipmap-'+dens); os.makedirs(md, exist_ok=True)
        rounded_icon(src, sz).save(os.path.join(md,'ic_pomo_'+tid+'.png'),'PNG',optimize=True)
    # Android adaptive：满版图标做前景，背后铺同色兜底
    nd=os.path.join(RES,'drawable-nodpi'); os.makedirs(nd, exist_ok=True)
    src.resize((512,512), Image.Resampling.LANCZOS).convert('RGBA').save(os.path.join(nd,'ic_fg_'+tid+'.png'),'PNG',optimize=True)
    c1=src.getpixel((8,8)); c2=src.getpixel((1016,1016))
    open(os.path.join(RES,'drawable','ic_bg_'+tid+'.xml'),'w').write('<?xml version="1.0" encoding="utf-8"?>\n<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle">\n    <gradient android:angle="315" android:startColor="%s" android:endColor="%s" android:type="linear" />\n</shape>\n'%(hexc(c1),hexc(c2)))
    open(os.path.join(RES,'mipmap-anydpi-v26','ic_pomo_'+tid+'.xml'),'w').write('<?xml version="1.0" encoding="utf-8"?>\n<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n    <background android:drawable="@drawable/ic_bg_%s"/>\n    <foreground android:drawable="@drawable/ic_fg_%s"/>\n</adaptive-icon>\n'%(tid,tid))
    print('synced', tid)

# iOS Swift 图标映射
p=os.path.join(ROOT,'mobile','ios','App','App','AppIconPlugin.swift'); s=open(p).read()
old='        "minimal": "AppIconMinimal"\n    ]'
new='        "minimal": "AppIconMinimal",\n        "coffee": "AppIconCoffee",\n        "pixel": "AppIconPixel"\n    ]'
if '"coffee"' not in s:
    assert old in s; s=s.replace(old,new); open(p,'w').write(s)
# iOS Info.plist 备用图标声明
p=os.path.join(ROOT,'mobile','ios','App','App','Info.plist'); s=open(p).read()
if 'AppIconCoffee' not in s:
    anchor='''\t<key>AppIconMinimal</key>
\t<dict>
\t\t<key>CFBundleIconFiles</key>
\t\t<array>
\t\t\t<string>AppIconMinimal</string>
\t\t</array>
\t\t<key>UIPrerenderedIcon</key>
\t\t<false/>
\t</dict>
'''
    add=''.join('''\t<key>%s</key>
\t<dict>
\t\t<key>CFBundleIconFiles</key>
\t\t<array>
\t\t\t<string>%s</string>
\t\t</array>
\t\t<key>UIPrerenderedIcon</key>
\t\t<false/>
\t</dict>
'''%(n,n) for n in ['AppIconCoffee','AppIconPixel'])
    assert anchor in s; s=s.replace(anchor, anchor+add,1); open(p,'w').write(s)

# Android Java IDS / ALIASES
p=os.path.join(ROOT,'mobile','android','app','src','main','java','com','zhu','ultra','pomodoro','AppIconPlugin.java'); s=open(p).read()
s=s.replace('"kraft", "minimal"};','"kraft", "minimal", "coffee", "pixel"};')
s=s.replace('"MainActivityKraft", "MainActivityMinimal"};','"MainActivityKraft", "MainActivityMinimal", "MainActivityCoffee", "MainActivityPixel"};')
open(p,'w').write(s)

# AndroidManifest 新增两个 activity-alias
p=os.path.join(ROOT,'mobile','android','app','src','main','AndroidManifest.xml'); s=open(p).read()
if 'MainActivityCoffee' not in s:
    anchor='''        <activity-alias
            android:name=".MainActivityMinimal"
            android:targetActivity=".MainActivity"
            android:icon="@mipmap/ic_pomo_minimal"
            android:roundIcon="@mipmap/ic_pomo_minimal"
            android:label="@string/app_name"
            android:enabled="false"
            android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity-alias>
'''
    add=''.join('''        <activity-alias
            android:name=".MainActivity%s"
            android:targetActivity=".MainActivity"
            android:icon="@mipmap/ic_pomo_%s"
            android:roundIcon="@mipmap/ic_pomo_%s"
            android:label="@string/app_name"
            android:enabled="false"
            android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity-alias>
'''%(n.capitalize(),n,n) for n in ['coffee','pixel'])
    assert anchor in s; s=s.replace(anchor, anchor+add,1); open(p,'w').write(s)
print('mobile synced')
