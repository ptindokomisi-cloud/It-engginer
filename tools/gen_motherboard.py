#!/usr/bin/env python3
"""Generator texture motherboard server prosedural (original, bukan salinan gambar apa pun).
Menghasilkan assets/textures/motherboard_a.png (albedo) dan motherboard_n.png (normal) 1024x1536.
Tata letak: soket CPU berpin emas, 4 slot RAM, 4 slot PCIe, VRM + choke + kapasitor,
heatsink chipset, M.2, konektor daya, SATA, header panel depan, ribuan komponen SMD, jalur tembaga."""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "textures")
SS = 2                      # supersampling
W, H = 1024 * SS, 1536 * SS
rng = np.random.default_rng(5)
rnd = np.random.default_rng(9)

img = Image.new("RGB", (W, H), (14, 92, 40))
hm = Image.new("L", (W, H), 70)
d = ImageDraw.Draw(img)
h = ImageDraw.Draw(hm)
occupied = []   # (x0,y0,x1,y1) area komponen besar


def S(v):
    return int(v * SS)


def rect(x0, y0, x1, y1, color, height, outline=None, occupy=True):
    box = (S(x0), S(y0), S(x1), S(y1))
    d.rectangle(box, fill=color, outline=outline)
    h.rectangle(box, fill=height)
    if occupy:
        occupied.append((x0 - 4, y0 - 4, x1 + 4, y1 + 4))


def circle(cx, cy, r, color, height, outline=None):
    box = (S(cx - r), S(cy - r), S(cx + r), S(cy + r))
    d.ellipse(box, fill=color, outline=outline)
    h.ellipse(box, fill=height)


def blocked(x0, y0, x1, y1):
    for (a, b, c, e) in occupied:
        if x0 < c and x1 > a and y0 < e and y1 > b:
            return True
    return False


# --- Noise halus pada solder mask ---
n = rng.normal(0, 3.0, (H // 4, W // 4))
n = np.array(Image.fromarray(n.astype(np.float32)).resize((W, H), Image.BICUBIC))
arr = np.array(img).astype(np.float32)
arr[..., 1] += n
arr[..., 0] += n * 0.3
img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
d = ImageDraw.Draw(img)

# --- Komponen besar dulu (agar jalur & SMD menghindar) ---
# Soket CPU (LGA): bingkai, area pin emas, jendela tengah
CX0, CY0, CX1, CY1 = 330, 640, 670, 1040
rect(CX0 - 16, CY0 - 16, CX1 + 16, CY1 + 16, (40, 42, 46), 230, outline=(130, 135, 140))
rect(CX0, CY0, CX1, CY1, (28, 28, 30), 200, outline=(90, 92, 96))
for px in range(CX0 + 10, CX1 - 8, 7):
    for py in range(CY0 + 10, CY1 - 8, 7):
        if (CX0 + 120 < px < CX1 - 120) and (CY0 + 130 < py < CY1 - 130):
            continue
        circle(px, py, 2.2, (214, 168, 52), 235)
rect(CX0 + 115, CY0 + 125, CX1 - 115, CY1 - 125, (12, 12, 14), 120, occupy=False)
# Tuas retensi
d.line((S(CX0 - 24), S(CY1 + 10), S(CX1 + 24), S(CY1 + 10)), fill=(190, 195, 200), width=S(5))

# Slot RAM (2 kiri, 2 kanan CPU)
for sx in (150, 190, 770, 810):
    rect(sx, 640, sx + 26, 1170, (28, 62, 214), 220, outline=(10, 20, 90))
    rect(sx + 8, 640 + 330, sx + 18, 640 + 338, (10, 10, 20), 150, occupy=False)
    d.rectangle((S(sx + 3), S(650), S(sx + 6), S(1160)), fill=(200, 205, 215))

# Slot PCIe (atas kanan)
for i in range(4):
    y = 120 + i * 85
    rect(480, y, 900, y + 34, (22, 22, 26), 215, outline=(70, 70, 76))
    for gx in range(490, 890, 6):
        d.line((S(gx), S(y + 12), S(gx), S(y + 22)), fill=(205, 170, 60), width=S(1.6))
    rect(470, y + 8, 480, y + 26, (150, 155, 160), 200, occupy=False)

# Konektor daya 24-pin (kanan) dan 8-pin CPU (atas kiri)
rect(960, 760, 1000, 1000, (232, 232, 226), 225, outline=(150, 150, 145))
for k in range(12):
    for c in range(2):
        circle(970 + c * 20, 772 + k * 19.5, 4.2, (30, 30, 34), 150)
rect(150, 60, 290, 110, (235, 235, 230), 225, outline=(150, 150, 145))
for k in range(4):
    for c in range(2):
        circle(165 + k * 31, 76 + c * 20, 5.5, (30, 30, 34), 150)

# Heatsink VRM (bar atas CPU) dan chipset
def heatsink(x0, y0, x1, y1, vertical=True):
    rect(x0, y0, x1, y1, (150, 154, 160), 240, outline=(96, 100, 106))
    if vertical:
        for fx in range(int(x0) + 8, int(x1) - 4, 9):
            d.line((S(fx), S(y0 + 4), S(fx), S(y1 - 4)), fill=(86, 90, 96), width=S(2.6))
            h.line((S(fx), S(y0 + 4), S(fx), S(y1 - 4)), fill=150, width=S(2.6))
    else:
        for fy in range(int(y0) + 8, int(y1) - 4, 9):
            d.line((S(x0 + 4), S(fy), S(x1 - 4), S(fy)), fill=(86, 90, 96), width=S(2.6))
            h.line((S(x0 + 4), S(fy), S(x1 - 4), S(fy)), fill=150, width=S(2.6))


heatsink(330, 560, 700, 610, vertical=True)
heatsink(56, 560, 116, 900, vertical=False)
heatsink(500, 1210, 620, 1330, vertical=False)

# VRM: choke dan kapasitor elektrolit
for i in range(9):
    x = 360 + i * 38
    rect(x, 500, x + 30, 540, (24, 24, 28), 235, outline=(70, 72, 78))
for i in range(8):
    cx, cy = 372 + i * 40, 462
    circle(cx, cy, 15, (190, 196, 204), 250, outline=(110, 114, 120))
    d.line((S(cx - 8), S(cy), S(cx + 8), S(cy)), fill=(100, 104, 110), width=S(1.5))
    d.line((S(cx), S(cy - 8), S(cx), S(cy + 8)), fill=(100, 104, 110), width=S(1.5))
    occupied.append((cx - 18, cy - 18, cx + 18, cy + 18))
for i in range(6):
    cx = 250 + i * 0
    circle(250, 660 + i * 42, 13, (200, 205, 212), 250, outline=(110, 114, 120))
    occupied.append((234, 644 + i * 42, 266, 676 + i * 42))

# M.2 slot dan modul
rect(700, 1230, 960, 1275, (30, 30, 36), 180, outline=(90, 92, 98))
rect(716, 1236, 930, 1268, (24, 44, 120), 215, outline=(10, 20, 70))
rect(860, 1240, 920, 1262, (235, 235, 235), 220, occupy=False)

# SATA (bawah)
for i in range(6):
    rect(260 + i * 58, 1380, 300 + i * 58, 1420, (18, 18, 22), 220, outline=(70, 72, 78))
    rect(260 + i * 58, 1400, 276 + i * 58, 1420, (18, 18, 22), 220, occupy=False)

# Header panel depan
for r_ in range(2):
    for c_ in range(10):
        circle(740 + c_ * 14, 1420 + r_ * 14, 3.2, (214, 168, 52), 230)
occupied.append((730, 1410, 890, 1450))

# Lubang baut
for (mx, my) in [(40, 40), (984, 40), (40, 1496), (984, 1496), (40, 760), (984, 560), (500, 1496)]:
    circle(mx, my, 16, (198, 202, 208), 160, outline=(120, 124, 130))
    circle(mx, my, 8, (20, 60, 30), 20)
    occupied.append((mx - 24, my - 24, mx + 24, my + 24))

# --- Jalur tembaga: bus paralel dari soket ke slot RAM dan PCIe ---
trace_c = (24, 120, 58)
trace_h = 100
for side in (0, 1):
    for k in range(24):
        y = 660 + k * 14
        x_start = CX0 - 16 if side == 0 else CX1 + 16
        x_end = 216 if side == 0 else 770
        kink = 40 + (k % 6) * 6
        pts = [(x_start, y), (x_start + (-kink if side == 0 else kink), y),
               (x_end + (kink if side == 0 else -kink), y + (k % 5 - 2) * 3), (x_end, y + (k % 5 - 2) * 3)]
        d.line([(S(a), S(b)) for a, b in pts], fill=trace_c, width=S(3))
        h.line([(S(a), S(b)) for a, b in pts], fill=trace_h, width=S(3))
for i in range(40):
    x0 = rnd.integers(60, 960)
    y0 = rnd.integers(60, 1480)
    pts = [(x0, y0)]
    x, y = x0, y0
    for _ in range(rnd.integers(3, 7)):
        if rnd.random() < 0.5:
            x += int(rnd.integers(-120, 120))
        else:
            y += int(rnd.integers(-120, 120))
        pts.append((x, y))
    d.line([(S(a), S(b)) for a, b in pts], fill=trace_c, width=S(2.4))
    h.line([(S(a), S(b)) for a, b in pts], fill=trace_h, width=S(2.4))

# --- Komponen SMD kecil (resistor/kapasitor) ---
tan = [(150, 128, 92), (52, 42, 36), (24, 24, 28), (118, 96, 66), (60, 62, 66)]
placed = 0
tries = 0
zones = [(330, 420, 720, 560), (100, 600, 330, 1060), (640, 600, 780, 1060), (300, 1060, 700, 1200),
         (60, 1300, 700, 1480), (700, 30, 990, 110), (30, 120, 470, 450), (700, 1290, 990, 1400)]
while placed < 1500 and tries < 40000:
    tries += 1
    zx0, zy0, zx1, zy1 = zones[int(rnd.integers(0, len(zones)))]
    x0 = int(rnd.integers(zx0, zx1))
    y0 = int(rnd.integers(zy0, zy1))
    horiz = rnd.random() < 0.5
    w, hh = (8, 4) if horiz else (4, 8)
    if blocked(x0, y0, x0 + w, y0 + hh):
        continue
    c = tan[int(rnd.integers(0, len(tan)))]
    d.rectangle((S(x0), S(y0), S(x0 + w), S(y0 + hh)), fill=c)
    h.rectangle((S(x0), S(y0), S(x0 + w), S(y0 + hh)), fill=170)
    # pad logam di ujung
    if horiz:
        d.rectangle((S(x0), S(y0), S(x0 + 1.8), S(y0 + hh)), fill=(150, 150, 146))
        d.rectangle((S(x0 + w - 1.8), S(y0), S(x0 + w), S(y0 + hh)), fill=(150, 150, 146))
    else:
        d.rectangle((S(x0), S(y0), S(x0 + w), S(y0 + 1.8)), fill=(150, 150, 146))
        d.rectangle((S(x0), S(y0 + hh - 1.8), S(x0 + w), S(y0 + hh)), fill=(150, 150, 146))
    placed += 1

# IC kecil dan via
for i in range(60):
    x0 = int(rnd.integers(40, 960))
    y0 = int(rnd.integers(40, 1480))
    if blocked(x0, y0, x0 + 26, y0 + 26):
        continue
    d.rectangle((S(x0), S(y0), S(x0 + 26), S(y0 + 26)), fill=(22, 22, 26), outline=(60, 62, 68))
    h.rectangle((S(x0), S(y0), S(x0 + 26), S(y0 + 26)), fill=200)
    for pin in range(6):
        d.line((S(x0 - 3), S(y0 + 3 + pin * 4), S(x0), S(y0 + 3 + pin * 4)), fill=(150, 150, 146), width=S(1.3))
        d.line((S(x0 + 26), S(y0 + 3 + pin * 4), S(x0 + 29), S(y0 + 3 + pin * 4)), fill=(150, 150, 146), width=S(1.3))
    occupied.append((x0 - 4, y0 - 4, x0 + 30, y0 + 30))
for i in range(900):
    x0 = int(rnd.integers(20, 1004))
    y0 = int(rnd.integers(20, 1516))
    if blocked(x0 - 3, y0 - 3, x0 + 3, y0 + 3):
        continue
    circle(x0, y0, 2.4, (190, 150, 60), 100, outline=(10, 60, 28))

# --- Silkscreen putih ---
try:
    font = ImageFont.load_default(size=S(20))
    font_s = ImageFont.load_default(size=S(11))
except TypeError:
    font = font_s = ImageFont.load_default()
d.text((S(350), S(1090)), "ITE-S1  SERVER", fill=(236, 236, 230), font=font)
d.text((S(350), S(1118)), "REV 1.0   LGA-4189", fill=(220, 220, 214), font=font_s)
for (tx, ty, t) in [(108, 1180, "A1"), (178, 1180, "A2"), (760, 1180, "B1"), (806, 1180, "B2"),
                    (480, 120, "PCIE_1"), (480, 225, "PCIE_2"), (480, 330, "PCIE_3"), (480, 435, "PCIE_4"),
                    (150, 36, "CPU_PWR"), (940, 740, "ATX_24"), (260, 1360, "SATA 0-5"), (740, 1396, "F_PANEL"),
                    (700, 1216, "M.2")]:
    d.text((S(tx), S(ty)), t, fill=(226, 226, 220), font=font_s)
d.rectangle((S(30), S(1250), S(120), S(1262)), outline=(226, 226, 220), width=S(1.2))

# --- Simpan ---
img = img.resize((W // SS, H // SS), Image.LANCZOS)
hm = hm.resize((W // SS, H // SS), Image.LANCZOS)
img.save(os.path.join(OUT, "motherboard_a.png"), optimize=True)
hf = np.array(hm).astype(np.float32) / 255.0
dx = (np.roll(hf, -1, 1) - np.roll(hf, 1, 1)) * 0.5
dy = (np.roll(hf, -1, 0) - np.roll(hf, 1, 0)) * 0.5
nrm = np.dstack([-dx * 14.0, dy * 14.0, np.ones_like(hf)])
nrm /= np.linalg.norm(nrm, axis=2, keepdims=True)
Image.fromarray(((nrm * 0.5 + 0.5) * 255).astype(np.uint8)).save(os.path.join(OUT, "motherboard_n.png"), optimize=True)
print("ok motherboard", img.size)
