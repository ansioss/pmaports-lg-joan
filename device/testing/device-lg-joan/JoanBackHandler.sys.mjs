// SPDX-FileCopyrightText: 2026 AnsiOSS <ansioss@posteo.de>
// SPDX-License-Identifier: MIT
// Android-style Back interceptor inside Firefox Chrome windows:
// When XF86Back arrives while an internal Firefox panel, menupopup, URL bar
// dropdown, findbar, or fullscreen video is open, dismiss that UI layer first
// instead of navigating the web page back.

const Services = globalThis.Services;

function dismissOpenChromeLayer(win) {
  const doc = win.document;
  if (!doc) {
    return false;
  }

  // 1. Any open XUL <panel> or <menupopup> (AppMenu, extensions panel, context menu, select popup)
  const popups = doc.querySelectorAll("panel[panelopen=\"true\"], panel[open=\"true\"], menupopup[open=\"true\"]");
  for (const p of popups) {
    if (typeof p.hidePopup === "function") {
      p.hidePopup();
      return true;
    }
  }

  // 2. Open URL bar suggestions / focused editing state
  if (win.gURLBar) {
    if (win.gURLBar.view?.isOpen) {
      win.gURLBar.view.close();
      win.gURLBar.blur();
      return true;
    }
    if (win.gURLBar.focused) {
      win.gURLBar.handleRevert?.();
      win.gURLBar.blur();
      return true;
    }
  }

  // 3. Open Find-in-page bar
  if (win.gFindBarInitialized && win.gFindBar && !win.gFindBar.hidden) {
    win.gFindBar.close();
    return true;
  }

  // 4. HTML5 DOM fullscreen (e.g. YouTube fullscreen video)
  if (win.fullScreen || doc.fullscreenElement) {
    doc.exitFullscreen?.().catch(() => {});
    if (win.fullScreen) {
      win.fullScreen = false;
    }
    return true;
  }

  return false;
}

function attachToWindow(win) {
  if (!win || win.__joanBackAttached) {
    return;
  }
  const href = win.location?.href || "";
  if (!href.startsWith("chrome://browser/content/browser.")) {
    return;
  }
  win.__joanBackAttached = true;

  const intercept = (ev) => {
    if (ev.type === "keydown" && ev.key !== "BrowserBack") {
      return;
    }
    if (ev.type === "AppCommand" && ev.command !== "Back") {
      return;
    }
    if (dismissOpenChromeLayer(win)) {
      ev.preventDefault();
      ev.stopImmediatePropagation();
    }
  };

  win.addEventListener("keydown", intercept, true);
  win.addEventListener("AppCommand", intercept, true);
}

export function initJoanBackHandler() {
  for (const win of Services.wm.getEnumerator("navigator:browser")) {
    attachToWindow(win);
  }
  Services.obs.addObserver((subject) => {
    const win = subject;
    win?.addEventListener("DOMContentLoaded", () => attachToWindow(win), { once: true });
  }, "domwindowopened");
}
