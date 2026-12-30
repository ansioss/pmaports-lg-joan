// SPDX-FileCopyrightText: 2026 AnsiOSS <ansioss@posteo.de>
// SPDX-License-Identifier: MIT
// Chains mobile-config-firefox (without wiping Firefox's startup cache on every
// launch) and loads LG V30 Android-style Back-layer dismissal & Pull-to-Refresh.

const { classes: Cc, interfaces: Ci, utils: Cu } = Components;
const Services = globalThis.Services;
const { FileUtils } = ChromeUtils.importESModule(
  "resource://gre/modules/FileUtils.sys.mjs"
);

try {
  const stampFile = Services.dirsvc.get("ProfD", Ci.nsIFile);
  stampFile.append(".joan-mcf-cache-v4");
  if (!stampFile.exists()) {
    Services.appinfo.invalidateCachesOnRestart();
    stampFile.create(Ci.nsIFile.NORMAL_FILE_TYPE, 0o644);
  }
} catch (e) {
  Cu.reportError(`Joan Firefox cache stamp: ${e}`);
}

try {
  const mcfManifest = new FileUtils.File(
    "/usr/lib/mobile-config-firefox/chrome.manifest"
  );
  if (mcfManifest.exists()) {
    Components.manager
      .QueryInterface(Ci.nsIComponentRegistrar)
      .autoRegister(mcfManifest);
    ChromeUtils.importESModule(
      "chrome://mobileconfigfirefox/content/boot.sys.mjs"
    );
  }
} catch (e) {
  Cu.reportError(`Joan MCF chain: ${e}`);
}

try {
  Services.prefs.getDefaultBranch("").setBoolPref("mcf.toolbar.positionOnTop", true);
  Services.prefs.getDefaultBranch("").setIntPref("dom.script_loader.bytecode_cache.strategy", -1);

  const joanManifest = new FileUtils.File(
    "/usr/lib/joan-firefox/chrome.manifest"
  );
  if (joanManifest.exists()) {
    Components.manager
      .QueryInterface(Ci.nsIComponentRegistrar)
      .autoRegister(joanManifest);
    const { initJoanBackHandler } = ChromeUtils.importESModule(
      "chrome://joanfirefox/content/JoanBackHandler.sys.mjs"
    );
    initJoanBackHandler();
    ChromeUtils.registerWindowActor("JoanPullToRefresh", {
      parent: {
        esModuleURI:
          "chrome://joanfirefox/content/JoanPullToRefreshParent.sys.mjs",
      },
      child: {
        esModuleURI:
          "chrome://joanfirefox/content/JoanPullToRefreshChild.sys.mjs",
        events: {
          touchstart: { passive: true, capture: true },
          touchmove: { passive: true, capture: true },
          touchend: { passive: true, capture: true },
          touchcancel: { passive: true, capture: true },
        },
      },
      allFrames: false,
      matches: ["http://*/*", "https://*/*"],
    });
  }
} catch (e) {
  Cu.reportError(`Joan Firefox gestures: ${e}`);
}
