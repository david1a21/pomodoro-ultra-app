# -*- coding: utf-8 -*-
"""把 web/ 装进 Electron 壳，产出 Windows 便携版 + macOS(Intel/Apple 芯片) 应用。"""
import os, sys, shutil, subprocess, json, plistlib, zipfile, stat

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WEB = os.path.join(ROOT, 'web')
DESK = os.path.join(ROOT, 'desktop')
DIST = os.path.join(ROOT, 'dist')
ELE = os.environ.get('ELECTRON_DIR') or '/home/user/build/electron'
VER = json.load(open(os.path.join(WEB, 'assets', 'payload', 'version.json'), encoding='utf-8')).get('version', '2.5.0')
APP_NAME = '专注一下 Ultra'
WIN_EXE = '专注一下Ultra.exe'

IGNORE = shutil.ignore_patterns('upd', '.DS_Store', '*.map')


def prepare_app_dir(dest):
    """resources/app = 壳代码 + 前端载荷"""
    if os.path.exists(dest):
        shutil.rmtree(dest)
    os.makedirs(dest)
    for f in ('main.js', 'preload.js', 'package.json', 'tray-icon.png'):
        shutil.copy2(os.path.join(DESK, f), os.path.join(dest, f))
    shutil.copytree(WEB, os.path.join(dest, 'app'), ignore=IGNORE)


def extract_zip(zpath, dest):
    """解压并还原符号链接与可执行权限——macOS 的 .app 里 Framework 依赖这两者，
    用 zipfile.extractall 会把 symlink 写成普通文件、丢掉 +x，打出来的 App 会打不开。"""
    with zipfile.ZipFile(zpath) as z:
        for info in z.infolist():
            z.extract(info, dest)
            target = os.path.join(dest, info.filename)
            mode = (info.external_attr >> 16) & 0xFFFF
            if not mode:
                continue
            if stat.S_ISLNK(mode):
                with open(target, 'r', encoding='utf-8') as f:
                    link = f.read()
                os.remove(target)
                os.symlink(link, target)
            else:
                try:
                    os.chmod(target, mode & 0o777)
                except OSError:
                    pass


def sh(cmd, **kw):
    r = subprocess.run(cmd, shell=True, capture_output=True, text=True, **kw)
    if r.returncode != 0:
        raise RuntimeError(cmd + '\n' + r.stdout + r.stderr)
    return r.stdout


def build_windows():
    work = os.path.join(DIST, '_win')
    if os.path.exists(work):
        shutil.rmtree(work)
    os.makedirs(work)
    extract_zip(os.path.join(ELE, 'electron-v33.4.11-win32-x64.zip'), work)
    res = os.path.join(work, 'resources')
    for junk in ('default_app.asar',):
        p = os.path.join(res, junk)
        if os.path.exists(p):
            os.remove(p)
    prepare_app_dir(os.path.join(res, 'app'))
    exe = os.path.join(work, 'electron.exe')
    if os.path.exists(exe):
        os.rename(exe, os.path.join(work, WIN_EXE))
    # 顶部放一份说明
    with open(os.path.join(work, '读我.txt'), 'w', encoding='utf-8') as f:
        f.write('专注一下 Ultra %s · Windows 便携版\n\n'
                '双击「%s」即可运行，不需要安装、不写注册表，删掉文件夹即卸载。\n'
                '数据保存在 %%APPDATA%%\\专注一下 Ultra 下；也可以直接清掉该目录重来。\n' % (VER, WIN_EXE))
    out = os.path.join(DIST, '专注一下Ultra-%s-Windows-x64.zip' % VER)
    if os.path.exists(out):
        os.remove(out)
    sh('cd "%s" && zip -qr -9 "%s" .' % (work, out))
    return out


def build_mac(arch):
    tag = 'arm64' if arch == 'arm64' else 'x64'
    work = os.path.join(DIST, '_mac_' + tag)
    if os.path.exists(work):
        shutil.rmtree(work)
    os.makedirs(work)
    extract_zip(os.path.join(ELE, 'electron-v33.4.11-darwin-%s.zip' % tag), work)
    src = os.path.join(work, 'Electron.app')
    app = os.path.join(work, APP_NAME + '.app')
    os.rename(src, app)

    # Info.plist 换成自己的身份（改名 + 改 bundle id + 隐藏 dock 里的 Electron 字样）
    pl = os.path.join(app, 'Contents', 'Info.plist')
    with open(pl, 'rb') as f:
        info = plistlib.load(f)
    info['CFBundleName'] = '专注一下 Ultra'
    info['CFBundleDisplayName'] = '专注一下 Ultra'
    info['CFBundleIdentifier'] = 'com.zhu.ultra.pomodoro'
    info['CFBundleShortVersionString'] = VER
    info['CFBundleVersion'] = VER
    info['LSApplicationCategoryType'] = 'public.app-category.productivity'
    info['NSHighResolutionCapable'] = True
    info['LSMinimumSystemVersion'] = '12.0'
    # 自定义 macOS 图标（1024 画布 / 824 圆角主体），替换 Electron 默认图标
    icns_src = os.path.join(ROOT, 'build_assets', 'appicon.icns')
    if os.path.exists(icns_src):
        resdir = os.path.join(app, 'Contents', 'Resources')
        dst = os.path.join(resdir, 'app-icon.icns')
        shutil.copy2(icns_src, dst)
        old_ele = os.path.join(resdir, 'electron.icns')
        if os.path.exists(old_ele):
            os.remove(old_ele)
        info['CFBundleIconFile'] = 'app-icon.icns'
    with open(pl, 'wb') as f:
        plistlib.dump(info, f)

    prepare_app_dir(os.path.join(app, 'Contents', 'Resources', 'app'))
    if sys.platform == 'darwin' and shutil.which('codesign'):
        try:
            sh('codesign --force --deep --sign - "%s"' % app)
        except Exception as e:
            print('codesign skipped:', e)

    # 首次打开被 Gatekeeper 拦时，双击这个脚本即可完成本机签名并放行
    fix = os.path.join(work, '首次打开请双击我.command')
    with open(fix, 'w', encoding='utf-8') as f:
        f.write('''#!/bin/bash
cd "$(dirname "$0")"
APP="%s.app"
echo "正在为「专注一下 Ultra」做本机签名，可能需要几秒…"
xattr -dr com.apple.quarantine "$APP" 2>/dev/null
codesign --force --deep --sign - "$APP" 2>/dev/null || true
echo "完成，正在打开…"
open "$APP"
''' % APP_NAME)
    os.chmod(fix, 0o755)

    readme = os.path.join(work, '读我.txt')
    with open(readme, 'w', encoding='utf-8') as f:
        f.write('专注一下 Ultra %s · macOS 12 及以上（%s）\n\n'
                '1) 把「%s.app」拖进「应用程序」文件夹；\n'
                '2) 第一次打开：右键 → 打开；若提示“已损坏/无法验证”，双击一次「首次打开请双击我.command」；\n'
                '   也可以手动执行：xattr -cr "%s.app" 然后 codesign --force --deep --sign - "%s.app"\n'
                '3) 之后正常双击即可。\n\n'
                '这是未经 Apple 公证的本地构建版本，功能完整，只是没法上架 App Store。\n'
                % (VER, 'Apple 芯片' if tag == 'arm64' else 'Intel 芯片', APP_NAME, APP_NAME, APP_NAME))

    out = os.path.join(DIST, '专注一下Ultra-%s-macOS-%s.zip' % (VER, tag))
    if os.path.exists(out):
        os.remove(out)
    sh('cd "%s" && zip -qry -9 "%s" .' % (work, out))
    return out


def main():
    os.makedirs(DIST, exist_ok=True)
    outs = [build_windows(), build_mac('x64'), build_mac('arm64')]
    for o in outs:
        print(o, round(os.path.getsize(o) / 1048576, 1), 'MB')


if __name__ == '__main__':
    main()
