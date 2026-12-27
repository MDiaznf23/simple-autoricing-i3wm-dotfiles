#!/bin/bash
# Takes pictures of the desktop with every wallpaper, then makes two images for the readme:
#   showcase.webp  animated: one capsule for each wallpaper, they open one by one and show the desktop
#   gallery.png    every wallpaper, its colors, and the desktop with a different panel open
#
#   Screenshot/showcase.sh              the wallpapers in this repo
#   Screenshot/showcase.sh a.jpg b.png  your own, up to 6
#   ENGINE=warnaza Screenshot/showcase.sh
#
# It takes a minute or two. Do not touch the mouse or keyboard while it runs.
# Dolphin is closed when the colors change. Your own wallpaper comes back at the end.
WALLS=(); for w in "${@:1:6}"; do WALLS+=("$(realpath "$w")"); done
cd "$(dirname "$(readlink -f "$0")")" || exit 1
ENGINE="${ENGINE:-m3wal}"
PANELS=(menu launcher control settings wallpaper help)          # for gallery.png, one for each wallpaper
[ $# -gt 0 ] || WALLS=(../Wallpapers/{purpled-night.jpg,celestia.jpg,mountain.jpg,cloud.jpg,fabrizio-conti-c3wsMnxQZDw-unsplash.jpg,"Lofi - Study.png"})
for w in "${WALLS[@]}"; do [ -f "$w" ] || { echo "Not found: $w"; exit 1; }; done
python3 -c 'from PIL import features; assert features.check("webp")' 2>/dev/null || { echo "Needs: sudo pacman -S python-pillow libwebp"; exit 1; }
pgrep -x yazna >/dev/null || { echo "Yazna is not running"; exit 1; }

T=$(mktemp -d)
F="$HOME/.cache/yazna/colors.json"
OLD=$(jq -r '.wallpaper // empty' "$F"); OLD_ENGINE=m3wal
jq -e '.colors.dark0' "$F" >/dev/null 2>&1 && OLD_ENGINE=warnaza
SPACE=$(i3-msg -t get_workspaces | jq -r '.[] | select(.focused).name')
QUIET=$(yazna msg dnd)                        # no notifications in the pictures; the answer is the new state
[ "$QUIET" = off ] && yazna msg dnd >/dev/null
finish() {
    echo "Putting your wallpaper back"
    [ -f "$OLD" ] && "$OLD_ENGINE" "$OLD" >/dev/null 2>&1
    i3-msg workspace "$SPACE" >/dev/null
    sleep 1; [ "$QUIET" = on ] && yazna msg dnd >/dev/null
    rm -r "$T"
}
trap finish EXIT
trap 'exit 1' INT TERM

i3-msg workspace showcase >/dev/null          # an empty workspace, so the dock is visible
shoot() {   # panel, file
    yazna msg "$1" >/dev/null; sleep 1.5
    import -silent -window root "$2"
    yazna msg "$1" >/dev/null; sleep 0.6
}
N=${#WALLS[@]}
for i in "${!WALLS[@]}"; do
    echo "[$((i + 1))/$N] $(basename "${WALLS[i]}")"
    "$ENGINE" "$(readlink -f "${WALLS[i]}")" --mode auto >/dev/null 2>&1
    sleep 2.5
    shoot dashboard "$T/a$i.png"
    shoot "${PANELS[i]}" "$T/b$i.png"
done

echo "Making the images, this can take a minute"
python3 - "$T" "${WALLS[@]}" <<'PY' || exit 1
import sys
from functools import lru_cache
from PIL import Image, ImageDraw, ImageStat          # Pillow comes with m3wal

folder, walls = sys.argv[1], sys.argv[2:]
n = len(walls)
load = lambda name: Image.open(f"{folder}/{name}.png").convert("RGB")
W, H = load("a0").size
SMOOTH = Image.LANCZOS

def fill(path, w, h):                                # like feh --bg-fill
    im = Image.open(path).convert("RGB")
    s = max(w / im.width, h / im.height)
    im = im.resize((max(w, round(im.width * s)), max(h, round(im.height * s))), SMOOTH)
    x, y = (im.width - w) // 2, (im.height - h) // 2
    return im.crop((x, y, x + w, y + h))

@lru_cache(maxsize=None)
def rounded(w, h, r):                                # drawn 4 times larger for smooth edges
    m = Image.new("L", (w * 4, h * 4), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, w * 4 - 1, h * 4 - 1), r * 4, fill=255)
    return m.resize((w, h), SMOOTH)

# ── showcase.webp ───────────────────────────────────────────────────────────
w = 1040; h = round(w * H / W)
GAP, SMALL = 10, 70
BIG = w - (n - 1) * (SMALL + GAP)
desk = [load(f"a{i}").resize((w, h), SMOOTH) for i in range(n)]
paper = [fill(p, w, h) for p in walls]

def best(im):                                        # the part with the most detail, for the closed capsule
    detail = lambda x: sum(ImageStat.Stat(im.crop((x, h // 8, x + SMALL, h * 7 // 8))).stddev)
    return max(range(w // 5, w * 4 // 5 - SMALL, 15), key=detail) + SMALL / 2
middle = [best(p) for p in paper]

def picture(sizes):
    out, x = Image.new("RGBA", (w, h)), 0.0
    for i, size in enumerate(sizes):
        t = (size - SMALL) / (BIG - SMALL)           # 0 closed, 1 open
        a, b = round(x), round(x + size)
        center = middle[i] * (1 - t) + w / 2 * t
        left = round(min(max(center - size / 2, 0), w - (b - a)))
        box = (left, 0, left + b - a, h)
        part = paper[i].crop(box)
        if t > 0.55:                                 # first the whole wallpaper, then the desktop in its colors
            part = Image.blend(part, desk[i].crop(box), (t - 0.55) / 0.45)
        out.paste(part, (a, 0), rounded(b - a, h, SMALL // 2))
        x += size + GAP
    return out

frames, times, STEPS = [], [], 14
for k in range(n):
    for s in range(STEPS if n > 1 else 1):
        t = s / STEPS; t = t * t * (3 - 2 * t)
        sizes = [SMALL] * n
        sizes[k] = BIG - (BIG - SMALL) * t
        if n > 1: sizes[(k + 1) % n] = SMALL + (BIG - SMALL) * t
        frames.append(picture(sizes)); times.append(32 if s else 1600)
frames[0].save("showcase.webp", save_all=True, append_images=frames[1:], duration=times, loop=0, quality=80, method=4)

# ── gallery.png ─────────────────────────────────────────────────────────────
def colors(im):
    found = []
    counts = im.resize((160, 90)).quantize(24).convert("RGB").getcolors(256)
    for _, c in sorted(counts, reverse=True):
        if all(sum(abs(x - y) for x, y in zip(c, f)) > 45 for f in found): found.append(c)
    return sorted(found[:5], key=sum)

cols = 3 if n > 4 else 2 if n > 1 else 1
w = 760; h = round(w * H / W)
GAP, TH = 34, 62; TW = round(TH * W / H); foot = TH + 18
rows = -(-n // cols)
out = Image.new("RGBA", ((w + GAP) * cols - GAP, (h + foot + GAP) * rows - GAP))
for i in range(n):
    x, y = (w + GAP) * (i % cols), (h + foot + GAP) * (i // cols)
    out.paste(load(f"b{i}").resize((w, h), SMOOTH), (x, y), rounded(w, h, 16))
    thumb = fill(walls[i], TW, TH); y += h + 18
    out.paste(thumb, (x, y), rounded(TW, TH, 10))
    D = 34
    for k, c in enumerate(colors(paper[i])):
        px, py = x + TW + 20 + k * (D + 10), y + (TH - D) // 2
        out.paste((128, 128, 128, 255), (px - 1, py - 1), rounded(D + 2, D + 2, D // 2 + 1))
        out.paste(c + (255,), (px, py), rounded(D, D, D // 2))
out.save("gallery.png", optimize=True)
PY
echo "Done: $PWD/showcase.webp and gallery.png"
