#!/usr/bin/env python3
"""Generator tekstur PBR prosedural (tileable) untuk IT Engineer City.
Menghasilkan <nama>_a.png (albedo) dan <nama>_n.png (normal, gaya OpenGL) di assets/textures.
Jalankan:  python3 tools/gen_textures.py   (butuh numpy + pillow)
Semua tekstur dibuat dari noise, jadi original dan bebas lisensi."""
import os
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "textures")
S = 512
os.makedirs(OUT, exist_ok=True)


def lowpass_noise(rng, cutoff, size=S):
    n = rng.standard_normal((size, size))
    f = np.fft.fft2(n)
    fx = np.fft.fftfreq(size)[:, None] * size
    fy = np.fft.fftfreq(size)[None, :] * size
    r = np.sqrt(fx ** 2 + fy ** 2)
    a = np.real(np.fft.ifft2(f * np.exp(-(r / cutoff) ** 2)))
    a -= a.min()
    return a / max(a.max(), 1e-9)


def fbm(rng, f0=3, octaves=5, gain=0.5, size=S):
    total, amp, norm = 0.0, 1.0, 0.0
    for o in range(octaves):
        total = total + amp * lowpass_noise(rng, f0 * (2 ** o), size)
        norm += amp
        amp *= gain
    t = total / norm
    t -= t.min()
    return t / max(t.max(), 1e-9)


def normal_from_height(h, strength=2.0):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5
    n = np.dstack([-dx * strength * S / 64.0, dy * strength * S / 64.0, np.ones_like(h)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    return n * 0.5 + 0.5


def save(name, albedo, height, strength=2.0):
    a = np.clip(albedo, 0, 1)
    if a.ndim == 2:
        a = np.dstack([a, a, a])
    Image.fromarray((a * 255).astype(np.uint8)).save(os.path.join(OUT, name + "_a.png"), optimize=True)
    n = normal_from_height(height, strength)
    Image.fromarray((np.clip(n, 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, name + "_n.png"), optimize=True)
    print("ok", name)


def grid_lines(cells, width_px):
    """Mask 1 pada garis grout, 0 di ubin; periodik."""
    ys, xs = np.mgrid[0:S, 0:S]
    cell = S / cells
    gx = np.minimum(xs % cell, cell - (xs % cell))
    gy = np.minimum(ys % cell, cell - (ys % cell))
    return ((gx < width_px) | (gy < width_px)).astype(float)


def main():
    rng = np.random.default_rng(7)

    # Beton
    h = fbm(rng, 4, 6)
    fine = lowpass_noise(rng, 90)
    stain = fbm(rng, 2, 3)
    base = 0.62 + (h - 0.5) * 0.28 + (fine - 0.5) * 0.12 - (stain - 0.5) * 0.12
    speck = (lowpass_noise(rng, 150) > 0.86) * 0.08
    save("concrete", base - speck, h * 0.6 + fine * 0.4, 1.6)

    # Aspal
    agg = lowpass_noise(rng, 140)
    coarse = fbm(rng, 6, 5)
    ridge = 1.0 - np.abs(2 * fbm(rng, 3, 4) - 1.0)
    cracks = (ridge > 0.992).astype(float)
    a = 0.14 + (coarse - 0.5) * 0.06 + (agg > 0.78) * 0.07 + (agg < 0.2) * -0.03
    a = a - cracks * 0.07
    save("asphalt", a, agg * 0.7 + coarse * 0.3 - cracks * 0.4, 2.2)

    # Paving trotoar (lempeng 4x4)
    grout = grid_lines(4, 3)
    ys, xs = np.mgrid[0:S, 0:S]
    slab_id = (xs // (S // 4)) + 4 * (ys // (S // 4))
    var = rng.uniform(-0.06, 0.06, 16)[slab_id]
    n1 = fbm(rng, 6, 5)
    a = 0.56 + var + (n1 - 0.5) * 0.14
    a = np.where(grout > 0, 0.28, a)
    save("paving", a, np.where(grout > 0, 0.0, 0.7 + n1 * 0.3), 2.0)

    # Bata
    rows, cols = 16, 8
    bh, bw = S // rows, S // cols
    ys, xs = np.mgrid[0:S, 0:S]
    row = ys // bh
    shift = (row % 2) * (bw // 2)
    xx = (xs + shift) % S
    col = xx // bw
    bid = (row * cols + col) % 128
    tone = rng.uniform(-0.09, 0.09, 128)[bid]
    lx = xx % bw
    ly = ys % bh
    mortar = (lx < 3) | (ly < 3)
    nz = fbm(rng, 10, 4)
    r = 0.58 + tone + (nz - 0.5) * 0.12
    g = 0.27 + tone * 0.5 + (nz - 0.5) * 0.06
    b = 0.2 + tone * 0.4
    brick = np.dstack([r, g, b])
    brick = np.where(mortar[..., None], np.array([0.62, 0.6, 0.56]) + (nz[..., None] - 0.5) * 0.1, brick)
    save("brick", brick, np.where(mortar, 0.0, 0.75 + nz * 0.25), 3.0)

    # Plester halus
    h = fbm(rng, 8, 5)
    fine = lowpass_noise(rng, 120)
    save("plaster", 0.86 + (h - 0.5) * 0.08 + (fine - 0.5) * 0.06, h * 0.3 + fine * 0.7, 1.0)

    # Ubin lantai (4x4) dengan urat marmer
    grout = grid_lines(4, 2)
    vein = 1.0 - np.abs(2 * fbm(rng, 3, 5) - 1.0)
    vein = (vein > 0.985) * 0.12
    n1 = fbm(rng, 5, 4)
    id4 = (xs // (S // 4)) + 4 * (ys // (S // 4))
    var = rng.uniform(-0.03, 0.03, 16)[id4]
    a = 0.80 + var + (n1 - 0.5) * 0.06 - vein
    a = np.where(grout > 0, 0.45, a)
    save("tile", a, np.where(grout > 0, 0.0, 0.9 + n1 * 0.1), 2.0)

    # Papan kayu
    planks = 8
    pw = S // planks
    pid = xs // pw
    pr = np.random.default_rng(3)
    tone = pr.uniform(-0.06, 0.06, planks)[pid]
    off = pr.uniform(0, 50, planks)[pid]
    warp = fbm(rng, 3, 4)
    grain = 0.5 + 0.5 * np.sin((xs % pw) * 0.9 + warp * 14 + off + ys * 0.01)
    fine = lowpass_noise(rng, 100)
    base = np.array([0.42, 0.28, 0.16])
    a = base[None, None, :] * (0.85 + 0.25 * grain[..., None] + tone[..., None] * 2 + (fine[..., None] - 0.5) * 0.2)
    gap = (xs % pw) < 2
    a = np.where(gap[..., None], 0.08, a)
    save("wood", a, np.where(gap, 0.0, 0.8 + grain * 0.15 + fine * 0.05), 1.5)

    # Panel logam bergelombang
    ribs = 0.5 + 0.5 * np.sin(2 * np.pi * xs / S * 16)
    scr = lowpass_noise(rng, 160)
    a = 0.55 + (scr - 0.5) * 0.12 - (1 - ribs) * 0.10
    save("metal", a, ribs * 0.8 + scr * 0.1, 4.0)

    # Panel logam datar (data center)
    seam = ((xs % (S // 4)) < 2) | ((ys % (S // 2)) < 2)
    scr = lowpass_noise(rng, 170)
    a = 0.30 + (scr - 0.5) * 0.08
    a = np.where(seam, 0.12, a)
    save("panel", a, np.where(seam, 0.0, 0.85 + scr * 0.15), 3.0)

    # Rumput
    h = fbm(rng, 6, 6)
    blade = lowpass_noise(rng, 170)
    a = np.dstack([0.18 + (h - 0.5) * 0.10 + (blade - 0.5) * 0.06,
                   0.36 + (h - 0.5) * 0.16 + (blade - 0.5) * 0.10,
                   0.12 + (h - 0.5) * 0.05])
    save("grass", a, h * 0.5 + blade * 0.5, 1.5)

    # Karpet / kain (anyaman)
    weave = 0.5 + 0.25 * np.sin(xs * 2 * np.pi / 8) * np.sin(ys * 2 * np.pi / 8)
    n1 = fbm(rng, 10, 3)
    save("fabric", 0.60 + (weave - 0.5) * 0.30 + (n1 - 0.5) * 0.1, weave, 2.0)

    # Kerikil atap
    g1 = lowpass_noise(rng, 130)
    g2 = lowpass_noise(rng, 60)
    save("gravel", 0.42 + (g1 - 0.5) * 0.30 + (g2 - 0.5) * 0.12, g1 * 0.7 + g2 * 0.3, 3.0)

    # Daun (untuk pohon)
    h = fbm(rng, 10, 5)
    blob = lowpass_noise(rng, 60)
    a = np.dstack([0.12 + (h - 0.5) * 0.12 + blob * 0.05,
                   0.34 + (h - 0.5) * 0.24 + blob * 0.10,
                   0.10 + (h - 0.5) * 0.06])
    save("leaf", a, h, 3.0)

    # Kulit kayu
    xs_ = np.mgrid[0:S, 0:S][1]
    ridges = 0.5 + 0.5 * np.sin(xs_ * 2 * np.pi / S * 14 + fbm(rng, 3, 3) * 6)
    save("bark", 0.28 + ridges[..., None] * np.array([0.12, 0.09, 0.06]), ridges, 3.5)

    # Awan (RGBA)
    c = fbm(rng, 3, 6, 0.55)
    dens = np.clip((c - 0.48) * 3.2, 0, 1)
    rgba = np.dstack([np.ones_like(c) * 0.97, np.ones_like(c) * 0.98, np.ones_like(c), dens * 0.85])
    Image.fromarray((rgba * 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, "clouds.png"), optimize=True)
    print("ok clouds")

    # Poster dinding (3 varian)
    for i, (c1, c2) in enumerate([((0.1, 0.25, 0.5), (0.9, 0.6, 0.2)),
                                  ((0.15, 0.4, 0.3), (0.95, 0.9, 0.8)),
                                  ((0.5, 0.15, 0.2), (0.15, 0.15, 0.25))]):
        t = np.linspace(0, 1, 256)
        gx, gy = np.meshgrid(t, t)
        img = np.zeros((256, 256, 3))
        for k in range(3):
            img[..., k] = c1[k] * (1 - gy) + c2[k] * gy
        cx, cy, rad = 0.5, 0.42, 0.22 + 0.05 * i
        mask = ((gx - cx) ** 2 + (gy - cy) ** 2) < rad ** 2
        for k in range(3):
            img[..., k] = np.where(mask, 1 - img[..., k] * 0.6, img[..., k])
        bar = (gy > 0.78) & (gy < 0.84) & (gx > 0.2) & (gx < 0.8)
        img[bar] = 0.95
        frame = (gx < 0.03) | (gx > 0.97) | (gy < 0.03) | (gy > 0.97)
        img[frame] = 0.92
        Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, "poster%d.png" % i), optimize=True)
        print("ok poster%d" % i)


if __name__ == "__main__":
    main()
