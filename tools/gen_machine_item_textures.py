"""Icons for the machines' own items (dusts, plates, grindings).
Usage: gen_machine_item_textures.py <vaultnet_machines dir> (needs Pillow)"""
import math, os, random, sys
from PIL import Image

mod = sys.argv[1]
out = f"{mod}/textures"
os.makedirs(out, exist_ok=True)

def canvas(): return Image.new("RGBA", (16, 16), (0, 0, 0, 0))
def px(im, x, y, c):
    if 0 <= x < 16 and 0 <= y < 16: im.putpixel((x, y), tuple(c) + (255,))
def shade(c, k): return tuple(max(0, min(255, int(v * k))) for v in c)

# a heap of dust, tinted by its material
DUSTS = {
    "coal_dust":    (0x30, 0x30, 0x34),
    "iron_dust":    (0xb8, 0xa8, 0x9c),
    "copper_dust":  (0xd8, 0x80, 0x40),
    "tin_dust":     (0xc8, 0xcc, 0xd4),
    "gold_dust":    (0xf0, 0xc8, 0x40),
    "bronze_dust":  (0xc0, 0x80, 0x30),
    "stone_dust":   (0x8c, 0x8c, 0x88),
    "silver_dust":  (0xe0, 0xe4, 0xec),
    "mithril_dust": (0x60, 0x70, 0xe0),
    "nether_dust":  (0xa0, 0x30, 0x30),
}

def heap(base, seed):
    rnd = random.Random(seed)
    im = canvas()
    for y in range(16):
        for x in range(16):
            # a low mound: wide at the bottom, round on top
            top = 6 + (abs(x - 7.5) / 7.5) ** 1.6 * 8
            if y >= top and y <= 14 and 1 <= x <= 14:
                k = 0.75 + rnd.random() * 0.5 - (y - top) * 0.02
                if (x + y) % 5 == 0: k *= 1.15
                px(im, x, y, shade(base, k))
    return im

for i, (name, c) in enumerate(DUSTS.items()):
    heap(c, 100 + i).save(f"{out}/vaultnet_machines_{name}.png")

# copper plate: a flat bevelled sheet
COPPER = (0xd8, 0x80, 0x40)
im = canvas()
for y in range(4, 13):
    for x in range(2, 14):
        edge = x in (2, 13) or y in (4, 12)
        k = 0.7 if edge else (1.1 if (x - y) % 7 == 0 else 1.0)
        px(im, x, y, shade(COPPER, k))
im.save(f"{out}/vaultnet_machines_copper_plate.png")

# graphite: a dark grey bar with a sheen
GRAPH = (0x48, 0x4a, 0x50)
im = canvas()
for y in range(5, 12):
    for x in range(3, 13):
        k = 1.35 if y == 6 else (0.7 if y == 11 or x in (3, 12) else 1.0)
        px(im, x, y, shade(GRAPH, k))
im.save(f"{out}/vaultnet_machines_graphite.png")

# tree grindings: coarse brown chips; sawdust: fine pale heap
rnd = random.Random(7)
im = canvas()
for _ in range(26):
    x, y = rnd.randint(2, 12), rnd.randint(5, 12)
    c = shade((0x8a, 0x5a, 0x30), 0.8 + rnd.random() * 0.4)
    px(im, x, y, c); px(im, x + 1, y, c)
    if rnd.random() < 0.5: px(im, x, y + 1, shade(c, 0.8))
im.save(f"{out}/vaultnet_machines_tree_grindings.png")
heap((0xd8, 0xb8, 0x80), 3).save(f"{out}/vaultnet_machines_sawdust.png")
print("wrote", len(DUSTS) + 4, "icons to", out)
