# Store images for Flux Minimal 1.0.9 ("Zone arcs" redesign, PR 21).
# Re-draws MinimalFace at 454 px (Forerunner 965) with the face's real bitmap fonts and the
# layout constants of faces/minimal/source/MinimalLayout.mc. Usage: render.py REPO OUTDIR
import math, re, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont
import numpy as np
REPO, OUT = sys.argv[1], sys.argv[2]
SIZE = 454
FD = f"{REPO}/faces/minimal/resources-fonts/s{SIZE}"
def sc(v): q = abs(v) * SIZE // 208; return q if v >= 0 else -q
K = max(1, (SIZE + 104) // 208)
def rgb(h): return ((h >> 16) & 255, (h >> 8) & 255, h & 255)
LT = rgb(0xAAAAAA); WHITE = (255, 255, 255); TICK = rgb(0x555555); TRACK = rgb(0x555555)
ZONES = {0: WHITE, 1: rgb(0xAAAAAA), 2: rgb(0x00AAFF), 3: rgb(0x00FF55), 4: rgb(0xFFAA00), 5: rgb(0xFF0000)}

class BF:
    def __init__(self, name):
        t = open(f"{FD}/{name}.fnt", encoding="utf-8").read()
        self.lh = int(re.search(r"lineHeight=(\d+)", t).group(1))
        self.sheet = Image.open(f"{FD}/{name}.png").convert("RGBA")
        self.g = {}
        for l in t.splitlines():
            if l.startswith("char "):
                kv = {k: int(v) for k, v in re.findall(r"(\w+)=(-?\d+)", l)}
                self.g[chr(kv["id"])] = kv
    def width(self, s): return sum(self.g[c]["xadvance"] for c in s)
    def draw(self, img, x, cy, s, color, just="c"):
        w = self.width(s)
        x = x - w // 2 if just == "c" else (x - w if just == "r" else x)
        top = cy - self.lh // 2
        for c in s:
            g = self.g[c]
            if g["width"]:
                a = self.sheet.crop((g["x"], g["y"], g["x"] + g["width"], g["y"] + g["height"])).getchannel("A")
                img.paste(Image.new("RGB", a.size, color), (x + g["xoffset"], top + g["yoffset"]), a)
            x += g["xadvance"]

TIME, SMALL, VALUE = BF("minimaltime"), BF("minimalsmall"), BF("minimalvalue")
DIM = rgb(0xAAAAAA)

def icon(d, x, y, name):
    k = K; c = LT
    L = lambda a, b, cc, e: d.line([(x + a*k, y + b*k), (x + cc*k, y + e*k)], fill=c, width=k)
    fc = lambda cx, cy, r: d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=c)
    oc = lambda cx, cy, r: d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=c, width=k)
    if name == "heart":
        fc(x-2*k, y-k, 2*k); fc(x+2*k, y-k, 2*k)
        L(-4,0,0,4); L(4,0,0,4); L(-3,0,0,3); L(3,0,0,3); L(-2,1,3,1)
        d.polygon([(x-4*k, y-k), (x+4*k, y-k), (x, y+4*k)], fill=c)
    elif name == "steps":
        d.ellipse([x-4*k, y-4*k, x, y+2*k], fill=c); d.ellipse([x, y-2*k, x+4*k, y+4*k], fill=c)
    elif name == "battery":
        d.rectangle([x-6*k, y-3*k, x+5*k-1, y+4*k-1], outline=c, width=k)
        d.rectangle([x+5*k, y-k, x+7*k-1, y+2*k-1], fill=c); d.rectangle([x-4*k, y-k, x+3*k-1, y+2*k-1], fill=c)
    elif name == "bolt":
        L(2,-5,-2,0); L(-2,0,2,0); L(2,0,-2,5)
    elif name in ("partly", "cloud", "sun"):
        def cloud(cx, cy):
            fc(cx-2*k, cy, 2*k); fc(cx+k, cy-k, 3*k); fc(cx+4*k, cy+k, 2*k); d.rectangle([cx-4*k, cy+k, cx+5*k-1, cy+3*k-1], fill=c)
        if name == "partly":
            oc(x-2*k, y-3*k, 2*k); L(-6,-3,-5,-3); L(-2,-7,-2,-6); L(1,-6,2,-7); cloud(x+k, y+2*k)
        elif name == "sun":
            oc(x, y, 2*k); L(-5,0,-3,0); L(3,0,5,0); L(0,-5,0,-3); L(0,3,0,5)
        else: cloud(x, y)


ICON_W, ICON_GAP = 10, 3
def icon_text(img, d, x, y, ic, text, color=WHITE):
    iw, gap = ICON_W * K, sc(ICON_GAP)
    left = x - (iw + gap + SMALL.width(text)) // 2
    icon(d, left + iw // 2, y, ic); SMALL.draw(img, left + iw + gap, y, text, color, "l")

ZB = (98, 117, 137, 156, 176, 195)
def zone_of(hr, zones=ZB):
    if hr <= 0 or hr < zones[0]: return 0
    for i in range(1, 5):
        if hr <= zones[i]: return i
    return 5
def hr_pos(hr, z=ZB):
    zone = zone_of(hr)
    if zone == 0: return 0
    lo = z[zone-1]; span = z[zone] - lo
    return (zone-1)*20 + max(0, min(20, (hr-lo)*20//span))

class SS:  # supersampled arcs and dots
    def __init__(s, n=4): s.n = n; s.im = Image.new("RGBA", (SIZE*n, SIZE*n), (0,0,0,0)); s.d = ImageDraw.Draw(s.im)
    def arc(s, r, a, b, col, pen):
        n = s.n; c = SIZE/2*n; R = r*n
        s.d.arc([c-R-pen*n/2, c-R-pen*n/2, c+R+pen*n/2, c+R+pen*n/2], a-90, b-90, fill=col, width=int(pen*n))
    def dot(s, x, y, r, col):
        n = s.n; s.d.ellipse([(x-r)*n, (y-r)*n, (x+r)*n, (y+r)*n], fill=col)
    def onto(s, img):
        t = s.im.resize((SIZE, SIZE), Image.LANCZOS); img.paste(t, (0, 0), t)

DAYS = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"]
def face(accent=0x00FF7F, t="10:08", dow=5, day=4, sec=None, hr=128, steps="6.8k", step_p=68,
         batt="72%", weather=None, field4=None, aod=False, dx=0, dy=0):
    img = Image.new("RGB", (SIZE, SIZE), "black"); d = ImageDraw.Draw(img); cx = cy = SIZE // 2
    if aod:
        TIME.draw(img, cx + dx, cy + sc(-20) + dy, t, WHITE); return img
    A = rgb(accent)
    if weather: icon_text(img, d, cx, cy + sc(-84), *weather)
    SMALL.draw(img, cx, cy + sc(-64), DAYS[dow] + " %02d" % day, A)
    TIME.draw(img, cx, cy + sc(-20), t, WHITE)
    if sec: SMALL.draw(img, cx + sc(40), cy + sc(-64), sec, LT)
    r = SIZE // 2 - sc(7); pen = max(3, sc(5)); v = SS()
    z = zone_of(hr); seg = 12
    for i in range(5):
        v.arc(r, 200 + i*seg + 1, 200 + (i+1)*seg - 1, ZONES[i+1] if i+1 == z else TRACK, pen)
    if z:
        along = 3 + (60 - 6) * hr_pos(hr) // 100; a = math.radians(200 + along)
        x, y = cx + int(r*math.sin(a)), cy - int(r*math.cos(a))
        v.dot(x, y, sc(5), WHITE); v.dot(x, y, sc(3), ZONES[z])
    v.arc(r, 100, 160, TRACK, pen)
    if step_p > 0: v.arc(r, 100, 100 + 60*step_p//100, A, pen)
    v.onto(img)
    for side, ic, val, col in ((0, "heart", str(hr), ZONES[z]), (1, "steps", steps, WHITE)):
        x = cx + sc(-43 if side == 0 else 43)
        icon(d, x, cy + sc(23), ic); VALUE.draw(img, x, cy + sc(42), val, col)
    icon_text(img, d, cx, cy + sc(63), "battery", batt, DIM)
    if field4: icon_text(img, d, cx, cy + sc(83), *field4, DIM)
    return img

def present(scr, W, title=None, sub=None, glow=None):
    bg = np.zeros((W, W, 3), float)
    yy, xx = np.mgrid[0:W, 0:W]
    D = int(W * (0.62 if title else 0.78)); cyw = int(W * (0.58 if title else 0.5))
    r = np.hypot(xx - W/2, yy - cyw) / W
    base = np.clip(30 - 34 * r, 9, 30)
    bg[..., 0] = base; bg[..., 1] = base + 2; bg[..., 2] = base + 6
    if glow: bg += np.exp(-(r / 0.38) ** 2)[..., None] * np.array(glow) * 0.22
    bg = Image.fromarray(np.clip(bg, 0, 255).astype("uint8"))
    bez = int(D * 0.075)
    sh = Image.new("L", (W, W), 0); ImageDraw.Draw(sh).ellipse([W/2-D/2-bez, cyw-D/2-bez+W*0.02, W/2+D/2+bez, cyw+D/2+bez+W*0.02], fill=150)
    bg = Image.composite(Image.new("RGB", (W, W), (0, 0, 0)), bg, sh.filter(ImageFilter.GaussianBlur(W // 40)))
    d = ImageDraw.Draw(bg)
    d.ellipse([W/2-D/2-bez, cyw-D/2-bez, W/2+D/2+bez, cyw+D/2+bez], fill=(52, 54, 58))
    d.ellipse([W/2-D/2-bez+4, cyw-D/2-bez+4, W/2+D/2+bez-4, cyw+D/2+bez-4], fill=(28, 29, 32))
    d.ellipse([W/2-D/2-3, cyw-D/2-3, W/2+D/2+3, cyw+D/2+3], fill=(8, 8, 9))
    s = scr.resize((D, D), Image.LANCZOS)
    m = Image.new("L", (D*4, D*4), 0); ImageDraw.Draw(m).ellipse([0, 0, D*4-1, D*4-1], fill=255)
    bg.paste(s, (W//2 - D//2, cyw - D//2), m.resize((D, D), Image.LANCZOS))
    if title:
        f1 = ImageFont.truetype("/usr/share/fonts/opentype/inter/Inter-SemiBold.otf", W // 17)
        f2 = ImageFont.truetype("/usr/share/fonts/opentype/inter/Inter-Regular.otf", W // 34)
        d.text((W/2, W*0.09), title, font=f1, fill=(240, 240, 240), anchor="mm")
        d.text((W/2, W*0.155), sub, font=f2, fill=(160, 168, 178), anchor="mm")
    return bg


G, O, B, P = 0x00FF7F, 0xFF4500, 0x00BFFF, 0xFF1493
default = face()
present(default, 500, glow=rgb(G)).save(f"{OUT}/cover-500.jpg", quality=90)
shots = [
    (default, G, "Zone arcs", "Heart rate zones and steps goal at a glance"),
    (face(G, "07:42", 2, 8, hr=162, steps="9.4k", step_p=94, batt="64%"), rgb(0xFFAA00),
     "Know your zone", "A live dot shows where you are in your heart rate zones"),
    (face(O, "18:36", 3, 9, hr=104, steps="12k", step_p=100, batt="51%", weather=("partly", "24°C"), field4=("bolt", "57")),
     O, "Make it yours", "5 accent colours, weather and 38 data fields, all free"),
    (face(B, "06:15", 1, 7, sec="42", hr=58, steps="1.2k", step_p=12, batt="96%", weather=("sun", "18°C"), field4=("sun", "06:02")),
     B, "Every detail you need", "Optional seconds, weather and a lower field"),
    (face(G, "10:08", aod=True), None, "Saves battery", "AMOLED always-on shows just the time"),
]
for i, (s, acc, t, sub) in enumerate(shots, 1):
    present(s, 800, t, sub, glow=(acc if isinstance(acc, tuple) else rgb(acc)) if acc else None).save(f"{OUT}/screen-{i}.jpg", quality=86)

# Hero banner, 1440x720: title on the left, three faces (green, blue, orange) on the right.
def watch(scr, D):
    W = int(D * 1.6); im = Image.new("RGBA", (W, W), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    bez = int(D * 0.075); c = W / 2
    sh = Image.new("L", (W, W), 0); ImageDraw.Draw(sh).ellipse([c-D/2-bez, c-D/2-bez+W*0.02, c+D/2+bez, c+D/2+bez+W*0.02], fill=170)
    im.putalpha(sh.filter(ImageFilter.GaussianBlur(W // 30)))
    d = ImageDraw.Draw(im)
    d.ellipse([c-D/2-bez, c-D/2-bez, c+D/2+bez, c+D/2+bez], fill=(52, 54, 58, 255))
    d.ellipse([c-D/2-bez+4, c-D/2-bez+4, c+D/2+bez-4, c+D/2+bez-4], fill=(28, 29, 32, 255))
    d.ellipse([c-D/2-3, c-D/2-3, c+D/2+3, c+D/2+3], fill=(8, 8, 9, 255))
    s = scr.resize((D, D), Image.LANCZOS).convert("RGBA")
    m = Image.new("L", (D*4, D*4), 0); ImageDraw.Draw(m).ellipse([0, 0, D*4-1, D*4-1], fill=255)
    im.paste(s, (int(c - D/2), int(c - D/2)), m.resize((D, D), Image.LANCZOS))
    return im

HW, HH = 1440, 720
yy, xx = np.mgrid[0:HH, 0:HW]
bg = np.zeros((HH, HW, 3), float)
base = np.clip(26 - 20 * np.hypot((xx - HW*0.68) / HW, (yy - HH/2) / HW), 8, 26)
bg[..., 0] = base; bg[..., 1] = base + 2; bg[..., 2] = base + 6
for gx, col in ((0.545, B), (0.72, G), (0.895, O)):
    r = np.hypot((xx - HW*gx) / HW, (yy - HH*0.5) / HW)
    bg += np.exp(-(r / 0.13) ** 2)[..., None] * np.array(rgb(col)) * 0.16
hero = Image.fromarray(np.clip(bg, 0, 255).astype("uint8")).convert("RGBA")
faces = [(face(B, "07:42", 2, 8, hr=162, steps="9.4k", step_p=94, batt="64%"), 0.545, 290),
         (face(O, "18:36", 3, 9, hr=104, steps="12k", step_p=100, batt="51%", weather=("partly", "24°C")), 0.895, 290),
         (face(G), 0.72, 380)]
for scr, gx, D in faces:
    w = watch(scr, D); hero.alpha_composite(w, (int(HW*gx - w.width/2), int(HH/2 - w.height/2)))
hero = hero.convert("RGB"); d = ImageDraw.Draw(hero)
fb = ImageFont.truetype("/usr/share/fonts/opentype/inter/Inter-Bold.otf", 76)
fs = ImageFont.truetype("/usr/share/fonts/opentype/inter/Inter-Regular.otf", 30)
d.text((90, 250), "Flux Minimal", font=fb, fill=(245, 245, 245))
d.text((92, 350), "Heart rate zones and steps,", font=fs, fill=(170, 178, 188))
d.text((92, 392), "in two clean arcs. Free.", font=fs, fill=(170, 178, 188))
d.rectangle([92, 452, 92 + 64, 458], fill=rgb(G))
hero.save(f"{OUT}/hero-1440x720.jpg", quality=90)
