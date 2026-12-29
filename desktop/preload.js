const { contextBridge, ipcRenderer } = require('electron');

contextBridge.exposeInMainWorld('NativeShell', {
  platform: process.platform,
  /* 走主进程的网络栈：不受浏览器同源策略限制 */
  request: (opts) => ipcRenderer.invoke('net:request', opts),
  info: () => ipcRenderer.invoke('app:info'),
  setAppIcon: (payload) => ipcRenderer.invoke('app:set-icon', payload),
  /* 菜单栏迷你计时器：同步计时状态，接收菜单里的 开始/暂停/重置 指令 */
  widgetState: (state) => ipcRenderer.invoke('widget:state', state),
  onTrayAction: (cb) => ipcRenderer.on('tray:action', (e, a) => cb(a)),
});
