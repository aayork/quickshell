// Picture-in-picture button for web videos, like Firefox's: hover a video and
// a small button appears bottom-right, above the
// player's controls; click it to pop the video out
// (Hyprland's browser-pip rule then parks the player bottom-right). Alt+P
// toggles PiP for the hovered or playing video without the mouse.
//
// The button lives in a closed shadow root on a fixed-position host, so page
// CSS can't restyle it and it never shifts the page's layout. Colours come
// from theme.js (rendered from themed/helium-pip.js.tpl).

(() => {
  if (globalThis.__aayorkPipLoaded) return;
  globalThis.__aayorkPipLoaded = true;
  if (!document.pictureInPictureEnabled) return;

  const theme = globalThis.__aayorkPipTheme || {
    bg: "#151211", fg: "#d0cac8", accent: "#c19e90", accentFg: "#1d1816",
  };

  // Ignore thumbnails, ads and hover previews.
  const MIN_W = 240;
  const MIN_H = 135;
  const HIDE_DELAY = 1500;
  // Room left under the button for the page's player controls. Other players
  // often stack a progress/time row on top of the buttons, about 90px in all.
  const YOUTUBE = /(^|\.)youtube(-nocookie)?\.com$/.test(location.hostname);
  const CONTROLS_GAP = YOUTUBE ? 72 : 104;

  const host = document.createElement("div");
  host.style.cssText =
    "all:initial;position:fixed;top:0;left:0;width:0;height:0;z-index:2147483647;pointer-events:none;";
  const root = host.attachShadow({ mode: "closed" });
  root.innerHTML = `
    <style>
      button {
        all: initial;
        position: fixed;
        display: flex;
        align-items: center;
        justify-content: center;
        width: 36px;
        height: 36px;
        box-sizing: border-box;
        background: color-mix(in srgb, ${theme.bg} 82%, transparent);
        color: ${theme.fg};
        border: 2px solid color-mix(in srgb, ${theme.fg} 25%, transparent);
        border-radius: 0;
        cursor: pointer;
        pointer-events: auto;
        opacity: 0;
        visibility: hidden;
        transition: opacity 120ms ease, visibility 0s linear 120ms;
      }
      button.shown {
        opacity: 1;
        visibility: visible;
        transition: opacity 120ms ease;
      }
      button:hover, button.active {
        background: ${theme.accent};
        color: ${theme.accentFg};
        border-color: ${theme.accent};
      }
      svg { width: 20px; height: 20px; display: block; }
    </style>
    <button type="button" title="Picture-in-picture (Alt+P)" aria-label="Picture-in-picture">
      <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="square">
        <rect x="3" y="5" width="18" height="14"/>
        <rect x="12" y="12" width="6" height="4" fill="currentColor" stroke-width="1"/>
      </svg>
    </button>`;
  const button = root.querySelector("button");

  let target = null;   // video the button is attached to
  let hideTimer = 0;
  let lastX = -1;
  let lastY = -1;
  let frame = 0;

  const attach = () => {
    if (!host.isConnected) (document.body || document.documentElement).appendChild(host);
  };

  const usable = (v) => {
    if (!v.isConnected || v.readyState === 0 && !v.currentSrc) return false;
    const r = v.getBoundingClientRect();
    return r.width >= MIN_W && r.height >= MIN_H;
  };

  const videos = () => Array.from(document.getElementsByTagName("video")).filter(usable);

  const area = (v) => {
    const r = v.getBoundingClientRect();
    return r.width * r.height;
  };

  // On YouTube the player box, not the picture inside it: its control row
  // spans the letterbox bars, and hovering those should count too.
  const boxOf = (v) => YOUTUBE && v.closest(".html5-video-player") || v;

  const videoAt = (x, y) => {
    let best = null;
    for (const v of videos()) {
      const r = boxOf(v).getBoundingClientRect();
      if (x < r.left || x > r.right || y < r.top || y > r.bottom) continue;
      if (!best || area(v) > area(best)) best = v;
    }
    return best;
  };

  const place = () => {
    if (!target) return;
    const r = boxOf(target).getBoundingClientRect();
    // Bottom-right, just above the player's own control bar.
    const bottom = Math.min(r.bottom, innerHeight);
    const top = Math.max(r.top + 12, bottom - CONTROLS_GAP - 36);
    button.style.left = `${Math.round(r.right - 36 - 12)}px`;
    button.style.top = `${Math.round(top)}px`;
    button.classList.toggle("active", document.pictureInPictureElement === target);
  };

  const show = (v) => {
    clearTimeout(hideTimer);
    attach();
    target = v;
    place();
    button.classList.add("shown");
  };

  const hide = () => {
    clearTimeout(hideTimer);
    button.classList.remove("shown");
    target = null;
  };

  const hideSoon = () => {
    clearTimeout(hideTimer);
    hideTimer = setTimeout(hide, HIDE_DELAY);
  };

  const toggle = async (v) => {
    try {
      if (document.pictureInPictureElement === v) {
        await document.exitPictureInPicture();
      } else {
        v.disablePictureInPicture = false;
        await v.requestPictureInPicture();
      }
    } catch (e) {
      console.debug("[pip]", e);
    }
    place();
  };

  // Track the pointer; work out the hovered video once per frame at most.
  addEventListener("pointermove", (e) => {
    lastX = e.clientX;
    lastY = e.clientY;
    if (frame) return;
    frame = requestAnimationFrame(() => {
      frame = 0;
      if (document.fullscreenElement) return hide();
      const v = videoAt(lastX, lastY);
      if (v) show(v);
      else if (target) hideSoon();
    });
  }, { capture: true, passive: true });

  document.addEventListener("pointerleave", () => target && hideSoon(), { passive: true });
  addEventListener("scroll", () => target && place(), { capture: true, passive: true });
  addEventListener("resize", () => target && place(), { passive: true });
  document.addEventListener("fullscreenchange", hide);
  document.addEventListener("enterpictureinpicture", place, true);
  document.addEventListener("leavepictureinpicture", place, true);

  // Keep the page's own player from seeing clicks on the button (YouTube
  // would otherwise pause/play the video underneath).
  for (const type of ["pointerdown", "pointerup", "mousedown", "mouseup", "dblclick"]) {
    button.addEventListener(type, (e) => e.stopPropagation());
  }
  button.addEventListener("pointerenter", () => clearTimeout(hideTimer));
  button.addEventListener("click", (e) => {
    e.preventDefault();
    e.stopPropagation();
    if (target) toggle(target);
  });

  // Alt+P: leave PiP if a video here is in it, otherwise pop out the hovered
  // video, else the largest playing one, else the largest one.
  const editable = (el) =>
    el && (el.isContentEditable || /^(INPUT|TEXTAREA|SELECT)$/.test(el.tagName));

  addEventListener("keydown", (e) => {
    if (!e.altKey || e.ctrlKey || e.metaKey || e.shiftKey || e.code !== "KeyP") return;
    if (editable(e.target)) return;
    let v = document.pictureInPictureElement;
    if (!v) {
      const all = videos().sort((a, b) => area(b) - area(a));
      v = videoAt(lastX, lastY) || all.find((x) => !x.paused) || all[0];
    }
    if (!v) return;
    e.preventDefault();
    e.stopPropagation();
    toggle(v);
  }, true);
})();
