const { app, BrowserWindow, ipcMain, protocol, net, shell, Menu, dialog, Tray, nativeImage } = require('electron');
const path = require('path');
const fs = require('fs');
const { pathToFileURL } = require('url');

const APP_DIR = path.join(__dirname, 'app');
const INDEX = 'app://local/index.html';
const isMac = process.platform === 'darwin';

/* ========== 主进程异常兜底 ==========
   代理切换 / 网络抖动 / 服务端断连时，Chromium 网络栈偶发把
   net::ERR_CONNECTION_RESET 之类错误抛到主进程。这类错误不影响窗口、
   计时与本地数据，Electron 默认却会弹一个 “A JavaScript error occurred”
   模态框。这里统一落日志、不弹框打断用户。 */
function logMainError(kind, err) {
  try {
    const detail = (err && (err.stack || err.message)) ? (err.stack || err.message) : String(err);
    const line = '[' + new Date().toISOString() + '] ' + kind + ': ' + detail + '\n';
    fs.appendFileSync(path.join(app.getPath('userData'), 'main-error.log'), line);
  } catch (e) { /* 日志本身失败也不能再抛 */ }
}
process.on('uncaughtException', (err) => {
  logMainError('uncaughtException', err);
});
process.on('unhandledRejection', (reason) => {
  logMainError('unhandledRejection', reason);
});

/* 自定义 app:// 协议：本地文件也能有稳定 origin，
   localStorage / IndexedDB（番茄数据、热更新缓存）才能在重启后继续用。 */
protocol.registerSchemesAsPrivileged([{
  scheme: 'app',
  privileges: { standard: true, secure: true, supportFetchAPI: true, corsEnabled: true, stream: true },
}]);

let win = null;
let tray = null;
let trayState = { running:false, remaining:0, total:1500, label:'专注', phase:'FOCUS', focus:true };
let trayTimer = null;

function stateFile() { return path.join(app.getPath('userData'), 'window-state.json'); }
function loadState() {
  try { return JSON.parse(fs.readFileSync(stateFile(), 'utf8')); } catch (e) { return {}; }
}
function saveState() {
  if (!win) return;
  try {
    const b = win.getNormalBounds ? win.getNormalBounds() : win.getBounds();
    fs.writeFileSync(stateFile(), JSON.stringify({ width: b.width, height: b.height, x: b.x, y: b.y, maximized: win.isMaximized() }));
  } catch (e) {}
}

function createWindow() {
  const st = loadState();
  win = new BrowserWindow({
    width: st.width || 1120,
    height: st.height || 780,
    x: st.x, y: st.y,
    minWidth: 380, minHeight: 560,
    backgroundColor: '#f7f4ef',
    show: false,
    title: '专注一下 Ultra',
    titleBarStyle: isMac ? 'hiddenInset' : 'default',
    autoHideMenuBar: true,
    webPreferences: {
      preload: path.join(__dirname, 'preload.js'),
      contextIsolation: true,
      nodeIntegration: false,
      sandbox: false,
      spellcheck: false,
      /* 计时器不能因为窗口失焦被系统降频，否则秒数会跳 */
      backgroundThrottling: false,
    },
  });

  if (st.maximized) win.maximize();
  win.loadURL(INDEX);
  win.once('ready-to-show', () => win.show());

  win.on('resize', saveState);
  win.on('move', saveState);
  win.on('close', saveState);

  /* 外链一律丢给系统浏览器，别在应用里开新窗口 */
  win.webContents.setWindowOpenHandler(({ url }) => {
    if (/^https?:/i.test(url)) shell.openExternal(url);
    return { action: 'deny' };
  });

  win.webContents.on('will-navigate', (e, url) => {
    if (!url.startsWith('app://')) {
      e.preventDefault();
      if (/^https?:/i.test(url)) shell.openExternal(url);
    }
  });
}


/* ========== 菜单栏迷你计时器（macOS 菜单栏文字 / Windows 系统托盘） ========== */
function fmtSec(sec){
  sec = Math.max(0, Math.round(sec || 0));
  const m = Math.floor(sec / 60), s = sec % 60;
  return String(m).padStart(2, '0') + ':' + String(s).padStart(2, '0');
}
function trayRemaining(){
  if (!trayState.running) return trayState.remaining || 0;
  const endAt = trayState.endAt || 0;
  if (!endAt) return trayState.remaining || 0;
  return Math.max(0, Math.round((endAt - Date.now()) / 1000));
}
let _lastTrayMenuSig = '', _lastTrayMenuAt = 0, _lastTrayTitle = '';
function renderTray(forceMenu){
  if (!tray) return;
  const rem = trayRemaining();
  const cfg = trayState.cfg || {};
  const e = (cfg.pet !== false && trayState.pet && trayState.pet !== '·') ? trayState.pet : (trayState.focus ? '🍅' : '☕');
  const cnt = (cfg.today !== false && trayState.todayToday) ? (' · ' + trayState.todayToday + '🍅') : '';
  const text = e + ' ' + fmtSec(rem) + cnt;
  const title = trayState.running ? text : (e + ' ' + fmtSec(rem) + '｜暂停' + cnt);
  try {
    /* 标题只在文字变化时才写原生层 */
    if (isMac && title !== _lastTrayTitle) {
      tray.setTitle(title, { fontType: 'monospacedDigit' });
      _lastTrayTitle = title;
    }
  } catch (err) {}
  try { tray.setToolTip('专注一下 Ultra · ' + (trayState.label || '专注') + ' ' + fmtSec(rem) + (trayState.running ? '' : '（已暂停）')); } catch (e) {}
  /* 系统菜单重建代价高：非状态切换最多每 30 秒刷新一次菜单文字，绝不在每次 IPC 时重建 */
  const menuSig = [trayState.running, trayState.label, trayState.todayToday, cfg.today, trayState.pausedUi].join('|');
  const now = Date.now();
  if (!forceMenu && menuSig === _lastTrayMenuSig && now - _lastTrayMenuAt < 30000) return;
  _lastTrayMenuSig = menuSig; _lastTrayMenuAt = now;
  try {
    tray.setContextMenu(Menu.buildFromTemplate([
      { label: '专注一下 Ultra · ' + (trayState.label || '专注') + ' ' + fmtSec(rem) + ((cfg.today !== false) ? (' · 今日 ' + (trayState.todayToday || 0) + ' 🍅') : ''), enabled: false },
      { type: 'separator' },
      { label: trayState.running ? '暂停' : '开始 / 继续', click: () => sendTray('toggle') },
      { label: '重置计时', click: () => sendTray('reset') },
      { type: 'separator' },
      { label: '显示主窗口', click: () => showMainWindow() },
      { label: '退出', click: () => { app.isQuiting = true; app.quit(); } },
    ]));
  } catch (e) {}
}
function sendTray(action){
  if (win && win.webContents) win.webContents.send('tray:action', action);
  showMainWindow();
}
function showMainWindow(){
  if (!win) { createWindow(); return; }
  if (win.isMinimized()) win.restore();
  win.show(); win.focus();
}
function createTray(){
  if (tray) return;
  try {
    let img = nativeImage.createFromPath(path.join(__dirname, 'tray-icon.png'));
    if (img && !img.isEmpty()) img = img.resize({ width: 18, height: 18 });
    tray = new Tray(img || nativeImage.createEmpty());
    if (!isMac) tray.setTitle && tray.setTitle('');
    tray.on('click', () => { if (isMac) showMainWindow(); });
    tray.on('double-click', () => showMainWindow());
    renderTray();
    setInterval(() => { if (trayState.running) renderTray(); }, 1000);
  } catch (e) { tray = null; }
}
ipcMain.handle('widget:state', (event, state) => {
  try {
    trayState = Object.assign({}, trayState, state || {});
    if (trayState.running && state && !state.endAt) trayState.endAt = Date.now() + (state.remaining || 0) * 1000;
    if (state && !state.running) trayState.remaining = state.remaining || 0;
    renderTray();
  } catch (e) {}
  return true;
});

function buildMenu() {
  const template = isMac ? [
    { role: 'appMenu' },
    {
      label: '编辑',
      submenu: [{ role: 'undo' }, { role: 'redo' }, { type: 'separator' },
        { role: 'cut' }, { role: 'copy' }, { role: 'paste' }, { role: 'selectAll' }],
    },
    {
      label: '视图',
      submenu: [{ role: 'reload' }, { role: 'forceReload' }, { type: 'separator' },
        { role: 'resetZoom' }, { role: 'zoomIn' }, { role: 'zoomOut' }, { type: 'separator' },
        { role: 'togglefullscreen' }],
    },
    { role: 'windowMenu' },
  ] : [
    {
      label: '文件',
      submenu: [{ label: '退出', accelerator: 'Alt+F4', click: () => app.quit() }],
    },
    {
      label: '视图',
      submenu: [{ role: 'reload' }, { role: 'resetZoom' }, { role: 'zoomIn' }, { role: 'zoomOut' },
        { type: 'separator' }, { role: 'togglefullscreen' }, { role: 'toggleDevTools' }],
    },
  ];
  Menu.setApplicationMenu(Menu.buildFromTemplate(template));
}

/* 原生网络：没有 CORS 限制，坚果云 WebDAV / 热更新下载都走这里 */
ipcMain.handle('net:request', (event, opts) => {
  return new Promise((resolve) => {
    let settled = false;
    const done = (v) => { if (!settled) { settled = true; resolve(v); } };
    try {
      const req = net.request({ method: (opts.method || 'GET').toUpperCase(), url: opts.url, redirect: 'follow' });
      Object.keys(opts.headers || {}).forEach((k) => {
        try { req.setHeader(k, opts.headers[k]); } catch (e) {}
      });
      const chunks = [];
      let timer = null;
      const clearTimer = () => { if (timer) { clearTimeout(timer); timer = null; } };
      req.on('response', (res) => {
        res.on('data', (c) => chunks.push(c));
        res.on('end', () => {
          clearTimer();
          done({
            status: res.statusCode,
            headers: res.headers,
            text: Buffer.concat(chunks).toString('utf8'),
          });
        });
        res.on('error', (err) => { clearTimer(); done({ status: 0, headers: {}, text: String((err && err.message) || err) }); });
      });
      req.on('error', (err) => { clearTimer(); done({ status: 0, headers: {}, text: String((err && err.message) || err) }); });
      if (opts.body != null) req.write(opts.body);
      req.end();
      timer = setTimeout(() => {
        try { req.abort(); } catch (e) {}
        done({ status: 0, headers: {}, text: 'timeout' });
      }, 40000);
    } catch (e) {
      done({ status: 0, headers: {}, text: String((e && e.message) || e) });
    }
  });
});


/* 更换应用图标：macOS 改 Dock 图标，Windows/Linux 改窗口与任务栏图标；支持预置 id 或任意图片 dataURL */
ipcMain.handle('app:set-icon', (event, payload) => {
  try {
    const data = payload || {};
    let img = null;
    if (data.dataUrl && typeof data.dataUrl === 'string' && data.dataUrl.startsWith('data:image')) {
      img = nativeImage.createFromDataURL(data.dataUrl);
    } else {
      const id = String(data.id || 'classic').replace(/[^a-z0-9_-]/gi, '');
      const dir = path.join(APP_DIR, 'assets', 'appicons');
      // macOS Dock 需要 1024 画布、824 圆角主体与透明留白，否则会显得过大且没有圆角
      const dockFp = isMac ? path.join(dir, id + '_dock.png') : '';
      const fp = (dockFp && fs.existsSync(dockFp)) ? dockFp : path.join(dir, id + '.png');
      if (fs.existsSync(fp)) img = nativeImage.createFromPath(fp);
    }
    if (!img || img.isEmpty()) return { ok: false, error: 'icon not found' };
    if (isMac && app.dock) { app.dock.setIcon(img); }
    if (win && !win.isDestroyed()) { try { win.setIcon(img); } catch (e) {} }
    return { ok: true };
  } catch (e) { return { ok: false, error: String(e && e.message || e) }; }
});

ipcMain.handle('app:info', () => ({
  platform: process.platform,
  version: app.getVersion(),
  electron: process.versions.electron,
  chrome: process.versions.chrome,
}));

const gotLock = app.requestSingleInstanceLock();
if (!gotLock) {
  app.quit();
} else {
  app.on('second-instance', () => {
    if (win) { if (win.isMinimized()) win.restore(); win.focus(); }
  });

  app.whenReady().then(() => {
    protocol.handle('app', (request) => {
      return (async () => {
        try {
          const u = new URL(request.url);
          let p = decodeURIComponent(u.pathname);
          if (!p || p === '/') p = '/index.html';
          const file = path.join(APP_DIR, p);
          if (!file.startsWith(APP_DIR)) return new Response('forbidden', { status: 403 });
          if (!fs.existsSync(file)) return new Response('not found', { status: 404 });
          return await net.fetch(pathToFileURL(file).toString());
        } catch (e) {
          logMainError('app-protocol', e);
          return new Response('internal error', { status: 500 });
        }
      })();
    });

    buildMenu();
    createWindow();
    createTray();

    app.on('activate', () => {
      if (BrowserWindow.getAllWindows().length === 0) createWindow();
    });
  });

  app.on('window-all-closed', () => {
    if (!isMac) app.quit();
  });
}
