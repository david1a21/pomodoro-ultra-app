# -*- coding: utf-8 -*-
"""把原始单文件 HTML 拆成可热更新的结构。"""
import os, re, json, base64, hashlib, datetime

SRC = '/home/user/.doubao/agent_mode/workspace/.sessions/38460979225456898/attachments/专注一下Ultra-番茄钟.html'
ROOT = '/home/user/Doubao/chats/38460979225456898/专注一下Ultra'
WEB = os.path.join(ROOT, 'web')
PAY = os.path.join(WEB, 'assets', 'payload')
AUD = os.path.join(WEB, 'assets', 'audio')

core_path = '/home/user/Doubao/chats/38460979225456898/src_work/core.html'
core = open(core_path, encoding='utf-8').read()
lines = core.split('\n')

def idx(pred, start=0):
    for i in range(start, len(lines)):
        if pred(lines[i]):
            return i
    return -1

# ---------- CSS ----------
css_start = idx(lambda l: l.strip() == '<style>')
css_end = idx(lambda l: l.strip() == '</style>', css_start)
css = '\n'.join(lines[css_start + 1:css_end])
# 首屏预标记脚本（保留，放到 shell 里）
head_script_start = idx(lambda l: l.strip() == '<script>', css_end)
head_script_end = idx(lambda l: l.strip() == '</script>', head_script_start)
head_script = '\n'.join(lines[head_script_start + 1:head_script_end])

# ---------- 主体标记 ----------
body_start = idx(lambda l: l.strip().startswith('<main class="app">'))
js_start = idx(lambda l: l.strip() == '<script>', body_start)
markup = '\n'.join(lines[body_start:js_start]).strip()

# ---------- 脚本 ----------
js_end = idx(lambda l: l.strip() == '</script>', js_start)
js = '\n'.join(lines[js_start + 1:js_end])
js = js.replace("document.querySelectorAll('script.mp3bank').forEach(function(e){ m[e.dataset.k]=e; });", '')
js = js.strip('\n')

# ---------- 音频 ----------
raw = open(SRC, encoding='utf-8', errors='replace').read()
banks = re.findall(r'<script type="text/plain" class="mp3bank" data-k="([^"]+)">([A-Za-z0-9+/=]+)</script>', raw)
os.makedirs(AUD, exist_ok=True)
audio_ids = []
for k, b64 in banks:
    audio_ids.append(k)
    with open(os.path.join(AUD, k + '.mp3'), 'wb') as f:
        f.write(base64.b64decode(b64))

print('css', len(css), 'markup', len(markup), 'js', len(js), 'audio', len(audio_ids))

os.makedirs(PAY, exist_ok=True)

# 音频名单注入 js 顶部
js = js.replace("(function(){\n'use strict';",
                "(function(){\n'use strict';\nconst AUDIO_IDS=new Set(" + json.dumps(sorted(audio_ids), ensure_ascii=False) + ");", 1)


def w(p, s):
    with open(p, 'w', encoding='utf-8') as f:
        f.write(s)

w(os.path.join(PAY, 'app.css'), css)
w(os.path.join(PAY, 'app.js'), js)
w(os.path.join(ROOT, 'tools', '_markup.html'), markup)
w(os.path.join(ROOT, 'tools', '_headscript.js'), head_script)
print('done')
