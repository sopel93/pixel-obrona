#!/usr/bin/env python3
"""Generuje paski trawy pierwszego planu do uziemienia budynków.

Paski są wycinane wprost z mapy Łąki (ta sama malowana trawa), dostają
nieregularną górną krawędź z kępkami źdźbeł oraz wtapianie (fade) na
dole i bokach, żeby zachodząc na przód podstawy wieży/zamku wyglądały
jak grunt, w który budynek jest wkopany — bez twardego dysku/plinthu.
"""
import math
import random
from PIL import Image, ImageDraw, ImageFilter

MAP = "assets/painted/map_laka.png"
# Czyste fragmenty trawy z mapy (bez drogi, kwiatów i skał).
CROPS = [
    (690, 382, 970, 466),
    (425, 472, 665, 556),
    (745, 92, 1005, 176),
]
W, H = 340, 104


def make_strip(src, seed):
    rng = random.Random(seed)
    img = src.resize((W, H), Image.LANCZOS).convert("RGBA")
    # Lekkie przyciemnienie góry paska: trawa przy ścianie jest w cieniu.
    px = img.load()
    for y in range(H):
        shade = 0.90 + 0.10 * min(1.0, y / 34.0)
        for x in range(W):
            r, g, b, a = px[x, y]
            px[x, y] = (int(r * shade), int(g * shade), int(b * shade), a)

    # Maska alfa: nieregularna górna krawędź (suma sinusów + szum),
    # wtapianie boków i dołu w trawę mapy.
    mask = Image.new("L", (W, H), 0)
    mp = mask.load()
    phase = [rng.uniform(0, 6.28) for _ in range(3)]
    for x in range(W):
        edge = (26 + 7 * math.sin(x / 37.0 + phase[0])
                + 5 * math.sin(x / 13.0 + phase[1])
                + 3 * math.sin(x / 5.0 + phase[2]))
        side = min(1.0, min(x, W - 1 - x) / 46.0)
        side = side * side * (3 - 2 * side)
        for y in range(H):
            top = min(1.0, max(0.0, (y - edge) / 7.0))
            bottom = min(1.0, max(0.0, (H - 1 - y) / 24.0))
            bottom = bottom * bottom * (3 - 2 * bottom)
            mp[x, y] = int(255 * top * side * bottom)
    img.putalpha(mask)

    # Kępki źdźbeł wystające ponad krawędź i drobne kamyczki/grudki.
    draw = ImageDraw.Draw(img)
    greens = [(92, 138, 52, 235), (108, 156, 58, 235), (76, 120, 44, 235),
              (128, 170, 72, 225), (98, 146, 62, 235)]
    for _ in range(95):
        x = rng.uniform(14, W - 14)
        edge = (26 + 7 * math.sin(x / 37.0 + phase[0])
                + 5 * math.sin(x / 13.0 + phase[1])
                + 3 * math.sin(x / 5.0 + phase[2]))
        base_y = edge + rng.uniform(2, 12)
        h = rng.uniform(5, 13)
        lean = rng.uniform(-6, 6)
        color = rng.choice(greens)
        draw.line([(x, base_y), (x + lean, base_y - h)], fill=color, width=2)
        draw.line([(x + 2, base_y), (x + 2 - lean * 0.7, base_y - h * 0.75)],
                  fill=rng.choice(greens), width=2)
    for _ in range(12):
        x = rng.uniform(20, W - 20)
        y = rng.uniform(38, H - 26)
        r = rng.uniform(1.2, 2.4)
        tone = rng.choice([(150, 142, 120, 220), (120, 112, 92, 220),
                           (104, 84, 58, 200)])
        draw.ellipse([x - r, y - r * 0.6, x + r, y + r * 0.6], fill=tone)
    return img.filter(ImageFilter.GaussianBlur(0.9))


def main():
    src = Image.open(MAP).convert("RGB")
    for i, box in enumerate(CROPS):
        strip = make_strip(src.crop(box), seed=1000 + i * 77)
        out = f"assets/painted/grass_strip_{i + 1}.png"
        strip.save(out)
        print(out, strip.size)


if __name__ == "__main__":
    main()
