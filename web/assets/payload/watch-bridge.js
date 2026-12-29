/* 专注一下 Ultra · 手表同步桥（Android 原生 WatchBridge 插件 ↔ Redmi Watch 5 Vela 快应用）
 * 协议：watch-app/docs/手机端对接.md
 * 仅在 Android 手机壳里激活；桌面 / 网页 / iOS 会自动隐藏「手表同步」卡片。 */
(function () {
  'use strict';
  if (window.__watchBridgeV1) return;
  window.__watchBridgeV1 = 1;
  var KEY = 'pomoultra_v1';
  function $(s) { return document.querySelector(s); }
  function now() { return Date.now(); }
  function pad(n) { return (n < 10 ? '0' : '') + n; }
  function dateKey(d) { return d.getFullYear() + '-' + pad(d.getMonth() + 1) + '-' + pad(d.getDate()); }
  function hhmmss(ts) {
    if (!ts) return '';
    var d = new Date(ts);
    return pad(d.getHours()) + ':' + pad(d.getMinutes()) + ':' + pad(d.getSeconds());
  }

  var plugin = null;
  var booted = false;
  var timer = null;
  var state = {
    ready: false,       // 手机侧已找到手表并注册好监听（等手表快应用上线）
    connected: false,   // 收到过 hello / sessions，interconnect 真通了
    deviceName: '',
    error: '',
    pending: 0,
    lastSync: 0,
    lastAdded: -1,
    lastHelloAt: 0
  };
  var lastCfgJson = '';
  var ui = { card: null, badge: null, note: null, state: null, connect: null, push: null };

  function getPlugin() {
    try {
      if (!window.Capacitor) return null;
      var pf = (typeof Capacitor.getPlatform === 'function') ? Capacitor.getPlatform() : '';
      if (pf !== 'android') return null;
      if (Capacitor.Plugins && Capacitor.Plugins.WatchBridge) return Capacitor.Plugins.WatchBridge;
      if (typeof Capacitor.registerPlugin === 'function') return Capacitor.registerPlugin('WatchBridge');
    } catch (e) {}
    return null;
  }

  function getConfig() {
    try { if (window.__pomoultraWatch && window.__pomoultraWatch.config) return window.__pomoultraWatch.config(); } catch (e) {}
    try {
      var db = JSON.parse(localStorage.getItem(KEY) || '{}') || {};
      var s = db.settings || {};
      return { focus: +s.focus || 25, short: +s.short || 5, long: +s.long || 15, every: +s.every || 4, goal: +s.goal || 8, auto: !!s.auto, vibe: s.sfx !== false };
    } catch (e) {
      return { focus: 25, short: 5, long: 15, every: 4, goal: 8, auto: true, vibe: true };
    }
  }

  function ingest(items) {
    try {
      if (window.__pomoultraWatch && window.__pomoultraWatch.ingest) return window.__pomoultraWatch.ingest(items);
    } catch (e) { console.warn('[watch] ingest error', e); }
    // 兜底：若当前跑的是热更新替换下来的旧 app.js（没有 __pomoultraWatch），直接改本地库再刷新
    try {
      var db = JSON.parse(localStorage.getItem(KEY) || 'null') || {};
      var ss = Array.isArray(db.sessions) ? db.sessions : [];
      var seen = {}; ss.forEach(function (x) { seen[x.id] = 1; });
      var added = 0, nowTs = now();
      (items || []).forEach(function (it) {
        if (!it || !it.id) return;
        var id = String(it.id); if (seen[id]) return; seen[id] = 1;
        var ts = +it.ts || nowTs;
        ss.push({
          id: id, day: it.day ? String(it.day) : dateKey(new Date(ts)), hour: +it.hour || 0, ts: ts,
          min: Math.max(1, Math.round(+it.min || 25)), mode: 'focus', modeName: String(it.modeName || '专注'),
          name: String(it.name || ''), tag: String(it.tag || ''), task: String(it.task || ''),
          intent: String(it.intent || ''), review: String(it.review || ''), src: 'watch',
          hrAvg: +it.hrAvg > 0 ? Math.round(+it.hrAvg) : undefined,
          hrMax: +it.hrMax > 0 ? Math.round(+it.hrMax) : undefined,
          hrMin: +it.hrMin > 0 ? Math.round(+it.hrMin) : undefined,
          hrN: +it.hrN > 0 ? +it.hrN : undefined
        });
        added++;
      });
      db.sessions = ss;
      localStorage.setItem(KEY, JSON.stringify(db));
      if (added) setTimeout(function () { try { location.reload(); } catch (e) {} }, 600);
      return { added: added, total: ss.length };
    } catch (e) { return { added: 0, total: 0 }; }
  }

  function send(obj) {
    if (!plugin) return Promise.resolve({ ok: false, error: '仅 Android 手机端可用' });
    return Promise.resolve()
      .then(function () { return plugin.send({ data: JSON.stringify(obj) }); })
      .then(function (r) {
        if (!r || r.ok === false) { state.error = (r && r.error) || '发送失败'; render(); }
        return r || { ok: false };
      }, function (e) {
        state.error = '发送失败：' + (e && e.message ? e.message : e);
        render();
        return { ok: false, error: state.error };
      });
  }

  function pushConfig(force) {
    var cfg = getConfig();
    var j = JSON.stringify(cfg);
    if (!force && j === lastCfgJson) return;
    lastCfgJson = j;
    send({ t: 'pomodoro/config', v: 1, settings: cfg });
  }

  function onMessage(ev) {
    var raw = ev;
    if (ev && typeof ev === 'object' && ev.raw !== undefined) raw = ev.raw;
    var d = raw;
    if (typeof d === 'string') { try { d = JSON.parse(d); } catch (e) { return; } }
    if (!d || typeof d !== 'object' || !d.t) return;

    if (d.t === 'pomodoro/hello') {
      state.connected = true;
      state.error = '';
      state.pending = Math.max(0, +d.pending || 0);
      state.lastHelloAt = now();
      pushConfig(true);
      render();
      return;
    }
    if (d.t === 'pomodoro/sessions' && Array.isArray(d.items)) {
      state.connected = true;
      state.error = '';
      var res = ingest(d.items);
      state.lastAdded = (res && res.added) || 0;
      state.lastSync = now();
      state.pending = Math.max(0, state.pending - d.items.length);
      var ids = d.items.map(function (x) { return x && x.id; }).filter(Boolean);
      send({ t: 'pomodoro/ack', v: 1, reqId: d.reqId || '', ok: true, ids: ids });
      render();
      return;
    }
    if (d.t === 'pomodoro/pong') {
      state.connected = true;
      state.lastHelloAt = now();
      render();
    }
  }

  function applyStatus(st) {
    if (!st) return;
    state.ready = !!st.connected;
    state.deviceName = st.deviceName || '';
    if (st.error) state.error = st.error;
    else if (state.ready) state.error = '';
    render();
  }

  var pollSeq = 0;
  function poll() {
    if (!plugin) return;
    var tick = ++pollSeq;
    Promise.resolve().then(function () { return plugin.status(); }).then(applyStatus, function (e) {
      state.error = '查询手表状态失败：' + (e && e.message ? e.message : e);
      render();
    });
    // SDK 在小米运动健康没装 / 服务没绑上时可能一直不回，给个兜底提示
    setTimeout(function () {
      if (tick === pollSeq && !state.ready && !state.connected && !state.error) {
        state.error = '没查到手表：确认手机装了小米运动健康、手表已连上手机，再点「重新检测」';
        render();
      }
    }, 3500);
  }

  function render() {
    if (!ui.card) return;
    var badge, text, color = '';
    if (!state.ready && !state.connected) {
      badge = '未就绪';
      text = state.error || '正在查找已连接的手表…';
    } else if (state.ready && !state.connected) {
      badge = '已就绪';
      text = '手机侧已连上' + (state.deviceName ? '「' + state.deviceName + '」' : '手表') + '，在手表上打开「专注一下」就会自动同步';
    } else {
      badge = '已同步';
      color = '#2f9e6b';
      var bits = [];
      if (state.lastSync) bits.push('上次同步 ' + hhmmss(state.lastSync) + (state.lastAdded > 0 ? '（写入 ' + state.lastAdded + ' 条番茄）' : ''));
      else bits.push('链路已建立，暂无新记录');
      if (state.pending > 0) bits.push('手表待上传 ' + state.pending + ' 条');
      text = bits.join(' · ');
      if (state.error) text += ' · ' + state.error;
    }
    ui.badge.textContent = badge;
    try { ui.badge.style.color = color; } catch (e) {}
    ui.state.textContent = text;
    if (ui.connect) ui.connect.textContent = (state.ready || state.connected) ? '重新检测' : '连接手表';
  }

  function hideForNoPlugin() {
    var c = $('#meWatch');
    if (!c) return;
    c.style.display = 'none';
    var f = c.closest ? c.closest('.fold') : null;
    if (f) f.style.display = 'none';
  }

  function bindUI() {
    ui.card = $('#meWatch');
    var fold = ui.card && ui.card.closest ? ui.card.closest('.fold') : null;
    if (!plugin) {
      // app.js 稍后才会把卡片包进折叠分组，这里多补几次，把空的分组头也藏掉
      [0, 250, 700, 1500, 3000].forEach(function (ms) { setTimeout(hideForNoPlugin, ms); });
      return;
    }
    ui.badge = $('#watchBadge');
    ui.state = $('#watchState');
    ui.connect = $('#watchConnect');
    ui.push = $('#watchPushCfg');
    if (ui.card) ui.card.style.display = '';
    if (fold) fold.style.display = '';
    if (ui.connect) ui.connect.onclick = function () {
      state.error = '';
      pushConfig(true);
      Promise.resolve().then(function () { return plugin.start(); }).then(applyStatus, function (e) {
        state.error = '启动失败：' + (e && e.message ? e.message : e);
        render();
      });
      render();
    };
    if (ui.push) ui.push.onclick = function () {
      lastCfgJson = '';
      pushConfig(true);
      state.lastAdded = -1;
      if (ui.state) ui.state.textContent = state.connected ? '已把手表端时长、长休间隔、每日目标、自动开始、震动开关同步过去' : '手表还没连上，等它打开「专注一下」后会自动下发';
    };
    render();
  }

  function bootOnce() {
    if (booted) return;
    plugin = getPlugin();
    if (!plugin && window.Capacitor && typeof Capacitor.getPlatform === 'function' && Capacitor.getPlatform() === 'android') return; // Capacitor 还在启动，等 deviceready
    booted = true;
    bindUI();
    if (!plugin) return;
    try { plugin.addListener('message', onMessage); } catch (e) { console.warn('[watch] addListener failed', e); }
    Promise.resolve().then(function () { return plugin.start(); }).then(applyStatus, function (e) {
      state.error = '启动失败：' + (e && e.message ? e.message : e);
      render();
    });
    if (timer) clearInterval(timer);
    var beat = 0;
    timer = setInterval(function () {
      poll();
      // 手机端改了时长 / 目标，手表在线时自动下发
      if (state.connected) pushConfig(false);
      // 每 8 秒发一次心跳：即使没收到过 hello，也能把手机→手表这条通道“敲醒”
      if (state.ready && !window.__watchBeatV2) {
        beat++;
        if (beat % 2 === 0) send({ t: 'pomodoro/ping', v: 1 });
      }
    }, 4000);
    render();
  }

  function tryBoot() {
    try { bootOnce(); } catch (e) { console.warn('[watch] boot failed', e); }
  }

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', tryBoot);
  else tryBoot();
  document.addEventListener('deviceready', tryBoot, false);
  setTimeout(tryBoot, 1500);
})();