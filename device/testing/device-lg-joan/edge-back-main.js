// SPDX-FileCopyrightText: 2026 AnsiOSS <ansioss@posteo.de>
// SPDX-License-Identifier: MIT
// Right touch edge -> close open Wayland popup/menu first (KEY_ESC), else Back
// (which closes OSK first if open, else KEY_BACK). Left touch edge -> Forward.

function hasOpenPopupMenu() {
    var wins = workspace.windowList();
    for (var i = 0; i < wins.length; i++) {
        var w = wins[i];
        if (!w || w.deleted || w.minimized || w.hidden) {
            continue;
        }
        if (w.popupWindow || w.dropdownMenu || w.popupMenu || w.comboBox) {
            return true;
        }
    }
    return false;
}

function triggerBack() {
    var method = hasOpenPopupMenu() ? "TriggerEscape" : "TriggerBack";
    callDBus("org.joan.EdgeBack", "/org/joan/EdgeBack", "org.joan.EdgeBack", method);
}

function triggerForward() {
    if (hasOpenPopupMenu()) {
        callDBus("org.joan.EdgeBack", "/org/joan/EdgeBack", "org.joan.EdgeBack", "TriggerEscape");
        return;
    }
    callDBus("org.joan.EdgeBack", "/org/joan/EdgeBack", "org.joan.EdgeBack", "TriggerForward");
}

var leftEdge = (typeof KWin !== "undefined" && KWin.ElectricLeft !== undefined) ? KWin.ElectricLeft : 6;
var rightEdge = (typeof KWin !== "undefined" && KWin.ElectricRight !== undefined) ? KWin.ElectricRight : 2;
registerTouchScreenEdge(leftEdge, triggerForward);
registerTouchScreenEdge(rightEdge, triggerBack);
