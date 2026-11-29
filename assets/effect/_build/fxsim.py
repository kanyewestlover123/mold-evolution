# fxsim.py - a small, deterministic preview simulator for Roblox ParticleEmitters, so the effects
# can be judged without Studio. It follows Roblox's property names and meanings closely enough to
# judge look and timing (Rate, Emit, Lifetime, Speed, SpreadAngle, EmissionDirection, Acceleration,
# Drag = halvings per second, Size / Transparency / Color sequences, Rotation, RotSpeed, Squash,
# Orientation, LightEmission blending, Brightness, LockedToPart) using the REAL built-in textures
# (converted from the Roblox client's content/textures/particles into tex/). Studio stays ground
# truth for exact pixels; this is the cheap loop.

import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
TEX_DIR = os.path.join(HERE, "tex")
_tex = {}


def tex(name):
    if name not in _tex:
        _tex[name] = Image.open(os.path.join(TEX_DIR, name + ".png")).convert("RGBA")
    return _tex[name]


def hx(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], dtype=np.float32)


def seq(keys, t):
    """NumberSequence / ColorSequence sample; keys = [(t, v)] with v a float or a hex."""
    if isinstance(keys, str):
        return hx(keys)
    if not isinstance(keys, (list, tuple)):
        return keys
    for i in range(len(keys) - 1):
        t0, v0 = keys[i][0], keys[i][1]
        t1, v1 = keys[i + 1][0], keys[i + 1][1]
        if t <= t1:
            k = 0 if t1 == t0 else (t - t0) / (t1 - t0)
            if isinstance(v0, str):
                return hx(v0) * (1 - k) + hx(v1) * k
            return v0 + (v1 - v0) * k
    v = keys[-1][1]
    return hx(v) if isinstance(v, str) else v


def rng_range(r, rnd):
    if isinstance(r, (list, tuple)):
        return rnd.uniform(r[0], r[1])
    return r


DIRS = {"Top": (0, 1, 0), "Bottom": (0, -1, 0), "Front": (0, 0, -1), "Back": (0, 0, 1), "Right": (1, 0, 0), "Left": (-1, 0, 0)}


def rot_axis(v, axis, ang):
    axis = axis / np.linalg.norm(axis)
    c, s = math.cos(ang), math.sin(ang)
    return v * c + np.cross(axis, v) * s + axis * np.dot(axis, v) * (1 - c)


def perp_basis(d):
    a = np.array([1.0, 0, 0]) if abs(d[0]) < 0.9 else np.array([0, 0, 1.0])
    p = np.cross(d, a)
    p /= np.linalg.norm(p)
    q = np.cross(d, p)
    return p, q


class Particle:
    __slots__ = ("pos", "vel", "age", "life", "rot", "rspd", "seed", "em")


def simulate(effect, t_end, dt=1 / 60, motion=None):
    """Yields (t, emitter_pos, particles) every dt. effect: dict with 'emitters' and 'offset'."""
    off = np.array(effect.get("offset", (0, 0, 0)), dtype=np.float64)
    rnds = [random.Random(1000 + i) for i in range(len(effect["emitters"]))]
    acc_rate = [0.0] * len(effect["emitters"])
    parts = []
    t = 0.0
    prev = None
    first = True
    while t <= t_end + 1e-9:
        base, yaw = motion(t) if motion else (np.zeros(3), 0.0)
        ep = base + off
        delta = np.zeros(3) if prev is None else ep - prev
        prev = ep.copy()
        cy, sy = math.cos(yaw), math.sin(yaw)

        def local(v):  # rotate a local direction by the emitter's yaw
            return np.array([v[0] * cy + v[2] * sy, v[1], -v[0] * sy + v[2] * cy])

        for i, e in enumerate(effect["emitters"]):
            rnd = rnds[i]
            n = 0
            if first:
                n += e.get("EmitCount", 20)
            if e.get("Enabled", True) and e.get("Rate", 0) > 0:
                acc_rate[i] += e["Rate"] * dt
                n += int(acc_rate[i])
                acc_rate[i] -= int(acc_rate[i])
            d0 = local(np.array(DIRS[e.get("EmissionDirection", "Top")], dtype=np.float64))
            sx, sy_ = e.get("SpreadAngle", (0, 0))
            p_, q_ = perp_basis(d0)
            for _ in range(n):
                d = rot_axis(d0, p_, math.radians(rnd.uniform(-sx, sx)))
                d = rot_axis(d, q_, math.radians(rnd.uniform(-sy_, sy_)))
                P = Particle()
                P.pos = ep.copy()
                sh = e.get("ShapeRadius", 0)  # preview-only jitter for emitters on a part volume
                if sh:
                    P.pos += np.array([rnd.uniform(-sh, sh), rnd.uniform(-sh, sh) * 0.5, rnd.uniform(-sh, sh)])
                P.vel = d * rng_range(e.get("Speed", 5), rnd)
                P.age = 0.0
                P.life = rng_range(e.get("Lifetime", (1, 2)), rnd)
                P.rot = rng_range(e.get("Rotation", 0), rnd)
                P.rspd = rng_range(e.get("RotSpeed", 0), rnd)
                P.seed = rnd.random()
                P.em = e
                parts.append(P)
        first = False
        alive = []
        for P in parts:
            e = P.em
            P.age += dt
            if P.age >= P.life:
                continue
            P.vel = P.vel + np.array(e.get("Acceleration", (0, 0, 0))) * dt
            dr = e.get("Drag", 0)
            if dr:
                P.vel = P.vel * (0.5 ** (dr * dt))
            P.pos = P.pos + P.vel * dt * e.get("TimeScale", 1)
            if e.get("LockedToPart"):
                P.pos = P.pos + delta
            P.rot += P.rspd * dt
            alive.append(P)
        parts = alive
        yield t, ep, parts
        t += dt


class Cam:
    def __init__(self, pos, target, W, H, fov=50):
        self.C = np.array(pos, dtype=np.float64)
        f = np.array(target, dtype=np.float64) - self.C
        self.f = f / np.linalg.norm(f)
        self.r = np.cross(self.f, (0, 1, 0))
        self.r /= np.linalg.norm(self.r)
        self.u = np.cross(self.r, self.f)
        self.W, self.H = W, H
        self.F = H / (2 * math.tan(math.radians(fov) / 2))

    def proj(self, p):
        d = np.asarray(p) - self.C
        z = float(np.dot(d, self.f))
        if z < 0.1:
            return None
        return (self.W / 2 + np.dot(d, self.r) * self.F / z, self.H / 2 - np.dot(d, self.u) * self.F / z, z)


def _coeffs(dst, src):
    """PERSPECTIVE coefficients mapping output (dst quad) pixels back to input (src quad)."""
    A, B = [], []
    for (x, y), (X, Y) in zip(dst, src):
        A.append([x, y, 1, 0, 0, 0, -X * x, -X * y])
        A.append([0, 0, 0, x, y, 1, -Y * x, -Y * y])
        B += [X, Y]
    return np.linalg.solve(np.array(A, dtype=np.float64), np.array(B, dtype=np.float64))


def _blend(canvas, patch, x0, y0, col, le):
    """canvas float HxWx3; patch RGBA uint8 image; Roblox LightEmission blend."""
    H, W, _ = canvas.shape
    a = np.asarray(patch, dtype=np.float32) / 255.0
    ph, pw = a.shape[:2]
    x1, y1 = x0 + pw, y0 + ph
    cx0, cy0, cx1, cy1 = max(0, x0), max(0, y0), min(W, x1), min(H, y1)
    if cx0 >= cx1 or cy0 >= cy1:
        return
    sub = a[cy0 - y0:cy1 - y0, cx0 - x0:cx1 - x0]
    al = sub[..., 3:4]
    c = sub[..., :3] * col
    dst = canvas[cy0:cy1, cx0:cx1]
    canvas[cy0:cy1, cx0:cx1] = dst * (1 - al * (1 - le)) + c * al


def draw_particle(canvas, cam, P, scale_px=1.0):
    e = P.em
    k = P.age / P.life
    size = seq(e.get("Size", 1), k)
    tr = seq(e.get("Transparency", 0), k)
    if size <= 0.01 or tr >= 0.995:
        return
    col = seq(e.get("Color", "#FFFFFF"), k)
    col = np.asarray(col, dtype=np.float32) * e.get("Brightness", 1)
    le = e.get("LightEmission", 0)
    sq = seq(e.get("Squash", 0), k)
    img = tex(e["Texture"])
    ori = e.get("Orientation", "FacingCamera")
    alpha_mul = 1 - tr
    if ori == "VelocityPerpendicular":
        v = P.vel
        n = v / np.linalg.norm(v) if np.linalg.norm(v) > 1e-6 else np.array([0, 1.0, 0])
        a_, b_ = perp_basis(n)
        ang = math.radians(P.rot)
        ca, sa = math.cos(ang), math.sin(ang)
        ax = a_ * ca + b_ * sa
        bx = -a_ * sa + b_ * ca
        hs = size / 2
        corners = [P.pos - ax * hs - bx * hs, P.pos + ax * hs - bx * hs, P.pos + ax * hs + bx * hs, P.pos - ax * hs + bx * hs]
        pr = [cam.proj(c) for c in corners]
        if any(p is None for p in pr):
            return
        xs, ys = [p[0] for p in pr], [p[1] for p in pr]
        x0, y0 = int(math.floor(min(xs))), int(math.floor(min(ys)))
        w, h = int(math.ceil(max(xs))) - x0 + 1, int(math.ceil(max(ys))) - y0 + 1
        if w < 1 or h < 1 or w > 4000 or h > 4000:
            return
        tw, th = img.size
        dst = [(p[0] - x0, p[1] - y0) for p in pr]
        src = [(0, 0), (tw, 0), (tw, th), (0, th)]
        try:
            cf = _coeffs(dst, src)
        except np.linalg.LinAlgError:
            return
        patch = img.transform((w, h), Image.PERSPECTIVE, tuple(cf), Image.BILINEAR)
    else:
        p = cam.proj(P.pos)
        if p is None:
            return
        px = size * cam.F / p[2] * scale_px
        if px < 0.6:
            return
        w = h = px
        rot = P.rot
        if sq:  # positive squash: taller and narrower
            h = px * (1 + sq)
            w = px / (1 + sq) ** 0.5 if sq > 0 else px * (1 - sq)
        if ori == "VelocityParallel":
            q = cam.proj(P.pos + P.vel * 0.05)
            if q is not None:
                rot = math.degrees(math.atan2(q[0] - p[0], -(q[1] - p[1])))
        w, h = max(1, int(w)), max(1, int(h))
        if w > 3000 or h > 3000:
            return
        patch = img.resize((w, h), Image.BILINEAR)
        if rot:
            patch = patch.rotate(-rot, resample=Image.BILINEAR, expand=True)
        x0, y0 = int(p[0] - patch.width / 2), int(p[1] - patch.height / 2)
    if alpha_mul < 1:
        a = patch.getchannel("A").point(lambda v: int(v * alpha_mul))
        patch.putalpha(a)
    _blend(canvas, patch, x0, y0, col, le)


def background(cam, W, H, ground_y=0.0, tint=("#2B3555", "#141A2B"), floor="#2E4A33"):
    img = Image.new("RGB", (W, H))
    d = ImageDraw.Draw(img)
    t0, t1 = hx(tint[0]) * 255, hx(tint[1]) * 255
    for j in range(H):
        k = j / H
        d.line([(0, j), (W, j)], fill=tuple(int(a + (b - a) * k) for a, b in zip(t0, t1)))
    # ground grid
    fl = tuple(int(v * 255) for v in hx(floor))
    poly = []
    zn = float(cam.C[2]) - 2.0  # keep the ground in front of the camera
    for x, z in ((-60, -60), (60, -60), (60, zn), (-60, zn)):
        q = cam.proj((x, ground_y, z))
        if q:
            poly.append(q[:2])
    if len(poly) == 4:
        d.polygon(poly, fill=fl)
    lc = tuple(min(255, int(v * 1.35)) for v in fl)
    for k in range(-60, 61, 4):
        segs = [((k, -60), (k, zn))]
        if k < zn:
            segs.append(((-60, k), (60, k)))
        for a, b in segs:
            pa, pb = cam.proj((a[0], ground_y, a[1])), cam.proj((b[0], ground_y, b[1]))
            if pa and pb:
                d.line([pa[:2], pb[:2]], fill=lc, width=1)
    return img


def proxy(canvas_img, cam, pos, radius, color, ground_y=0.0):
    """A shaded ball standing in for the player mold / the unit, with a contact shadow."""
    d = ImageDraw.Draw(canvas_img, "RGBA")
    s = cam.proj((pos[0], ground_y, pos[2]))
    c = cam.proj(pos)
    if not s or not c:
        return
    r = radius * cam.F / c[2]
    d.ellipse([s[0] - r, s[1] - r * 0.3, s[0] + r, s[1] + r * 0.3], fill=(0, 0, 0, 90))
    base = hx(color) * 255
    for i in range(14, 0, -1):
        k = i / 14
        cc = tuple(int(v * (0.45 + 0.55 * (1 - k) ** 0.6)) for v in base) + (255,)
        rr = r * k
        d.ellipse([c[0] - rr - r * 0.18 * (1 - k), c[1] - rr - r * 0.25 * (1 - k), c[0] + rr - r * 0.18 * (1 - k), c[1] + rr - r * 0.25 * (1 - k)], fill=cc)
    d.ellipse([c[0] - r * 0.5, c[1] - r * 0.55, c[0] - r * 0.15, c[1] - r * 0.3], fill=(255, 255, 255, 120))


def render_frame(bg, cam, parts, lights=(), bloom=0.5):
    W, H = bg.size
    canvas = np.asarray(bg, dtype=np.float32) / 255.0
    canvas = canvas.copy()
    for L in lights:  # PointLight: a soft additive pool on the ground and around the source
        pos, col, bright, rng = L
        p = cam.proj(pos)
        if p:
            r = rng * cam.F / p[2]
            yy, xx = np.ogrid[:H, :W]
            fall = np.clip(1 - ((xx - p[0]) ** 2 + ((yy - p[1]) * 1.6) ** 2) / (r * r), 0, 1) ** 2
            canvas += fall[..., None] * hx(col) * 0.22 * bright
    ordered = sorted(parts, key=lambda P: -float(np.dot(P.pos - cam.C, cam.f)) - P.em.get("ZOffset", 0))
    for P in ordered:
        draw_particle(canvas, cam, P)
    if bloom:
        hi = np.clip(canvas - 0.85, 0, None)
        him = Image.fromarray(np.clip(hi * 255 * 2, 0, 255).astype(np.uint8))
        bl = np.asarray(him.filter(ImageFilter.GaussianBlur(W / 60)), dtype=np.float32) / 255.0
        canvas = canvas + bl * bloom
    canvas = canvas / (1 + np.clip(canvas - 1, 0, None) * 0.6)  # soft shoulder instead of a hard clip
    return Image.fromarray(np.clip(canvas * 255, 0, 255).astype(np.uint8))
