"""Builds the 6-frame looping gallop (Crazy Horse's stallion) and leap (Nai Khanom Tom's fiery tiger)
FX sheets, in the same spirit as Caesar's marching legionaries (6 looping frames).

    /tmp/gunarok_tools_venv/bin/python tools/generate_fx_anim.py

Reads the original single-pose sheets from art_source/fx_originals/ and writes
assets/sprites/fx/{crazyhorse_spirit_charge,naikhanomtom_tiger_aura}.png  (864x144 = 6 x 144x144)
and the matching *_frames.tres (looping).
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "art_source" / "fx_originals"
OUT = ROOT / "assets" / "sprites" / "fx"
N = 6
C = 144


def cell(sheet, i):
    return np.array(sheet.crop((i * C, 0, i * C + C, C)))


def smooth(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


# ===================================================================== horse
def horse_frame(src, f):
    phi = 2 * math.pi * f / N
    ys, xs = np.mgrid[0:C, 0:C].astype(np.float64)
    # global bob + pitch about the barrel
    bob = -3.2 * math.sin(2 * phi + 0.4)
    ang = 0.045 * math.sin(2 * phi + 1.3)
    cx, cy = 72.0, 78.0
    x0 = xs - cx
    y0 = ys - cy - bob
    sx = math.cos(ang) * x0 + math.sin(ang) * y0 + cx
    sy = -math.sin(ang) * x0 + math.cos(ang) * y0 + cy

    belly, feet = 79.0, 104.0
    w = smooth((sy - belly) / (feet - belly)) ** 1.1
    front = smooth((sx - 70.0) / 14.0)  # 1 on the forelegs, 0 on the hind legs
    swing = 7.5 * (front * np.sin(phi) + (1 - front) * np.sin(phi + 2.5))
    lift = 4.0 * (front * np.maximum(0, np.cos(phi)) + (1 - front) * np.maximum(0, np.cos(phi + 2.5)))
    sx2 = sx - swing * w
    sy2 = sy + lift * w * 0.9

    # streaming mane / tail / wind flames flutter
    trail = smooth((70.0 - sx2) / 34.0)
    sy2 = sy2 + trail * 2.6 * np.sin(0.2 * sx2 - 2.0 * phi + sy2 * 0.05)
    sx2 = sx2 + trail * 3.0 * np.sin(0.23 * sy2 + phi)
    mane = smooth((sy2 - 52.0) / -10.0) * smooth((sx2 - 86.0) / 8.0) * smooth((118.0 - sx2) / 10.0)
    sy2 = sy2 + mane * 1.8 * np.sin(0.4 * sx2 - 2.5 * phi)

    ix = np.clip(np.rint(sx2).astype(int), 0, C - 1)
    iy = np.clip(np.rint(sy2).astype(int), 0, C - 1)
    out = src[iy, ix].copy()
    inside = (sx2 >= 0) & (sx2 < C) & (sy2 >= 0) & (sy2 < C)
    out[~inside] = 0

    # sparkles / dust streaming back to sell the speed
    rng = np.random.default_rng(5)
    px = rng.uniform(0, 110, 16)
    py = rng.uniform(52, 102, 16)
    spd = rng.uniform(0.8, 1.6, 16)
    for k in range(16):
        x = int((px[k] - spd[k] * f * 18) % 110) + 2
        y = int(py[k] + 2 * math.sin(phi + k))
        col = (255, 236, 150, 255) if k % 3 else (190, 215, 235, 255)
        if out[y, x, 3] == 0 and x < 70:
            out[y, x] = col
    return out


# ===================================================================== tiger
PAL = [  # depth threshold (px inside the edge), colour
    (0.0, (120, 18, 8)),
    (1.2, (205, 48, 12)),
    (2.6, (250, 120, 20)),
    (5.4, (255, 190, 40)),
    (9.6, (255, 232, 130)),
]


def seg_dist(xs, ys, a, b):
    ax, ay = a
    bx, by = b
    dx, dy = bx - ax, by - ay
    t = np.clip(((xs - ax) * dx + (ys - ay) * dy) / (dx * dx + dy * dy + 1e-9), 0, 1)
    return np.hypot(xs - (ax + t * dx), ys - (ay + t * dy)), t


def capsule(xs, ys, a, b, ra, rb):
    d, t = seg_dist(xs, ys, a, b)
    return d - (ra + (rb - ra) * t)


def ik_leg(hip, foot, l1, l2, bend=1.0):
    hx, hy = hip
    fx, fy = foot
    dx, dy = fx - hx, fy - hy
    dist = min(math.hypot(dx, dy), l1 + l2 - 0.5)
    base = math.atan2(dy, dx)
    a = math.acos(max(-1, min(1, (l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist + 1e-9))))
    k = (hx + l1 * math.cos(base + bend * a), hy + l1 * math.sin(base + bend * a))
    ex = hx + dist * math.cos(base)
    ey = hy + dist * math.sin(base)
    return k, (ex, ey)


def vnoise(xs, ys, seed):
    rng = np.random.default_rng(seed)
    g = rng.random((40, 40))
    x = xs % 38
    y = ys % 38
    x0 = np.floor(x).astype(int)
    y0 = np.floor(y).astype(int)
    fx = smooth(x - x0)
    fy = smooth(y - y0)
    a = g[y0, x0] * (1 - fx) + g[y0, x0 + 1] * fx
    b = g[y0 + 1, x0] * (1 - fx) + g[y0 + 1, x0 + 1] * fx
    return a * (1 - fy) + b * fy


def tiger_frame(head, f):
    phi = 2 * math.pi * f / N
    ys, xs = np.mgrid[0:C, 0:C].astype(np.float64)
    ground = 112.0
    bob = -5.0 * math.sin(2 * phi + 0.5)  # flight apex twice per cycle
    stretch = math.sin(2 * phi + 0.5)  # +1 = fully stretched out mid-air, -1 = gathered
    sh = (86.0 + 2.0 * stretch, 72.0 + bob + 2.0 * math.cos(2 * phi))
    hp = (40.0 - 2.5 * stretch, 74.0 + bob - 1.5 * math.cos(2 * phi))
    mid = ((sh[0] + hp[0]) / 2, (sh[1] + hp[1]) / 2 - 5.0)

    far, near = [], []

    def leg(root, l1, l2, ph, reach, radius, bend, bucket, forward=1.0):
        s = math.sin(phi + ph)
        c = math.cos(phi + ph)
        fx = root[0] + forward * reach * c
        fy = root[1] + 29 - 14.0 * max(0.0, s)
        knee, foot = ik_leg(root, (fx, fy), l1, l2, bend)
        bucket.append(capsule(xs, ys, root, knee, radius, radius * 0.82))
        bucket.append(capsule(xs, ys, knee, foot, radius * 0.82, radius * 0.6))
        paw = capsule(xs, ys, (foot[0] + 3, foot[1] + 1), (foot[0] - 1, foot[1] + 1), 3.6, 3.2)
        bucket.append(paw)

    # four legs (bounding gait): forelegs together, hindlegs together, small near/far offset
    leg((sh[0] - 3, sh[1] + 6), 16, 16, 0.00, 18, 5.6, -1.0, near)
    leg((sh[0] - 8, sh[1] + 6), 16, 16, 0.45, 18, 5.0, -1.0, far)
    leg((hp[0] + 3, hp[1] + 6), 17, 17, 2.6, 17, 6.4, 1.0, near)
    leg((hp[0] + 8, hp[1] + 6), 17, 17, 3.05, 17, 5.8, 1.0, far)

    torso = [
        capsule(xs, ys, hp, mid, 11.5, 12.5),
        capsule(xs, ys, mid, sh, 12.5, 14.5),
        capsule(xs, ys, (hp[0] + 3, hp[1] + 3), (hp[0] + 3, hp[1] + 5), 12.5, 12.5),  # haunch
    ]
    # tail: a streaming tongue of flame
    tail = []
    prev = (hp[0] - 6, hp[1] - 3)
    for k in range(1, 9):
        u = k / 8
        pt = (hp[0] - 6 - 36 * u, hp[1] - 3 - 14 * u + 9 * math.sin(3.2 * u + phi * 1.0 + 0.5) * u)
        tail.append(capsule(xs, ys, prev, pt, 4.6 * (1 - u) + 1.2, 4.6 * (1 - u + 0.12) + 1.2))
        prev = pt

    def union(parts):
        out = parts[0]
        for p in parts[1:]:
            out = np.minimum(out, p)
        return out

    body_field = union(torso + tail)
    far_field = union(far)
    near_field = union(near)

    def flame_edge(field, seed, lick):
        # licks of flame: perturb the field upward with drifting noise
        n = vnoise(xs * 0.18 + seed, ys * 0.18 + f * 0.9, seed)
        n2 = vnoise(xs * 0.4 + 9, ys * 0.4 - f * 1.3, seed + 3)
        return field - lick * ((n - 0.5) * 2.2 + (n2 - 0.5) * 1.2) - lick * 0.35 * np.clip((ys - 70) / -30, 0, 1)

    layers = []
    for field, seed, lick, dark in ((far_field, 1, 1.0, 0.72), (body_field, 2, 3.0, 1.0), (near_field, 3, 1.0, 1.0)):
        fld = flame_edge(field, seed, lick)
        depth = -fld
        img = np.zeros((C, C, 4), dtype=np.uint8)
        for thr, col in PAL:
            m = depth > thr
            img[m] = (*[int(v * dark) for v in col], 255)
        # black tiger stripes across torso & legs (diagonal bands)
        stripe = (np.sin((xs * 0.55 + ys * 0.95) * 0.85 + seed) > 0.55) & (depth > 1.8) & (depth < 9.0)
        img[stripe & (img[..., 3] > 0)] = (*[int(v * dark) for v in (110, 28, 10)], 255)
        layers.append(img)

    canvas = Image.new("RGBA", (C, C), (0, 0, 0, 0))
    for img in layers[:2]:
        canvas.alpha_composite(Image.fromarray(img))
    # head: the roaring tiger head from the original sheet, scaled & seated on the shoulders
    hs = 0.82
    hw, hh = int(head.width * hs), int(head.height * hs)
    h2 = head.resize((hw, hh), Image.NEAREST)
    hx = int(sh[0] + 10 - hw * 0.55)
    hy = int(sh[1] - 12 - hh * 0.5 + 2 * math.sin(2 * phi + 1.0))
    canvas.alpha_composite(h2, (hx, hy))
    canvas.alpha_composite(Image.fromarray(layers[2]))

    # embers streaming off the back
    arr = np.array(canvas)
    rng = np.random.default_rng(9)
    for k in range(22):
        bx = rng.uniform(0, 80)
        by = rng.uniform(40, 96)
        sp = rng.uniform(0.9, 1.7)
        x = int((bx - sp * f * 15) % 84) + 2
        y = int(by - 6 * ((f * 0.8 + k * 0.37) % 1.0) * 3)
        if 0 <= y < C and arr[y, x, 3] == 0:
            arr[y, x] = [(255, 190, 40, 255), (250, 120, 20, 255), (205, 48, 12, 255)][k % 3]
    return Image.fromarray(arr)


# ===================================================================== tres
def write_tres(name, speed):
    parts = [f'[gd_resource type="SpriteFrames" load_steps={N + 2} format=3]\n',
             f'[ext_resource type="Texture2D" path="res://assets/sprites/fx/{name}.png" id="1_fx"]\n']
    for i in range(N):
        parts.append(f'[sub_resource type="AtlasTexture" id="AtlasTexture_{i + 1}"]\natlas = ExtResource("1_fx")\n'
                     f'region = Rect2({i * C}, 0, {C}, {C})\n')
    frames = ", ".join('{\n"duration": 1.0,\n"texture": SubResource("AtlasTexture_%d")\n}' % (i + 1) for i in range(N))
    parts.append('[resource]\nanimations = [{\n"frames": [' + frames + '],\n"loop": true,\n"name": &"default",\n'
                 f'"speed": {speed}\n}}]\n')
    (OUT / f"{name}_frames.tres").write_text("\n".join(parts))


def main():
    # --- stallion
    sheet = Image.open(SRC / "crazyhorse_spirit_charge.png").convert("RGBA")
    base = cell(sheet, 2)
    out = Image.new("RGBA", (C * N, C), (0, 0, 0, 0))
    for f in range(N):
        out.paste(Image.fromarray(horse_frame(base, f)), (f * C, 0))
    out.save(OUT / "crazyhorse_spirit_charge.png")
    write_tres("crazyhorse_spirit_charge", 14.0)

    # --- tiger
    tsheet = Image.open(SRC / "naikhanomtom_tiger_aura.png").convert("RGBA")
    head = tsheet.crop((144 + 26, 34, 144 + 126, 104))  # the roaring head from frame 2 of the original sheet
    out = Image.new("RGBA", (C * N, C), (0, 0, 0, 0))
    for f in range(N):
        out.paste(tiger_frame(head, f), (f * C, 0))
    out.save(OUT / "naikhanomtom_tiger_aura.png")
    write_tres("naikhanomtom_tiger_aura", 14.0)
    print("done")


if __name__ == "__main__":
    main()
