"""The party room behind an instrument: the view over it towards the crowd,
as the game shows it when the player looks up from an instrument (Tab).

Drawn in code like everything else: neon bars on the ceiling, a dance floor
of lit tiles in perspective, a crowd of aliens from the same kit of blobs,
noodles and eyes as the guests, the rail along the DJ stand's edge, and the
instrument in the foreground under its lamp with the player's hands on it.
"""

from __future__ import annotations

import math
import random

from svgkit import D, circle, darken, ellipse, group, lighten, line, mix, path, poly, rect

WIDTH, HEIGHT = 1600, 900
HORIZON = 250
FOCAL = 700
EYE = 3.0  # metres above the dance floor

ALIEN_COLOURS = ["#a6e05a", "#ff6fb5", "#5fd6e6", "#ffa24a", "#b483ff", "#ffd84a", "#4a8cff", "#ff5a5a", "#8ef0c8", "#f08cff"]
TILE_COLOURS = ["#ff4fa8", "#c44dff", "#ff8a3d", "#ffd23f", "#3fd6ff", "#ff5f7a"]


def project(x: float, z: float, y: float = 0.0) -> tuple[float, float]:
    """A point on the dance floor (x across, z away, y up), on the picture."""
    return WIDTH / 2 + FOCAL * x / z, HORIZON + FOCAL * (EYE - y) / z


def room_shell() -> str:
    out = rect(0, 0, WIDTH, HEIGHT, 0, fill=D.linear([(0, "#07050d", 1), (0.35, "#140b26", 1), (0.7, "#1c0f2e", 1), (1, "#0b0712", 1)]))
    # Side walls' neon, running to the far wall.
    for side in (-1, 1):
        for h, col in ((5.5, "#4fe3ff"), (1.2, "#ff4fd8")):
            x0, y0 = project(side * 8.5, 4.5, h)
            x1, y1 = project(side * 8.5, 17, h)
            out += line(x0, y0, x1, y1, col, 3, opacity=0.6)
            out += line(x0, y0, x1, y1, col, 10, opacity=0.12)
    # The far wall, with a skyline of speakers and screens.
    fx0, fy0 = project(-8.5, 17, 6.5)
    fx1, fy1 = project(8.5, 17, 0)
    out += rect(fx0, fy0, fx1 - fx0, fy1 - fy0, 0, fill="#120a20")
    rnd = random.Random(3)
    for k in range(14):
        bx = fx0 + 20 + k * (fx1 - fx0 - 40) / 14
        bh = rnd.uniform(20, 70)
        out += rect(bx, fy1 - bh, 22, bh, 2, fill=mix("#2a2050", "#ff7ad8", rnd.uniform(0, 0.5)), opacity=0.7)
    # The ceiling's pink bars.
    for z, w in ((5.5, 9), (8.0, 8), (11.0, 7.5), (15.0, 7)):
        x0, y0 = project(-w / 2, z, 7.0)
        x1, _ = project(w / 2, z, 7.0)
        out += line(x0, y0, x1, y0, "#ff5fd2", 22 / z * 4, opacity=0.18)
        out += line(x0, y0, x1, y0, "#ffd0f4", 9 / z * 2.5)
    return out


def dance_floor(seed: int) -> str:
    out = ""
    rnd = random.Random(seed)
    tile = 1.4
    for zi in range(10, -1, -1):
        z0, z1 = 5.6 + zi * tile, 5.6 + (zi + 1) * tile
        for xi in range(-6, 6):
            x0, x1 = xi * tile, (xi + 1) * tile
            pts = [project(x0 + 0.05, z0 + 0.05), project(x1 - 0.05, z0 + 0.05), project(x1 - 0.05, z1 - 0.05), project(x0 + 0.05, z1 - 0.05)]
            col = TILE_COLOURS[(xi * 7 + zi * 3 + seed) % len(TILE_COLOURS)]
            lit = rnd.random()
            out += poly(pts, fill=mix("#1a0c22", col, 0.25 + 0.55 * lit), opacity=0.95)
    return out


def alien(x: float, z: float, colour: str, rnd: random.Random) -> str:
    """One guest, from the kit: blobs stacked, noodle legs and arms, eyes."""
    fx, fy = project(x, z)
    s = FOCAL / z / 100  # pixels per centimetre-ish
    h = rnd.uniform(110, 170) * s
    w = rnd.uniform(48, 80) * s
    body_top = fy - h
    out = ellipse(fx, fy, w * 0.7, w * 0.16, fill="#000", opacity=0.35)
    dark = darken(colour, 0.45)
    # Legs.
    leg = max(2.0, 9 * s)
    hip = fy - h * 0.32
    for side in (-1, 1):
        kx = fx + side * w * 0.28 + rnd.uniform(-6, 6) * s
        out += path(f"M{fx + side * w * 0.2:.1f},{hip:.1f} Q{kx + side * 10 * s:.1f},{(hip + fy) / 2:.1f} {kx:.1f},{fy:.1f}", stroke=dark, sw=leg + 2)
        out += path(f"M{fx + side * w * 0.2:.1f},{hip:.1f} Q{kx + side * 10 * s:.1f},{(hip + fy) / 2:.1f} {kx:.1f},{fy:.1f}", stroke=colour, sw=leg)
    # The body: one of a few shapes.
    kind = rnd.choice(["blob", "stack", "pill", "box"])
    fill = D.radial([(0, lighten(colour, 0.45), 1), (0.6, colour, 1), (1, darken(colour, 0.3), 1)], cx=0.35, cy=0.3, r=0.8)
    if kind == "blob":
        out += ellipse(fx, hip - h * 0.25, w * 0.55, h * 0.38, fill=fill)
        head_y = hip - h * 0.45
    elif kind == "stack":
        out += ellipse(fx, hip - h * 0.12, w * 0.55, h * 0.22, fill=fill)
        out += ellipse(fx, hip - h * 0.45, w * 0.42, h * 0.2, fill=fill)
        head_y = hip - h * 0.5
    elif kind == "pill":
        out += rect(fx - w * 0.36, body_top + h * 0.05, w * 0.72, h * 0.66, w * 0.36, fill=fill)
        head_y = body_top + h * 0.25
    else:
        out += rect(fx - w * 0.45, hip - h * 0.5, w * 0.9, h * 0.52, w * 0.14, fill=fill)
        head_y = hip - h * 0.34
    # Arms, up: dancing.
    arm = max(2.0, 7 * s)
    for side in (-1, 1):
        sx, sy = fx + side * w * 0.42, hip - h * 0.25
        up = rnd.random() < 0.7
        ex, ey = sx + side * rnd.uniform(16, 34) * s, sy - (rnd.uniform(40, 70) if up else -rnd.uniform(5, 25)) * s
        out += path(f"M{sx:.1f},{sy:.1f} Q{sx + side * 22 * s:.1f},{sy - 8 * s:.1f} {ex:.1f},{ey:.1f}", stroke=colour, sw=arm)
        out += circle(ex, ey, arm * 0.9, fill=lighten(colour, 0.3))
    # Eyes, some on stalks.
    eyes = rnd.choice([1, 2, 2, 3])
    for k in range(eyes):
        ex = fx + (k - (eyes - 1) / 2) * w * 0.26
        if rnd.random() < 0.35:
            top = head_y - rnd.uniform(28, 48) * s
            out += line(ex, head_y, ex, top, dark, max(1.5, 3 * s))
            ey = top
        else:
            ey = head_y
        er = max(2.5, 8 * s)
        out += circle(ex, ey, er, fill="#ffffff", stroke="#222", sw=max(0.8, 1.2 * s))
        out += circle(ex + er * 0.25, ey + er * 0.2, er * 0.45, fill="#15121a")
    return out


def crowd(seed: int) -> str:
    rnd = random.Random(seed)
    spots = []
    for _ in range(26):
        spots.append((rnd.uniform(-6.5, 6.5), rnd.uniform(7.0, 15.5)))
    spots.sort(key=lambda p: -p[1])
    out = ""
    for x, z in spots:
        out += alien(x, z, rnd.choice(ALIEN_COLOURS), rnd)
    return out


def stand_edge() -> str:
    y = 578
    out = rect(0, y, WIDTH, HEIGHT - y, 0, fill=D.linear([(0, "#16101e", 1), (1, "#0a070e", 1)]))
    out += line(0, y, WIDTH, y, "#5fe3c8", 3)
    out += line(0, y, WIDTH, y, "#5fe3c8", 14, opacity=0.15)
    rail = y - 46
    out += line(0, rail, WIDTH, rail, "#1a1622", 8)
    out += line(0, rail, WIDTH, rail, "#7a7090", 3)
    for k in range(13):
        px = 40 + k * 128
        out += line(px, rail, px, y, "#2a2434", 6)
    return out


def scene(svg: str, pw: float, ph: float, hands: str, ppm: float, colour: str, seed: int = 5, upright=None) -> str:
    """The room, and the instrument in front of it, squashed as seen from
    above at an angle, its near edge cut by the bottom of the picture."""
    out = room_shell() + dance_floor(seed) + crowd(seed) + stand_edge()
    target_w = min(1180, 1180 * (1.3 / max(1.0, pw / ppm)))
    s = target_w / pw
    squash = 0.52
    x0 = (WIDTH - pw * s) / 2
    y0 = 600
    # The lamp over it: a shade, a cone of light, a pool on the stand.
    out += path(f"M{WIDTH / 2 - 40},40 L{WIDTH / 2 + 40},40 L{WIDTH / 2 + 520},{y0 + ph * s * squash * 0.6} L{WIDTH / 2 - 520},{y0 + ph * s * squash * 0.6} Z",
                fill=D.linear([(0, "#ffe9c8", 0.22), (1, "#ffe9c8", 0.0)]))
    out += path(f"M{WIDTH / 2 - 60},40 L{WIDTH / 2 + 60},40 L{WIDTH / 2 + 34},0 L{WIDTH / 2 - 34},0 Z", fill="#2a2430")
    out += ellipse(WIDTH / 2, 42, 50, 6, fill="#fff3dc", filter_=D.blur(4))
    out += ellipse(WIDTH / 2, y0 + ph * s * squash * 0.5, pw * s * 0.62, ph * s * squash * 0.75, fill=D.radial([(0, colour, 0.35), (1, colour, 0)]))
    # The instrument and the hands on it.
    out += group(svg, transform=f"translate({x0:.1f},{y0:.1f}) scale({s:.4f},{s * squash:.4f})")
    if upright:
        # What stands up on the instrument, at full height on its base line.
        part, base = upright
        out += group(part, transform=f"translate({x0:.1f},{y0 + base * s * squash:.1f}) scale({s:.4f}) translate(0,{-base})")
    out += group(hands, transform=f"translate({x0:.1f},{y0:.1f}) scale({s:.4f},{s * squash:.4f})")
    # The near edge of the picture darkens a little, as a lens does.
    out += rect(0, 0, WIDTH, HEIGHT, 0, fill=D.radial([(0.55, "#000", 0), (1, "#000", 0.55)], cx=0.5, cy=0.45, r=0.75))
    _ = math
    return out
