# -*- coding: utf-8 -*-
"""Builds the .cur files (and preview.png) from ../images.

Run:  python build-cursors.py
Requires Pillow + numpy.
"""
import os
import struct

import numpy as np
from PIL import Image, ImageDraw

PKG = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.abspath(os.path.join(PKG, "..", "images"))
OUT = PKG

# state file -> (Windows cursor role, hotspot rule)
MAP = [
    ("Normal",      "Arrow",       "pointer"),
    ("Help",        "Help",        "symbol_center"),
    ("Working",     "AppStarting", "symbol_center"),
    ("Busy",        "Wait",        "symbol_center"),
    ("Precision",   "Crosshair",   "symbol_center"),
    ("Text",        "IBeam",       "symbol_center"),
    ("Handwriting", "NWPen",       "symbol_bottom"),
    ("Unavailable", "No",          "symbol_center"),
    ("Move",        "SizeAll",     "art_center"),
    ("Horizontal",  "SizeWE",      "art_center"),
    ("Diagonal",    "SizeNESW",    "art_center"),
    ("Alternate",   "UpArrow",     "pointer"),
    ("Vertical",    "SizeNS",      "art_center"),
    ("Diagonal2",   "SizeNWSE",    "art_center"),
    ("Link",        "Hand",        "pointer"),
    ("Extra",       "Person",      "pointer"),
]

SIZES = [32, 40, 48, 56, 64, 72, 80, 88, 96, 112, 128, 160, 192, 224, 256]
FILL = 1.00          # 1.00 = the picture is used exactly as it is, no extra margin
HALO = 0.0           # no outline: the pictures are shown as they are


# ---------------------------------------------------------------- image probing
def components(mask):
    """4-connected regions, via row runs + union find (no scipy needed)."""
    h, w = mask.shape
    parent = []

    def find(a):
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a

    def union(a, b):
        ra, rb = find(a), find(b)
        if ra != rb:
            parent[max(ra, rb)] = min(ra, rb)

    runs = {}
    for y in range(h):
        row = mask[y]
        if not row.any():
            continue
        edges = np.flatnonzero(np.diff(np.concatenate(([0], row.view(np.int8), [0]))))
        cur = []
        for s, e in zip(edges[0::2], edges[1::2]):
            lab = len(parent)
            parent.append(lab)
            cur.append((int(s), int(e), lab))
        runs[y] = cur
        if y - 1 in runs:
            for s, e, lab in cur:
                for ps, pe, plab in runs[y - 1]:
                    if s < pe and ps < e:
                        union(lab, plab)

    groups = {}
    for y, cur in runs.items():
        for s, e, lab in cur:
            root = find(lab)
            g = groups.setdefault(root, [w, h, 0, 0, 0])
            g[0] = min(g[0], s)
            g[1] = min(g[1], y)
            g[2] = max(g[2], e)
            g[3] = max(g[3], y + 1)
            g[4] += e - s
    return [tuple(g) for g in groups.values() if g[4] >= 18]


def icon_of(im):
    """The little symbol drawn in the upper-left corner of a state picture."""
    a = np.asarray(im)
    r, g, b = (a[..., i].astype(int) for i in range(3))
    lum = (r * 299 + g * 587 + b * 114) // 1000
    ink = (a[..., 3] > 60) & (lum < 245)
    W, H = im.size
    boxes = [c for c in components(ink)
             if c[0] < W * 0.6 and c[1] < H * 0.65 and c[4] < W * H * 0.22]
    if not boxes:
        return None
    x0, y0, x1, y1, area = min(boxes, key=lambda c: c[0] ** 2 + c[1] ** 2)
    sub = ink[y0:y1, x0:x1]
    ys, xs = np.nonzero(sub)
    return {"box": (x0, y0, x1, y1), "xs": xs + x0, "ys": ys + y0, "area": area}


def hotspot(rule, im, icon):
    W, H = im.size
    if icon:
        x0, y0, x1, y1 = icon["box"]
        cx, cy = (x0 + x1) / 2.0, (y0 + y1) / 2.0
        if rule == "pointer":
            # tip of the pale arrow: the corner closest to the top-left
            i = int(np.argmin(icon["xs"] + icon["ys"]))
            return float(icon["xs"][i]), float(icon["ys"][i])
        if rule == "symbol_center":
            return cx, cy
        if rule == "symbol_bottom":
            return cx, float(y1) - 1
    return W / 2.0, H / 2.0


def load(name):
    im = Image.open(os.path.join(SRC, name + ".png")).convert("RGBA")
    a = np.asarray(im)
    ys, xs = np.where(a[..., 3] > 8)
    im = im.crop((int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1))
    return im, icon_of(im)


# ---------------------------------------------------------------- .cur writing
def dilate(mask, r):
    """Square dilation by r pixels, separable so it stays fast."""
    out = mask
    for _ in range(2):
        acc = out.copy()
        for shift in range(1, r + 1):
            acc[:-shift, :] |= out[shift:, :]
            acc[shift:, :] |= out[:-shift, :]
        out = acc
        acc = out.copy()
        for shift in range(1, r + 1):
            acc[:, :-shift] |= out[:, shift:]
            acc[:, shift:] |= out[:, :-shift]
        out = acc
    return out


def render(im, hot, size, halo):
    S = size
    ss = 4
    canvas = Image.new("RGBA", (S * ss, S * ss), (0, 0, 0, 0))
    inner = S * ss * FILL
    k = min(inner / im.size[0], inner / im.size[1])
    w, h = max(1, round(im.size[0] * k)), max(1, round(im.size[1] * k))
    art = im.resize((w, h), Image.LANCZOS)
    ox, oy = (S * ss - w) // 2, (S * ss - h) // 2

    if halo > 0:
        alpha = np.zeros((S * ss, S * ss), dtype=bool)
        alpha[oy:oy + h, ox:ox + w] = np.asarray(art.getchannel("A")) > 40
        grown = dilate(alpha, max(1, int(round(halo * ss))))
        white = Image.new("RGBA", (S * ss, S * ss), (255, 255, 255, 0))
        white.putalpha(Image.fromarray((grown * 255).astype(np.uint8), "L"))
        canvas = Image.alpha_composite(canvas, white)
    canvas.alpha_composite(art, (ox, oy))

    out = canvas.resize((S, S), Image.LANCZOS)
    hx = int(round((hot[0] * k + ox) / ss))
    hy = int(round((hot[1] * k + oy) / ss))
    return out, (min(max(hx, 0), S - 1), min(max(hy, 0), S - 1))


def bitmap(img):
    w, h = img.size
    a = np.asarray(img)
    bgra = np.dstack([a[..., 2], a[..., 1], a[..., 0], a[..., 3]]).astype(np.uint8)
    xor = bgra[::-1].tobytes()
    stride = ((w + 31) // 32) * 4
    # AND mask: one bit per pixel, bit set where the pixel is transparent
    padded = np.zeros((h, stride * 8), dtype=np.uint8)
    padded[:, :w] = (a[::-1, :, 3] < 128)
    mask = np.packbits(padded, axis=1)
    rows = mask.tobytes()
    head = struct.pack("<IiiHHIIiiII", 40, w, h * 2, 1, 32, 0, len(xor) + len(rows), 0, 0, 0, 0)
    return head + xor + rows


def write_cur(path, frames):
    n = len(frames)
    head = struct.pack("<HHH", 0, 2, n)
    table = b""
    blobs = []
    offset = 6 + 16 * n
    for img, (hx, hy) in frames:
        data = bitmap(img)
        w, h = img.size
        table += struct.pack("<BBBBHHII", w % 256, h % 256, 0, 0, hx, hy, len(data), offset)
        offset += len(data)
        blobs.append(data)
    with open(path, "wb") as f:
        f.write(head + table + b"".join(blobs))


# ---------------------------------------------------------------- main
def build():
    for state, role, rule in MAP:
        im, icon = load(state)
        hot = hotspot(rule, im, icon)
        frames = [render(im, hot, s, HALO * s) for s in SIZES]
        write_cur(os.path.join(OUT, state + ".cur"), frames)
        print("%-12s %-12s art=%sx%s hot=(%.1f, %.1f)" % (state, role, im.size[0], im.size[1], hot[0], hot[1]))


def preview():
    cell, cols, rows = 132, 8, 2
    canvas = Image.new("RGB", (cell * cols, 74 + cell * rows + 46), (255, 255, 255))
    d = ImageDraw.Draw(canvas)
    d.text((16, 16), "Cinnamoroll Cursors", fill=(40, 40, 40))
    d.text((16, 40), "16 states - click install.bat to use them", fill=(120, 120, 120))
    for i, (state, role, _) in enumerate(MAP):
        cur = os.path.join(OUT, state + ".cur")
        d_raw = open(cur, "rb").read()
        _, _, cnt = struct.unpack("<HHH", d_raw[:6])
        best = None
        for j in range(cnt):
            w, h, _, _, hx, hy, nb, off = struct.unpack("<BBBBHHII", d_raw[6 + 16 * j:22 + 16 * j])
            ww = w or 256
            blob = d_raw[off:off + nb]
            hdr = struct.unpack("<IiiHHIIiiII", blob[:40])
            bw, bh = hdr[1], hdr[2] // 2
            arr = np.frombuffer(blob[40:40 + bw * 4 * bh], np.uint8).reshape(bh, bw, 4)[::-1]
            rgba = np.dstack([arr[..., 2], arr[..., 1], arr[..., 0], arr[..., 3]])
            img = Image.fromarray(rgba, "RGBA")
            if best is None or abs(ww - 64) < abs(best[0] - 64):
                best = (ww, img)
        im = best[1].resize((cell - 24, cell - 24), Image.LANCZOS)
        x, y = (i % cols) * cell, 74 + (i // cols) * cell
        canvas.paste(im, (x + 12, y + 6), im)
        d.text((x + 10, y + cell - 26), state, fill=(30, 30, 30))
        d.text((x + 10, y + cell - 12), role, fill=(135, 135, 135))
    for c in range(cols + 1):
        d.line([(c * cell, 74), (c * cell, 74 + cell * rows)], fill=(232, 232, 232))
    for r in range(rows + 1):
        d.line([(0, 74 + r * cell), (cell * cols, 74 + r * cell)], fill=(232, 232, 232))
    canvas.save(os.path.join(OUT, "preview.png"))
    print("preview.png written")


if __name__ == "__main__":
    build()
    preview()
