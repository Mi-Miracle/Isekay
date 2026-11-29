"""Аватар «Бога» для створення героя: золото-білий одяг, німб, сяйво й іскри.
Це лише ПРИМАНКА для екрана вибору — після переродження «бог» стає гобліном (жарт Люмі).
Запуск: python3 godot/tools/gen_god.py. Вихід: assets/art/races/god_<m|f>[_big].png"""
import os, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'art')
OUT = os.path.join(ROOT, 'races')
SRC = {'m': ('hero_big.png', (195, 92)), 'f': ('hero_f_big.png', (206, 76))}

for g, (src, head) in SRC.items():
    im = Image.open(os.path.join(ROOT, src)).convert('RGBA')
    a = np.asarray(im).astype(float)
    rgb, al = a[..., :3], a[..., 3:]
    lum = rgb.mean(axis=2, keepdims=True)
    mx = rgb.max(axis=2, keepdims=True); mn = rgb.min(axis=2, keepdims=True)
    sat = (mx - mn) / np.maximum(mx, 1)
    skin = (rgb[..., :1] > 180) & (rgb[..., 1:2] > 140) & (rgb[..., 2:3] > 110) & (rgb[..., :1] > rgb[..., 2:3] + 25)
    # одяг і волосся — у золото й біле сяйво, шкіру лишаємо
    gold = np.concatenate([lum * 0.75 + 120, lum * 0.65 + 92, lum * 0.3 + 25], axis=2)
    white = np.concatenate([lum * 0.35 + 170, lum * 0.35 + 165, lum * 0.35 + 150], axis=2)
    tone = np.where(lum > 105, white, gold)
    mix = np.where(skin | (lum < 45), 0.0, 0.92)
    out = rgb * (1 - mix) + tone * mix
    out = np.clip(out, 0, 255)
    body = Image.fromarray(np.concatenate([out, al], axis=2).astype(np.uint8), 'RGBA')
    pad = 90
    W, H = im.width + pad * 2, im.height + pad
    canvas = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    # сяйво за спиною
    glow = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    cx, cy = W // 2, int(H * 0.42)
    for r in range(260, 0, -6):
        t = r / 260
        gd.ellipse([cx - r, cy - r * 1.25, cx + r, cy + r * 1.25], fill=(255, 230, 150, int(70 * (1 - t) ** 1.4)))
    for k in range(16):
        ang = k * math.tau / 16
        gd.polygon([(cx, cy), (cx + math.cos(ang - 0.06) * 330, cy + math.sin(ang - 0.06) * 330), (cx + math.cos(ang + 0.06) * 330, cy + math.sin(ang + 0.06) * 330)], fill=(255, 240, 190, 28))
    glow = glow.filter(ImageFilter.GaussianBlur(6))
    canvas.alpha_composite(glow)
    canvas.alpha_composite(body, (pad, pad))
    d = ImageDraw.Draw(canvas)
    hx, hy = head[0] + pad, head[1] + pad - 70
    for w, col in [(14, (255, 220, 120, 90)), (8, (255, 236, 150, 255)), (3, (255, 255, 235, 255))]:
        d.ellipse([hx - 70, hy - 16, hx + 70, hy + 16], outline=col, width=w)
    rng = np.random.default_rng(7 if g == 'm' else 11)
    for i in range(26):
        x, y = rng.integers(20, W - 20), rng.integers(20, H - 40)
        s = rng.integers(4, 11)
        d.polygon([(x, y - s), (x + s * 0.3, y - s * 0.3), (x + s, y), (x + s * 0.3, y + s * 0.3), (x, y + s), (x - s * 0.3, y + s * 0.3), (x - s, y), (x - s * 0.3, y - s * 0.3)], fill=(255, 245, 200, 230))
    big = canvas.resize((int(W * 600 / H), 600), Image.LANCZOS)
    big.save(os.path.join(OUT, f'god_{g}_big.png'))
    canvas.resize((max(1, int(W * 256 / H)), 256), Image.LANCZOS).save(os.path.join(OUT, f'god_{g}.png'))
    print('ok', g, big.size)
