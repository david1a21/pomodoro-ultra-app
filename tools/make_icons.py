# -*- coding: utf-8 -*-
"""从 build_assets/appicons/*_1024.png 生成 macOS 风格 Dock 图标（圆角、留白、投影）
以及 .icns 应用图标。macOS Big Sur+ 图标规范：1024 画布中 824×824 圆角矩形居中，圆角约 185px。"""
import os, struct, io
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, 'build_assets', 'appicons')
WEB_OUT = os.path.join(ROOT, 'web', 'assets', 'appicons')
IDS = ['classic', 'sakura', 'mint', 'sky', 'lavender', 'midnight', 'kraft', 'minimal', 'coffee', 'pixel']

CANVAS = 1024
INSET = 100
SIZE = 824
RADIUS = 185


def rounded_mask(size, radius, ss=4):
    m = Image.new('L', (size * ss, size * ss), 0)
    d = ImageDraw.Draw(m)
    d.rounded_rectangle([0, 0, size * ss - 1, size * ss - 1], radius=radius * ss, fill=255)
    return m.resize((size, size), Image.Resampling.LANCZOS)


def load_source(icon_id):
    # v2.3.50 起所有图标均为满版 1024 方形设计，直接缩放到 macOS 规范内容区，再由圆角蒙版统一裁切
    im = Image.open(os.path.join(SRC, icon_id + '_1024.png')).convert('RGB')
    return im.resize((SIZE, SIZE), Image.Resampling.LANCZOS)


def make_dock(icon_id):
    art = load_source(icon_id).convert('RGBA')
    art.putalpha(rounded_mask(SIZE, RADIUS, 4))
    canvas = Image.new('RGBA', (CANVAS, CANVAS), (0, 0, 0, 0))
    # 轻微投影，让自定义 Dock 图标与系统原生图标观感一致
    shadow = Image.new('RGBA', (CANVAS, CANVAS), (0, 0, 0, 0))
    sm = Image.new('L', (CANVAS, CANVAS), 0)
    sm.paste(rounded_mask(SIZE, RADIUS, 2), (INSET, INSET))
    sm = sm.filter(ImageFilter.GaussianBlur(18))
    sh = Image.new('RGBA', (CANVAS, CANVAS), (0, 0, 0, 0))
    sh.putalpha(sm.point(lambda v: int(v * 0.30)))
    shadow.alpha_composite(sh, (0, 12))
    canvas.alpha_composite(shadow)
    canvas.alpha_composite(art, (INSET, INSET))
    return canvas


def png_bytes(im, size):
    b = io.BytesIO()
    im.resize((size, size), Image.Resampling.LANCZOS).save(b, 'PNG', optimize=True)
    return b.getvalue()


def write_icns(im, out):
    # icns 容器：icon elements 直接嵌入 PNG 数据，现代 macOS 均支持
    entries = [
        (b'icp4', 16), (b'icp5', 32), (b'icp6', 64),
        (b'ic07', 128), (b'ic08', 256), (b'ic09', 512), (b'ic10', 1024),
        (b'ic11', 32), (b'ic12', 64), (b'ic13', 256), (b'ic14', 512),
    ]
    chunks = []
    for typ, sz in entries:
        data = png_bytes(im.convert('RGBA'), sz)
        chunks.append(typ + struct.pack('>I', 8 + len(data)) + data)
    body = b''.join(chunks)
    with open(out, 'wb') as f:
        f.write(b'icns' + struct.pack('>I', 8 + len(body)) + body)


def main():
    os.makedirs(WEB_OUT, exist_ok=True)
    masters = {}
    for i in IDS:
        im = make_dock(i)
        masters[i] = im
        im.save(os.path.join(SRC, i + '_dock.png'), 'PNG', optimize=True)
        # 桌面应用实际加载 512 版即可覆盖 Retina Dock，控制包体
        im.resize((512, 512), Image.Resampling.LANCZOS).save(os.path.join(WEB_OUT, i + '_dock.png'), 'PNG', optimize=True)
        print('dock icon:', i)
    # 应用 Bundle 图标使用经典款
    write_icns(masters['classic'], os.path.join(ROOT, 'build_assets', 'appicon.icns'))
    print('icns written')


if __name__ == '__main__':
    main()
