#!/usr/bin/env python3
"""Generate data.inc (lookup tables, mountains, car sprite, track) for the CoCo racer."""
import math, sys

out = []
def fcb(label, vals, per=16):
    out.append(f"{label}")
    for i in range(0, len(vals), per):
        out.append("        fcb " + ",".join(str(v & 0xFF) for v in vals[i:i+per]))
def fdb(label, vals, per=8):
    out.append(f"{label}")
    for i in range(0, len(vals), per):
        out.append("        fdb " + ",".join(str(v & 0xFFFF) for v in vals[i:i+per]))

# colour indices (2-bit pixel pairs): 0 black, 3 white, 1/2 = the two artifact colours
import os
SWAP = os.environ.get('RB_SWAP') == '1'
CBLK, CWHT = 0, 3
CBLU, CRED = (2, 1) if SWAP else (1, 2)
out.append(f"P_BLK    equ {CBLK*0x55}")
out.append(f"P_WHT    equ {CWHT*0x55}")
out.append(f"P_BLU    equ {CBLU*0x55}")
out.append(f"P_RED    equ {CRED*0x55}")
out.append(f"P_BLUB   equ {CBLU*0x11}")   # dither: every other colour pixel (x4 = shifted by one pixel)
out.append(f"P_WHTB   equ {CWHT*0x11}")
# ---------------- road row records (near -> far), 8 bytes each ----------------
# +0 hw  +1 hwq  +2 zl  +3 rumble width  +4 center half-width  +5 pad  +6,7 zt (8.8 lines)
ROWS = 96
HWB = 60
recs = []
for n in range(ROWS - 1, -1, -1):
    hw = round(2 + n * (HWB - 2) / (ROWS - 1))
    hwq = min(255, round(hw * 255 / HWB))
    z = 128.0 / (n + 1)
    zl = max(1, int(z))
    zt = int(round(z * 256))
    rw = max(1, hw // 7)
    cw = 0 if hw < 5 else (1 if hw < 36 else 2)
    i = ROWS - 1 - n                      # 0 = nearest row
    if i < 32:   draw = (i % 3 == 0)      # near rows: every 3rd row drawn
    elif i < 64: draw = ((i - 32) % 2 == 0)
    else:        draw = ((i - 64) % 2 == 0)
    flags = (1 if draw else 0) | (2 if n < 6 else 0)    # bit1: far rows, no stripes
    recs += [hw, hwq, zl, rw, cw, flags, zt >> 8, zt & 255, hw + rw, max(0, 128 - (hw + rw)), 0, 0]   # +10,+11 = cx written by the game
fcb("ROADREC", recs, 12)

# ---------------- mountains: 4 pre-shifted copies, 20 rows x 64 bytes ----------------
MH = 20
PER = 128
random_state = 12345
def rnd():
    global random_state
    random_state = (random_state * 1103515245 + 12345) & 0x7FFFFFFF
    return random_state / 0x7FFFFFFF
# build ridge profile from summed peaks (periodic)
prof = [0.0] * PER
peaks = [(10, 17, 14), (38, 12, 10), (62, 19, 12), (90, 14, 11), (113, 10, 9)]
for cx, h, w in peaks:
    for x in range(PER):
        d = min(abs(x - cx), PER - abs(x - cx))
        v = h - d * h / w
        if v > prof[x]:
            prof[x] = v
for x in range(PER):
    prof[x] = max(prof[x], 3 + 1.5 * math.sin(x * 2 * math.pi / 32))
heights = [min(MH, int(round(p))) for p in prof]
SKY, MTN, SNOW = CBLU, CRED, CWHT
def pix(x, r):
    h = heights[x % PER]
    depth = (MH - 1 - r)          # rows above the horizon
    if depth >= h:
        return SKY
    if h >= 12 and (h - 1 - depth) <= 3:
        return SNOW
    return MTN
mount = []
for s in range(1):                      # only the unshifted copy is stored; the game derives the rest
    for r in range(MH):
        row = []
        for b in range(32):             # one 128px period; InitMount doubles it
            v = 0
            for p in range(4):
                v = (v << 2) | pix(b * 4 + p + s, r)
            row.append(v)
        mount += row
fcb("MBASE", mount, 32)

# ---------------- static clouds: assets/cloud_N.txt (W white, . sky), any width in steps of 4 ----------------
# (file, colour-pixel x (step of 4), screen row)
CLOUDS = [("cloud_0.txt", 16, 30), ("cloud_1.txt", 84, 48)]
tbl = []
for i, (fn, x, y) in enumerate(CLOUDS):
    rows = [l for l in open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', fn)).read().split('\n') if l != '']
    w = len(rows[0])
    assert w % 4 == 0 and x % 4 == 0 and x + w <= 128 and all(len(r) == w and set(r) <= set('W.') for r in rows), "bad cloud " + fn
    data = []
    for r in rows:
        for b in range(w // 4):
            v = 0
            for p in range(4):
                v = (v << 2) | (CWHT if r[b * 4 + p] == 'W' else CBLU)
            data.append(v)
    fcb("CLD%d" % i, data, 16)
    tbl.append("        fdb %d\n        fcb %d,%d\n        fdb CLD%d" % (y * 32 + x // 4, w // 4, len(rows), i))
out.append(f"NCLOUD   equ {len(CLOUDS)}")
out.append("CLOUDTB\n" + "\n".join(tbl))


# ---------------- car sprites: loaded from assets/car_0..6.txt ----------------
# 7 frames, 24 x 20 px each (6 colour-pixel bytes wide): 0 = hard left ... 3 = straight ... 6 = hard right.
# Characters: W white, K black, R red, B blue, . transparent.  Edit the text files and rebuild.
W, H = 24, 20
SYM = {'W': CWHT, 'K': CBLK, 'R': CRED, 'B': CBLU}
car = []
for k in range(7):
    path = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'car_%d.txt' % k)
    rows = [l.rstrip('\n') for l in open(path) if l.strip() != '' or True]
    rows = [l for l in rows if l != ''][:H]
    assert len(rows) == H and all(len(r) == W for r in rows), "%s must be %dx%d characters" % (path, W, H)
    for row in rows:
        for b in range(6):
            m = 0; d = 0
            for p in range(4):
                ch = row[b * 4 + p]
                m <<= 2; d <<= 2
                if ch == '.':
                    m |= 3
                else:
                    d |= SYM[ch]
            car += [m, d]
fcb("CAR", car, 12)

# ---------------- traffic cars: scaled-down copies of car_3 in two colour schemes ----------------
base = [l for l in open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'car_3.txt')).read().split('\n') if l != ''][:H]
VARS = [{'W': 'R', 'R': 'W', 'B': 'W', 'K': 'K'}, {'W': 'B', 'R': 'R', 'B': 'W', 'K': 'K'}]
LEVELS = [(5, 17), (4, 13), (3, 10), (2, 7), (1, 4)]       # (bytes wide, rows)
def scaled(var, bw, rows):
    TW = bw * 4
    data = []
    for ty in range(rows):
        y0, y1 = ty * H // rows, max(ty * H // rows + 1, (ty + 1) * H // rows)
        row = []
        for tx in range(TW):
            x0, x1 = tx * W // TW, max(tx * W // TW + 1, (tx + 1) * W // TW)
            cnt = {}
            tot = 0
            for yy in range(y0, y1):
                for xx in range(x0, x1):
                    ch = base[yy][xx]; tot += 1
                    if ch != '.':
                        ch = VARS[var][ch]; cnt[ch] = cnt.get(ch, 0) + 1
            if sum(cnt.values()) * 2 < tot or not cnt:
                row.append('.')
            else:
                row.append(max(cnt, key=lambda c: (cnt[c], c == 'K')))
        for b in range(bw):
            m = 0; d = 0
            for p in range(4):
                ch = row[b * 4 + p]; m <<= 2; d <<= 2
                if ch == '.': m |= 3
                else: d |= SYM[ch]
            data += [m, d]
    return data
for li, (bw, rows) in enumerate(LEVELS):
    for var in range(2):
        fcb("TSPR%d%d" % (li, var), scaled(var, bw, rows), 12)
out.append("TLVL")
for li, (bw, rows) in enumerate(LEVELS):
    out.append("        fcb %d,%d" % (bw, rows))
    out.append("        fdb TSPR%d0,TSPR%d1" % (li, li))
# ---------------- track obstacles: rock (12x8) and oil slick (16x6), small ----------------
def load(name, w, h):
    r = [l for l in open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', name)).read().split('\n') if l != '']
    assert len(r) == h and all(len(x) == w for x in r), "%s must be %dx%d" % (name, w, h)
    return r
def scale2(img, w0, h0, bw, rows):
    TW = bw * 4
    data = []
    for ty in range(rows):
        y0, y1 = ty * h0 // rows, max(ty * h0 // rows + 1, (ty + 1) * h0 // rows)
        row = []
        for tx in range(TW):
            x0, x1 = tx * w0 // TW, max(tx * w0 // TW + 1, (tx + 1) * w0 // TW)
            cnt = {}; tot = 0
            for yy in range(y0, y1):
                for xx in range(x0, x1):
                    ch = img[yy][xx]; tot += 1
                    if ch != '.': cnt[ch] = cnt.get(ch, 0) + 1
            if not cnt or sum(cnt.values()) * 2 < tot: row.append('.')
            else: row.append(max(cnt, key=lambda c: (cnt[c], c == 'W')))
        for b in range(bw):
            m = d = 0
            for p in range(4):
                ch = row[b * 4 + p]; m <<= 2; d <<= 2
                if ch == '.': m |= 3
                else: d |= SYM[ch]
            data += [m, d]
    return data
for nm, fn, w0, h0, lv in (("R", "rock.txt", 12, 8, [(3, 8), (2, 6), (2, 4), (1, 3), (1, 2)]),
                           ("O", "oil.txt", 16, 6, [(4, 5), (3, 4), (2, 3), (2, 2), (1, 1)]),
                           ("P", "post.txt", 4, 24, [(1, 24), (1, 16), (1, 11), (1, 7), (1, 4)]),
                           ("S", "sign.txt", 24, 24, [(6, 24), (4, 16), (3, 12), (2, 8), (1, 4)])):
    img = load(fn, w0, h0)
    for li, (bw, rows) in enumerate(lv):
        fcb("OSPR%s%d" % (nm, li), scale2(img, w0, h0, bw, rows), 12)
    out.append("TLV" + nm)
    for li, (bw, rows) in enumerate(lv):
        out.append("        fcb %d,%d" % (bw, rows))
        out.append("        fdb OSPR%s%d,OSPR%s%d" % (nm, li, nm, li))

# curve warning chevrons: right/left x white/red, 8x8, opaque over the sky
chv = load("chevron.txt", 8, 8)
def chev(rows, colour, mirror):
    d = []
    for row in rows:
        if mirror: row = row[::-1]
        for b in range(2):
            v = 0
            for p in range(4):
                ch = row[b * 4 + p]
                v = (v << 2) | (colour if ch != '.' else CBLU)
            d.append(v)
    return d
ch = []
for col in (CWHT, CRED):
    for mir in (0, 1):
        ch += chev(chv, col, mir)
fcb("CHEV", ch, 16)

# title banner for the start/finish screens: assets/title.bin = 8 text rows of 32 screen codes (+ CR)
tb = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'title.bin'), 'rb').read()
assert len(tb) >= 256
# screen code $20 is a dark-green cell on the VDG, the art means a lit (green) cell there
fcb("TITLE", [0x8F if c == 0x20 else c for c in tb[:256]], 32)

# crash burst: assets/crash.txt (16x12), alternates with a white/red swapped copy
cr = [l for l in open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'crash.txt')).read().split('\n') if l != '']
assert len(cr) == 12 and all(len(r) == 16 for r in cr), "crash.txt must be 16x12"
crash = []
for sw in range(2):
    for row in cr:
        for b in range(4):
            m = d = 0
            for p in range(4):
                ch = row[b * 4 + p]
                if sw: ch = {'W': 'R', 'R': 'W'}.get(ch, ch)
                m <<= 2; d <<= 2
                if ch == '.': m |= 3
                else: d |= SYM[ch]
            crash += [m, d]
fcb("CRASH", crash, 16)
# record index (0 = nearest) for a car d lines ahead
dt = []
for d in range(129):
    dt.append(255 if d < 2 else max(0, min(95, int(round(96 - 128.0 / d)))))
fcb("DTAB", dt, 16)

# ---------------- 3x5 digit font, one byte per row (4 colour pixels) ----------------
FONT3 = ["111101101101111","010110010010111","111001111100111","111001111001111","101101111001001",
         "111100111001111","111100111101111","111001001001001","111101111101111","111101111001111"]
FONT3 += ["0" * 15, "000010000010000", "001001010100100"]    # 10 blank, 11 colon, 12 slash
# letters for the colour-check message, glyph 13 onwards
LETTERS = {'A':"010101111101101", 'B':"110101110101110", 'D':"110101101101110", 'E':"111100110100111",
           'H':"101101111101101", 'L':"100100100100111", 'N':"110101101101101", 'P':"110101110100100",
           'R':"110101110101101", 'S':"011100010001110", 'T':"111010010010010", 'U':"101101101101111",
           'W':"101101111111101"}
GLYPH = {' ': 10}
for c, bits in LETTERS.items():
    GLYPH[c] = len(FONT3)
    FONT3.append(bits)
font = []
for gl in FONT3:
    for r in range(5):
        v = 0
        for c in range(4):
            on = c < 3 and gl[r * 3 + c] == '1'
            v = (v << 2) | (CWHT if on else CBLU)
        font.append(v)
fcb("FONT", font, 5)
for i, text in enumerate(("PRESS RESET WHEN RED", "PRESS ENTER WHEN BLUE")):
    fcb("CMSG%d" % i, [GLYPH[c] for c in text] + [0xFF], 24)     # glyph numbers, $FF ends

# ---------------- tracks ----------------
# (length in lines, curve) ; curve units: roughly 8 ~ gentle bend.  Sum(len*curve) must be 0.
TRACKS = [
    ("SPEEDWAY", [(35,0),(40,14),(30,0),(40,-12),(50,0),(50,16),(20,0),(40,-10),(30,-16),(45,0)]),
    ("HAIRPINS", [(30,0),(35,18),(25,0),(35,-18),(40,0),(25,-20),(10,0),(25,20),(60,0),(45,14),(20,0),(45,-14),(25,0)]),
    ("SWEEPERS", [(40,0),(80,9),(40,0),(80,-9),(60,0),(50,-14),(30,0),(50,14),(80,0),(30,18),(30,-18),(30,0)]),
]
def expand(t):
    assert sum(l * c for l, c in t) == 0, "track must close: %d" % sum(l * c for l, c in t)
    v = []
    for l, c in t:
        v += [c] * l
    assert len(v) <= 1024
    return v
out.append(f"HWB      equ {HWB}")
tab = []
for n, (name, segs) in enumerate(TRACKS, 1):
    t = expand(segs)
    assert len(t) % 10 == 0, 'track length must be a multiple of 10 (scenery spacing)'
    out.append(f"TRKN{n}    equ {len(t)}")
    rle = []
    for l, c in segs:
        assert 0 < l < 256
        rle += [l, c]
    fcb(f"TRK{n}", rle + [0], 20)      # (length, curve) pairs, 0 ends; the game expands it
    tab.append(n)
# rating thresholds (in 60Hz vsyncs) per track and lap count.
# "ideal" comes from a simple bot driving the real rules: accelerate with drag, brake before corners,
# never faster than the tyres hold (same formula as the game's skid test), best case without traffic.
FRAMEVS, TOPSPD, GRIP, ACC, BRK = 6, 800, 2600, 9, 40
def vmax(c):
    return min(TOPSPD, 32 * math.sqrt(4.0 * GRIP / (abs(c) + 20)))
def ideal_vsyncs(segs, laps):
    t = []
    for l, c in segs: t += [c] * l
    n = len(t)
    speed, pos, frames = 0.0, 0.0, 0
    total = n * laps
    while pos < total:
        i = int(pos)
        # lines needed to brake from current speed
        look = int(speed * speed / (2 * BRK) / 256) + 4
        target = min(vmax(t[(i + k) % n]) for k in range(0, look + 1))
        if speed > target:
            speed -= BRK
        else:
            speed += ACC
        speed -= int(speed) // 128 + 1
        speed = max(0.0, min(speed, TOPSPD))
        pos += speed / 256.0
        frames += 1
    return frames * FRAMEVS
out.append("RATING")
for name, segs in TRACKS:
    for laps in (1, 3, 5):
        ideal = ideal_vsyncs(segs, laps)
        out.append("        fdb %d,%d,%d" % (ideal * 1.3, ideal * 1.65, ideal * 2.1))
        if laps == 3:
            print("%-9s 3 laps: bot %.0f s -> gold < %.0f s, silver < %.0f s, bronze < %.0f s" % (name, ideal / 60, ideal * 1.3 / 60, ideal * 1.65 / 60, ideal * 2.1 / 60))
out.append("TRKTAB")
for n in tab:
    out.append(f"        fdb TRK{n},TRKN{n}")

open(sys.argv[1], "w").write("\n".join(out) + "\n")
print("data.inc written; mount bytes:", len(mount))
