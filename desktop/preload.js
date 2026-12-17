const { contextBridge, ipcRenderer } = require('electron');

contextBridge.exposeInMainWorld('focusAPI', {
  loadState: () => ipcRenderer.invoke('state:load'),
  saveState: (state) => ipcRenderer.invoke('state:save', state),
  setFullscreen: (flag) => ipcRenderer.invoke('window:fullscreen', flag),
  pickFile: (kind) => ipcRenderer.invoke('dialog:pickFile', kind)
});
