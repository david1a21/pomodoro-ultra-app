# -*- coding: utf-8 -*-
"""生成两个可发布的单文件：
   1) web/专注一下Ultra.html      —— 完整网页版（含 82 段内嵌录音，约 12.8MB）
   2) dist/update.html           —— 热更新源（把 app.js/app.css 打成 JSON 藏在 HTML 里）
"""
import json
import os, re, json, base64, hashlib, datetime, glob

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WEB = os.path.join(ROOT, 'web')
PAY = os.path.join(WEB, 'assets', 'payload')
AUD = os.path.join(WEB, 'assets', 'audio')
DIST = os.path.join(ROOT, 'dist')
VER = '2.23.19'
UPD_DEFAULT = 'https://4mez3973b60ny.doubao.link/app/app_17m7fjk5sbu'
UPD_BASE = os.environ.get('UPD_BASE', UPD_DEFAULT)

markup = open(os.path.join(ROOT, 'tools', '_markup.html'), encoding='utf-8').read()
head_script = open(os.path.join(ROOT, 'tools', '_headscript.js'), encoding='utf-8').read()
css = open(os.path.join(PAY, 'app.css'), encoding='utf-8').read()
watch_restore = open(os.path.join(ROOT, 'tools', '_watch_card_restore.js'), encoding='utf-8').read()
watch_bridge = open(os.path.join(PAY, 'watch-bridge.js'), encoding='utf-8').read()
js = open(os.path.join(PAY, 'app.js'), encoding='utf-8').read()
# 2.4.1+ 热更新补丁（沿用）：每 8 秒给手表发心跳，帮助手表侧确认手机→手表通道并触发队列重发
js += '''
;(function(){
  if(window.__watchBeatV2) return;
  window.__watchBeatV2 = 1;
  setInterval(function(){
    try{
      if(!window.Capacitor) return;
      var p = (Capacitor.Plugins && Capacitor.Plugins.WatchBridge) || (typeof Capacitor.registerPlugin === 'function' ? Capacitor.registerPlugin('WatchBridge') : null);
      if(!p) return;
      Promise.resolve(p.send({data: JSON.stringify({t:'pomodoro/ping', v:1})})).catch(function(){});
    }catch(e){}
  }, 8000);
})();
'''
sport_sync = open(os.path.join(ROOT, 'tools', '_sport_sync.js'), encoding='utf-8').read()
# OTA 注入的是一整段 app.js，不会加载 index.html 里的独立 script；
# 因此卡片兜底、手表桥和运动同步都必须打进包内。各文件自带幂等 guard。
js = '\n' + watch_restore + '\n' + js + '\n' + watch_bridge + '\n' + sport_sync

banks = []
for p in sorted(glob.glob(os.path.join(AUD, '*.mp3'))):
    k = os.path.splitext(os.path.basename(p))[0]
    banks.append('<script type="text/plain" class="mp3bank" data-k="%s">%s</script>'
                 % (k, base64.b64encode(open(p, 'rb').read()).decode()))

html = '''<!DOCTYPE html>
<html lang="zh-CN" data-theme="cream" data-ring="classic" data-pet="none" data-motion="full">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover, user-scalable=no">
<meta name="theme-color" content="#f7f4ef">
<meta name="apple-mobile-web-app-capable" content="yes">
<meta name="mobile-web-app-capable" content="yes">
<title>专注一下 Ultra · 番茄钟</title>
<style>
%s
</style>
<script>
window.APP_VERSION='%s';
window.__UPD_BASE__='%s';
%s
</script>
</head>
<body>
<div id="bootSplash" aria-hidden="true" style="position:fixed;inset:0;z-index:9999;display:grid;place-items:center;background:#f7f4ef;font-family:-apple-system,BlinkMacSystemFont,'PingFang SC','Microsoft YaHei',sans-serif">
  <div style="text-align:center">
    <div style="font-size:42px;line-height:1;margin-bottom:12px">🍅</div>
    <div style="font-size:17px;font-weight:800;color:#2b2723">专注一下</div>
    <div style="font-size:11px;margin-top:7px;color:#8d857b">正在铺开你的专注空间…</div>
  </div>
</div>

%s

<script>
%s
window.addEventListener('DOMContentLoaded',function(){
  var s=document.getElementById('bootSplash'); if(s) s.remove();
});
</script>
%s
</body>
</html>
''' % (css, VER, UPD_BASE, head_script, markup, js, '\n'.join(banks))

out_web = os.path.join(DIST, '专注一下Ultra.html')
os.makedirs(DIST, exist_ok=True)
open(out_web, 'w', encoding='utf-8').write(html)
print('web single file:', round(len(html.encode()) / 1048576, 2), 'MB')

# ---------- 热更新包 ----------
def b64(s):
    return base64.b64encode(s.encode('utf-8')).decode()

pkg = {
    'v': VER,
    'notes': (json.load(open('web/assets/payload/version.json',encoding='utf-8')).get('notes') or '')[:160],
    'build': datetime.datetime.now().strftime('%Y-%m-%d %H:%M'),
    'js': b64(js),
    'css': b64(css),
}
upd = '''<!DOCTYPE html>
<html lang="zh-CN"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>专注一下 Ultra · 更新源 v%s</title>
<style>body{font-family:-apple-system,'PingFang SC',sans-serif;background:#f7f4ef;color:#3a322a;margin:0;
display:grid;place-items:center;min-height:100vh}.c{max-width:520px;padding:28px;line-height:1.9}
h1{font-size:20px;margin:0 0 6px}code{background:#fff;padding:2px 6px;border-radius:6px}</style>
</head><body><div class="c">
<h1>🍅 专注一下 Ultra · 更新源</h1>
<p>当前版本：<b>v%s</b><br>构建时间：%s</p>
<p>这个页面不给人看，是给 App 里的「版本与热更新」读的：把它的地址填进更新源，应用就会自动比对版本并替换前端资源。</p>
<p>升级内容：%s</p>
</div>
<script id="pomoultra-update" type="application/json">%s</script>
</body></html>''' % (VER, VER, pkg['build'], pkg['notes'], json.dumps(pkg, ensure_ascii=False))

out_upd = os.path.join(DIST, 'update.html')
open(out_upd, 'w', encoding='utf-8').write(upd)
print('update package:', round(len(upd.encode()) / 1024, 1), 'KB')
