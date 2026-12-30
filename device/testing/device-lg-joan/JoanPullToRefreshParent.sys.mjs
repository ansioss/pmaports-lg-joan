// SPDX-FileCopyrightText: 2026 AnsiOSS <ansioss@posteo.de>
// SPDX-License-Identifier: MIT
// Touch Pull-to-Refresh parent actor rendering indicator in Chrome UI & reloading tab.

const Ci = Components.interfaces;
const HTML_NS = "http://www.w3.org/1999/xhtml";
const SVG_NS = "http://www.w3.org/2000/svg";

export class JoanPullToRefreshParent extends JSWindowActorParent {
  _getIndicator(browser) {
    const stack = browser?.parentNode;
    if (!stack) {
      return null;
    }
    let badge = stack.querySelector(".joan-ptr-badge");
    if (!badge) {
      const doc = browser.ownerDocument;
      badge = doc.createElementNS(HTML_NS, "div");
      badge.className = "joan-ptr-badge";
      badge.style.cssText = [
        "position: absolute",
        "top: 0",
        "left: calc(50% - 20px)",
        "width: 40px",
        "height: 40px",
        "border-radius: 20px",
        "background: rgba(30, 34, 42, 0.94)",
        "border: 1.5px solid rgba(255, 255, 255, 0.16)",
        "box-shadow: 0 4px 12px rgba(0, 0, 0, 0.35)",
        "display: flex",
        "align-items: center",
        "justify-content: center",
        "pointer-events: none",
        "z-index: 2147483647",
        "opacity: 0",
        "transform: translateY(-48px)",
        "transition: opacity 120ms ease, background-color 120ms ease",
      ].join(";");

      const svg = doc.createElementNS(SVG_NS, "svg");
      svg.setAttribute("width", "22");
      svg.setAttribute("height", "22");
      svg.setAttribute("viewBox", "0 0 24 24");
      svg.setAttribute("fill", "none");
      svg.setAttribute("stroke", "#e5e7eb");
      svg.setAttribute("stroke-width", "2.4");
      svg.setAttribute("stroke-linecap", "round");
      svg.setAttribute("stroke-linejoin", "round");

      const path1 = doc.createElementNS(SVG_NS, "path");
      path1.setAttribute("d", "M21 12a9 9 0 1 1-2.64-6.36");
      const path2 = doc.createElementNS(SVG_NS, "polyline");
      path2.setAttribute("points", "21 3 21 9 15 9");
      svg.appendChild(path1);
      svg.appendChild(path2);
      badge.appendChild(svg);
      stack.appendChild(badge);
    }
    return badge;
  }

  _hideBadge(browser) {
    const badge = browser?.parentNode?.querySelector(".joan-ptr-badge");
    if (badge) {
      badge.style.transition = "transform 160ms ease, opacity 160ms ease";
      badge.style.opacity = "0";
      badge.style.transform = "translateY(-48px)";
    }
  }

  receiveMessage(msg) {
    const browser = this.browsingContext?.top?.embedderElement;
    if (!browser) {
      return;
    }

    switch (msg.name) {
      case "JoanPTR:Update": {
        const { progress, ready } = msg.data;
        const badge = this._getIndicator(browser);
        if (!badge) {
          return;
        }
        const y = Math.round(-40 + Math.min(1.25, progress) * 56);
        const deg = Math.round(progress * 260);
        badge.style.transition = "background-color 120ms ease";
        badge.style.opacity = String(Math.min(1, 0.25 + progress * 0.85));
        badge.style.transform = `translateY(${y}px)`;
        badge.style.background = ready ? "rgba(37, 99, 235, 0.96)" : "rgba(30, 34, 42, 0.94)";
        if (badge.firstChild) {
          badge.firstChild.style.transform = `rotate(${deg}deg)`;
        }
        break;
      }
      case "JoanPTR:Cancel": {
        this._hideBadge(browser);
        break;
      }
      case "JoanPTR:Reload": {
        this._hideBadge(browser);
        try {
          this.browsingContext.top.reload(Ci.nsIWebNavigation.LOAD_FLAGS_NONE);
        } catch (_) {
          browser.reload?.();
        }
        break;
      }
    }
  }
}
