// SPDX-FileCopyrightText: 2026 AnsiOSS <ansioss@posteo.de>
// SPDX-License-Identifier: MIT
// Evaluated after mobile-config-prefs.js (Firefox reads defaults/pref/*.js in
// reverse ASCII order, so 00-* wins over mobile-config-prefs.js) without
// conflicting with files owned by mobile-config-firefox.
pref("general.config.filename", "joan-autoconfig.js");
pref("general.config.obscure_value", 0);
pref("general.config.sandbox_enabled", false);
pref("browser.uidensity", 2);
pref("media.webrtc.camera.allow-pipewire", true);
pref("mcf.toolbar.positionOnTop", true);
pref("apz.overscroll.enabled", true);
pref("dom.script_loader.bytecode_cache.enabled", true);
pref("dom.script_loader.bytecode_cache.strategy", -1);
pref("media.suspend-background-video.enabled", true);
pref("media.suspend-background-video.delay-ms", 3000);
pref("dom.min_background_timeout_value", 10000);
