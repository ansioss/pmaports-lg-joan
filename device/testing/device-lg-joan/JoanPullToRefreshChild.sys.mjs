// SPDX-FileCopyrightText: 2026 AnsiOSS <ansioss@posteo.de>
// SPDX-License-Identifier: MIT
// Touch Pull-to-Refresh child actor for Firefox on mobile Linux.

const DEADZONE_PX = 22;
const PULL_SPAN_PX = 85; // reload threshold = 22 + 85 = 107 CSS px

export class JoanPullToRefreshChild extends JSWindowActorChild {
  constructor() {
    super();
    this._armed = false;
    this._pulling = false;
    this._ready = false;
    this._startX = 0;
    this._startY = 0;
    this._lastSend = 0;
  }

  _canPullFromHere(target, win, doc) {
    if (win.fullScreen || doc.fullscreenElement) {
      return false;
    }
    const scroller = doc.scrollingElement || doc.documentElement;
    if (win.scrollY > 1 || (scroller && scroller.scrollTop > 1)) {
      return false;
    }
    let el = target && target.nodeType === 1 ? target : target?.parentElement;
    while (el && el !== doc.documentElement) {
      const tag = el.localName;
      if (tag === "textarea" || tag === "select" || el.isContentEditable) {
        return false;
      }
      const cs = win.getComputedStyle(el);
      if (cs.overscrollBehaviorY === "none" || cs.overscrollBehaviorY === "contain") {
        return false;
      }
      if (el.scrollTop > 1 && (cs.overflowY === "auto" || cs.overflowY === "scroll")) {
        return false;
      }
      el = el.parentElement;
    }
    const rootCs = scroller ? win.getComputedStyle(scroller) : null;
    if (rootCs && (rootCs.overscrollBehaviorY === "none" || rootCs.overscrollBehaviorY === "contain")) {
      return false;
    }
    return true;
  }

  _reset(notifyCancel) {
    if (notifyCancel && this._pulling) {
      try {
        this.sendAsyncMessage("JoanPTR:Cancel");
      } catch (_) {}
    }
    this._armed = false;
    this._pulling = false;
    this._ready = false;
  }

  handleEvent(event) {
    const win = this.contentWindow;
    const doc = this.document;
    if (!win || !doc) {
      return;
    }

    switch (event.type) {
      case "touchstart": {
        if (event.touches.length !== 1 || !this._canPullFromHere(event.composedTarget || event.target, win, doc)) {
          this._reset(true);
          return;
        }
        const t = event.touches[0];
        this._startX = t.clientX;
        this._startY = t.clientY;
        this._armed = true;
        this._pulling = false;
        this._ready = false;
        break;
      }
      case "touchmove": {
        if (!this._armed) {
          return;
        }
        if (event.touches.length !== 1 || win.scrollY > 1) {
          this._reset(true);
          return;
        }
        const t = event.touches[0];
        const dx = t.clientX - this._startX;
        const dy = t.clientY - this._startY;

        if (dy < -6) {
          this._reset(true);
          return;
        }
        if (!this._pulling) {
          if (Math.abs(dx) > 16 && Math.abs(dx) > dy * 0.75) {
            this._reset(false);
            return;
          }
          if (dy >= DEADZONE_PX && dy > Math.abs(dx) * 1.7) {
            this._pulling = true;
          } else {
            return;
          }
        }

        const progress = Math.max(0, Math.min(1.3, (dy - DEADZONE_PX) / PULL_SPAN_PX));
        const ready = progress >= 1.0;
        const now = win.performance.now();
        if (ready !== this._ready || now - this._lastSend >= 16) {
          this._ready = ready;
          this._lastSend = now;
          try {
            this.sendAsyncMessage("JoanPTR:Update", { progress, ready });
          } catch (_) {}
        }
        break;
      }
      case "touchend": {
        if (this._pulling && this._ready) {
          try {
            this.sendAsyncMessage("JoanPTR:Reload");
          } catch (_) {}
          this._reset(false);
        } else {
          this._reset(true);
        }
        break;
      }
      case "touchcancel": {
        this._reset(true);
        break;
      }
    }
  }
}
