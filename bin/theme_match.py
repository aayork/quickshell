"""Pick the hand-made colour scheme that best fits a picture.

Nothing here invents colours: every palette comes from the scheme library
(themes-library/tinted.json, Tinted Theming) or from the shell's own bundled
themes. The picture only decides which scheme wins, and which of the
scheme's own colours becomes the accent.

    python3 -I theme_match.py <image> [--mode dark|light|auto] [--top N] [--json]
    python3 -I theme_match.py <image> --pick <scheme-id>      # colors.toml for it

Run with -I; it imports nothing from the current directory.
"""
import argparse
import json
import math
import os
import re
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LIBRARY = os.path.join(ROOT, "themes-library", "tinted.json")
BUNDLED = os.path.join(ROOT, "themes")
USER_THEMES = os.path.expanduser("~/.config/aayork-quickshell/themes")


# --- colour maths (OKLab / OKLCH) ------------------------------------------

def _lin(v):
    v /= 255
    return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4


_LIN = [_lin(v) for v in range(256)]


def lab(rgb):
    r, g, b = (_LIN[v] for v in rgb)
    l = (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b) ** (1 / 3)
    m = (0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b) ** (1 / 3)
    s = (0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b) ** (1 / 3)
    return (0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
            1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
            0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s)


def hexlab(h):
    h = h.lstrip("#")
    return lab((int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)))


def lab_hex(L, a, b):
    l = (L + 0.3963377774 * a + 0.2158037573 * b) ** 3
    m = (L - 0.1055613458 * a - 0.0638541728 * b) ** 3
    s = (L - 0.0894841775 * a - 1.2914855480 * b) ** 3
    out = []
    for v in (4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
              -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
              -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s):
        v = min(max(v, 0), 1)
        v = 12.92 * v if v <= 0.0031308 else 1.055 * v ** (1 / 2.4) - 0.055
        out.append(round(v * 255))
    return "#{:02x}{:02x}{:02x}".format(*out)


def chroma(c):
    return math.hypot(c[1], c[2])


def hue(c):
    return math.degrees(math.atan2(c[2], c[1])) % 360


def apart(a, b):
    return abs((b - a + 180) % 360 - 180)


def mix(h1, h2, t=0.5):
    a, b = hexlab(h1), hexlab(h2)
    return lab_hex(*(x + (y - x) * t for x, y in zip(a, b)))


def shade(h, dL):
    L, a, b = hexlab(h)
    return lab_hex(L + dL, a, b)


# --- the library -------------------------------------------------------------

KEYS = ["accent", "selection", "muted", "background", "dark_background",
        "darker_background", "lighter_background", "foreground", "dark_foreground",
        "light_foreground", "bright_foreground", "red", "yellow", "orange", "green",
        "cyan", "blue", "magenta", "brown", "bright_red", "bright_yellow",
        "bright_green", "bright_cyan", "bright_blue", "bright_magenta"]
HUES = ["red", "orange", "yellow", "green", "cyan", "blue", "magenta"]


def from_base(p, light):
    """A base16/base24 palette in this shell's colors.toml names."""
    g = lambda k, fallback=None: p.get(k) or fallback
    deeper = 0.025 if not light else -0.03
    c = dict(
        background=p["base00"],
        lighter_background=p["base01"],
        selection=p["base02"],
        muted=p["base03"],
        dark_foreground=mix(p["base03"], p["base04"]),
        light_foreground=p["base04"],
        foreground=p["base05"],
        bright_foreground=p["base06"],
        red=p["base08"], orange=p["base09"], yellow=p["base0A"], green=p["base0B"],
        cyan=p["base0C"], blue=p["base0D"], magenta=p["base0E"], brown=p["base0F"],
        dark_background=g("base10", shade(p["base00"], -deeper)),
        darker_background=g("base11", shade(p["base00"], -2 * deeper)),
    )
    for key, slot in zip(["bright_red", "bright_yellow", "bright_green", "bright_cyan",
                          "bright_blue", "bright_magenta"],
                         ["base12", "base13", "base14", "base15", "base16", "base17"]):
        c[key] = g(slot, c[key[7:]])
    c["accent"] = c["blue"]
    return c


def read_toml(path):
    text = open(path, encoding="utf-8").read()
    return dict(re.findall(r'^\s*(\w+)\s*=\s*"([^"]*)"', text, re.M))


def load_library():
    schemes = {}
    if os.path.exists(LIBRARY):
        data = json.load(open(LIBRARY, encoding="utf-8"))
        for slug, s in data["schemes"].items():
            p = s["palette"]
            light = hexlab(p["base00"])[0] > 0.6
            schemes["tinted:" + slug] = dict(
                id="tinted:" + slug, name=s["name"], author=s.get("author", ""),
                mode="light" if light else "dark", colors=from_base(p, light),
                source="tinted")
    for folder, source in ((BUNDLED, "bundled"),):
        if not os.path.isdir(folder):
            continue
        for name in sorted(os.listdir(folder)):
            path = os.path.join(folder, name, "colors.toml")
            if not os.path.exists(path):
                continue
            t = read_toml(path)
            if not all(k in t for k in ("background", "foreground", "red", "blue")):
                continue
            light = t.get("mode") == "light" or hexlab(t["background"])[0] > 0.6
            t = {k: v for k, v in t.items() if k in KEYS}
            for k in KEYS:
                t.setdefault(k, t.get(k.replace("bright_", ""), t["foreground"]))
            schemes[f"{source}:{name}"] = dict(
                id=f"{source}:{name}", name=name.replace("-", " ").title(), author="",
                mode="light" if light else "dark", colors=t, source=source)
    for s in schemes.values():
        # The bundled themes were chosen by hand already.
        s["usable"] = s["source"] == "bundled" or usable(s)
    return schemes


# --- the picture ---------------------------------------------------------------

def read_picture(path):
    img = Image.open(path).convert("RGB")
    img.thumbnail((96, 96), Image.Resampling.BOX)
    px = [lab(p) for p in zip(*[iter(img.tobytes())] * 3)]
    n = len(px)
    brightness = sum(p[0] for p in px) / n
    colourful = sum(chroma(p) for p in px) / n

    # k-means in OKLab: the handful of colours the picture is made of.
    k = 7
    step = max(1, n // k)
    centres = [px[i * step] for i in range(k)]
    for _ in range(12):
        groups = [[] for _ in range(k)]
        for p in px:
            j = min(range(k), key=lambda i: sum((x - y) ** 2 for x, y in zip(p, centres[i])))
            groups[j].append(p)
        centres = [tuple(sum(c) / len(g) for c in zip(*g)) if g else centres[i]
                   for i, g in enumerate(groups)]
    clusters = [dict(lab=c, share=len(g) / n) for c, g in zip(centres, groups) if g]

    # Typical strong colour of the picture, and the hue covering most of it.
    weighted = [(min(chroma(p), 0.08), hue(p)) for p in px if chroma(p) > 0.015]
    wheel = [0.0] * 72
    for w, h in weighted:
        wheel[int(h // 5) % 72] += w
    wheel = [sum(wheel[(i + d) % 72] * math.exp(-(d * 5) ** 2 / 392) for d in range(-8, 9))
             for i in range(72)]
    base_hue = max(range(72), key=wheel.__getitem__) * 5 + 2.5 if weighted else None
    strong = sorted(chroma(p) for p in px)
    peak_chroma = strong[int(n * 0.9)]
    return dict(brightness=brightness, colourful=colourful, clusters=clusters,
                base_hue=base_hue, peak_chroma=peak_chroma)


# --- fitting ---------------------------------------------------------------------

def accent_for(pic, scheme_colors):
    """The scheme's own colour that best echoes what stands out in the picture."""
    picks = []
    for c in pic["clusters"]:
        C = chroma(c["lab"])
        if C < 0.03:
            continue
        # Stand-out: colourful, a real part of the picture, not necessarily the biggest.
        picks.append((min(C, 0.1) * c["share"], hue(c["lab"])))
    if not picks:
        return scheme_colors["blue"], "blue"
    target = max(picks)[1]
    best, best_key = None, "blue"
    for key in HUES:
        c = hexlab(scheme_colors[key])
        if chroma(c) < 0.04:
            continue
        d = apart(target, hue(c))
        if best is None or d < best:
            best, best_key = d, key
    return scheme_colors[best_key], best_key


def usable(s):
    """Leave out schemes that wouldn't work as a desktop: coloured surfaces,
    text that is hard to read, terminal colours lost in the background."""
    c = s["colors"]
    bg = hexlab(c["background"])
    if any(chroma(hexlab(c[k])) > 0.05 for k in ("background", "lighter_background",
                                                  "selection", "dark_background")):
        return False
    if abs(hexlab(c["foreground"])[0] - bg[0]) < 0.5:
        return False
    if abs(hexlab(c["selection"])[0] - bg[0]) > 0.3:
        return False
    hues = [hexlab(c[k]) for k in HUES]
    if sorted(abs(h[0] - bg[0]) for h in hues)[3] < 0.3:
        return False
    # Seven terminal colours that are really seven colours, each roughly the
    # colour its name says (OKLCH hues: red ~25, green ~140, blue ~260).
    if sum(chroma(h) > 0.04 for h in hues) < 5:
        return False
    for key, centre, spread in (("red", 25, 40), ("green", 140, 45), ("blue", 255, 50)):
        h = hexlab(c[key])
        if chroma(h) > 0.03 and apart(hue(h), centre) > spread:
            return False
    return True


def score(pic, s, mode):
    c = s["colors"]
    bg = hexlab(c["background"])
    if (bg[0] > 0.6) != (mode == "light") or not s["usable"]:
        return None

    # 1. The surfaces: the picture's main hue, about as tinted as the picture.
    want_tint = min(pic["colourful"] * 0.45, 0.03)
    if pic["base_hue"] is None or want_tint < 0.004:
        wa = wb = 0.0
    else:
        wa = want_tint * math.cos(math.radians(pic["base_hue"]))
        wb = want_tint * math.sin(math.radians(pic["base_hue"]))
    tint_err = math.hypot(bg[1] - wa, bg[2] - wb) / 0.02
    # Deep pictures like deep backgrounds, misty ones lighter.
    if mode == "dark":
        want_L = 0.18 + 0.09 * min(max((pic["brightness"] - 0.2) / 0.55, 0), 1)
    else:
        want_L = 0.95
    light_err = abs(bg[0] - want_L) / 0.06

    # 2. The colours: every part of the picture should have a near relative in
    #    the scheme (lightness counts less than colour).
    pal = [hexlab(c[k]) for k in ("background", "lighter_background", "selection", "muted",
                                   "foreground", *HUES, "brown")]
    fit = tot = 0.0
    for cl in pic["clusters"]:
        w = cl["share"] * (0.02 + chroma(cl["lab"]))
        L, a, b = cl["lab"]
        d = min(math.sqrt(0.25 * (L - p[0]) ** 2 + (a - p[1]) ** 2 + (b - p[2]) ** 2) for p in pal)
        fit += w * d
        tot += w
    fit_err = fit / tot / 0.04

    # 3. Loudness: the scheme's colours should be about as strong as the
    #    picture's, and being louder costs twice as much as being quieter.
    loud = sorted(chroma(hexlab(c[k])) for k in HUES)[3]
    want_loud = min(max(0.06 + pic["peak_chroma"] * 0.55, 0.07), 0.15)
    over = loud - want_loud
    loud_err = (over * 2 if over > 0 else -over) / 0.03

    total = 1.3 * tint_err + 0.6 * light_err + 1.0 * fit_err + 1.0 * loud_err
    return total


def rank(pic, schemes, mode):
    out = []
    for s in schemes.values():
        v = score(pic, s, mode)
        if v is not None:
            out.append((v, s))
    out.sort(key=lambda t: t[0])
    return out


def colors_toml(s, pic):
    c = dict(s["colors"])
    c["accent"], _ = accent_for(pic, c)
    order = ["accent", "selection", "muted", None,
             "background", "dark_background", "darker_background", "lighter_background", None,
             "foreground", "dark_foreground", "light_foreground", "bright_foreground", None,
             "red", "yellow", "orange", "green", "cyan", "blue", "magenta", "brown", None,
             "bright_red", "bright_yellow", "bright_green", "bright_cyan", "bright_blue",
             "bright_magenta"]
    credit = s["name"] + (f" by {s['author']}" if s["author"] else "")
    lines = [f"# From {credit} ({s['id']})", f'mode = "{s["mode"]}"', ""]
    for k in order:
        lines.append("" if k is None else '{:<18} = "{}"'.format(k, c[k]))
    return "\n".join(lines)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("image")
    ap.add_argument("--mode", default="auto", choices=["auto", "dark", "light"])
    ap.add_argument("--top", type=int, default=5)
    ap.add_argument("--pick")
    ap.add_argument("--json", action="store_true")
    a = ap.parse_args()

    pic = read_picture(a.image)
    mode = a.mode if a.mode != "auto" else ("light" if pic["brightness"] > 0.80 else "dark")
    schemes = load_library()
    if a.pick:
        if a.pick not in schemes:
            sys.exit(f"No scheme {a.pick}")
        print(colors_toml(schemes[a.pick], pic))
        return
    ranked = rank(pic, schemes, mode)[: a.top]
    if a.json:
        print(json.dumps([dict(id=s["id"], name=s["name"], author=s["author"], score=round(v, 3),
                               accent=accent_for(pic, s["colors"])[0], colors=s["colors"])
                          for v, s in ranked]))
    else:
        for v, s in ranked:
            print(f"{v:6.2f}  {s['id']:<40} {s['name']}")


if __name__ == "__main__":
    main()
