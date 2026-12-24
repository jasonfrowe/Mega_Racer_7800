"""The racing line the AI drives, for make_tracks.py: a closed loop of points about 8 px apart, from the start.

The line comes from the track's rough centre by an elastic band: the loop is pulled tight, which takes the inside of
each corner, while the walls push it back to a safe distance. Each point has a heading (a game angle: 0 up, 64 left),
the room for a car to either side, and a speed to take it at (1/64 px a frame).
"""

import math
import sys

import numpy as np

WORLD_W, WORLD_H = 512, 384

CLEARANCE = 13.0    # px from the line to a wall, where the track allows
CAR_ROOM = 8.0      # px a car's centre keeps from a wall when off the line
SPACING = 8.0       # px between points of the racing line
MAX_POINTS = 250

# Speed model, in px and frames. Keep near the car in src/car.c.
TURN_RATE = 0.052   # rad per frame the AI is happy to turn at speed
BRAKE = 0.045       # px per frame per frame of braking
TOP_SPEED = 3.9     # px per frame, the cap on a hint


def edt_1d(f):
    """Squared distance transform of a 1-D sampled function (Felzenszwalb)."""
    n = len(f)
    d = np.zeros(n)
    v = np.zeros(n, dtype=int)
    z = np.zeros(n + 1)
    k = 0
    v[0] = 0
    z[0] = -math.inf
    z[1] = math.inf
    for q in range(1, n):
        while True:
            s = ((f[q] + q * q) - (f[v[k]] + v[k] * v[k])) / (2 * q - 2 * v[k])
            if s <= z[k]:
                k -= 1
            else:
                break
        k += 1
        v[k] = q
        z[k] = s
        z[k + 1] = math.inf
    k = 0
    for q in range(n):
        while z[k + 1] < q:
            k += 1
        d[q] = (q - v[k]) ** 2 + f[v[k]]
    return d


def distance_field(walls):
    """Euclidean distance in px from each pixel to the nearest wall pixel."""
    big = 1e9
    f = np.where(walls, 0.0, big)
    h, w = f.shape
    tmp = np.zeros_like(f)
    for x in range(w):
        tmp[:, x] = edt_1d(f[:, x])
    out = np.zeros_like(f)
    for y in range(h):
        out[y, :] = edt_1d(tmp[y, :])
    return np.sqrt(out)


def sample(field, x, y):
    """Bilinear sample of a field at fractional pixel positions."""
    h, w = field.shape
    x = np.clip(x, 0, w - 1.001)
    y = np.clip(y, 0, h - 1.001)
    x0 = np.floor(x).astype(int)
    y0 = np.floor(y).astype(int)
    fx = x - x0
    fy = y - y0
    a = field[y0, x0] * (1 - fx) + field[y0, x0 + 1] * fx
    b = field[y0 + 1, x0] * (1 - fx) + field[y0 + 1, x0 + 1] * fx
    return a * (1 - fy) + b * fy


def resample(pts, spacing):
    """Resample a closed polyline to points `spacing` apart."""
    closed = np.vstack([pts, pts[:1]])
    seg = np.linalg.norm(np.diff(closed, axis=0), axis=1)
    total = seg.sum()
    n = max(8, int(round(total / spacing)))
    cum = np.concatenate([[0], np.cumsum(seg)])
    t = np.linspace(0, total, n, endpoint=False)
    x = np.interp(t, cum, closed[:, 0])
    y = np.interp(t, cum, closed[:, 1])
    return np.stack([x, y], axis=1)


def segment_hits_wall(walls, a, b):
    n = int(max(abs(b[0] - a[0]), abs(b[1] - a[1]))) * 2 + 1
    xs = np.linspace(a[0], b[0], n).round().astype(int)
    ys = np.linspace(a[1], b[1], n).round().astype(int)
    ok = (xs >= 0) & (xs < WORLD_W) & (ys >= 0) & (ys < WORLD_H)
    if not ok.all():
        return True
    return walls[ys, xs].any()


def laplacian(pts):
    return (np.roll(pts, 1, axis=0) + np.roll(pts, -1, axis=0)) / 2 - pts


def elastic_band(guide, walls, dist, iters=1500, fair_iters=1500):
    """Pull the loop tight (shortest line), then fair it (least curvature)."""
    pts = resample(np.array(guide, dtype=float), 3.0)
    for i in range(len(pts)):
        if segment_hits_wall(walls, pts[i], pts[(i + 1) % len(pts)]):
            sys.exit(f"the track's line crosses a wall near {pts[i].round()}")
    gy, gx = np.gradient(dist)
    for it in range(iters + fair_iters):
        if it < iters:
            new = pts + 0.35 * laplacian(pts)
        else:
            # Least curvature over a wide window, so corners get wide arcs.
            spread = pts
            for _ in range(3):
                spread = spread + 0.5 * laplacian(spread)
            new = pts - 0.5 * laplacian(laplacian(spread))
        d = sample(dist, new[:, 0], new[:, 1])
        short = np.maximum(CLEARANCE - d, 0)
        g = np.stack([sample(gx, new[:, 0], new[:, 1]), sample(gy, new[:, 0], new[:, 1])], axis=1)
        gn = np.linalg.norm(g, axis=1, keepdims=True) + 1e-9
        new = new + 0.6 * short[:, None] * g / gn
        # Never step into, or through, a wall.
        step = np.clip(new - pts, -0.75, 0.75)
        new = pts + step
        d_new = sample(dist, new[:, 0], new[:, 1])
        keep = d_new > 1.5
        pts = np.where(keep[:, None], new, pts)
        if it % 25 == 24:
            pts = resample(pts, 3.0)
    return pts


def game_angle(dx, dy):
    """Game angle of a direction: forward is (-sin, -cos), 256 per turn."""
    a = math.atan2(-dx, -dy)
    return int(round(a * 256 / (2 * math.pi))) & 0xFF


def room(dist, p, nx, ny):
    """How far a car's centre may go along (nx, ny) and keep clear."""
    r = 0.0
    while r < 60:
        q = p + (r + 1) * np.array([nx, ny])
        if sample(dist, np.array([q[0]]), np.array([q[1]]))[0] < CAR_ROOM:
            break
        r += 1
    return int(r)


def racing_line(guide, walls, spec):
    """walls: where the line may not go. Point 0 is the guide's first."""
    dist = distance_field(walls)
    line = elastic_band(guide, walls, dist)
    length = float(np.linalg.norm(np.diff(np.vstack([line, line[:1]]), axis=0), axis=1).sum())
    spacing = max(SPACING, length / (MAX_POINTS - 1))
    pts = resample(line, spacing)
    pts = np.roll(pts, -int(np.argmin(np.linalg.norm(pts - np.array(guide[0]), axis=1))), axis=0)
    n = len(pts)
    d = np.roll(pts, -1, axis=0) - pts
    theta = np.arctan2(d[:, 1], d[:, 0])

    # Curvature from the turn over a window either side, then a speed.
    w = 2
    turn = np.zeros(n)
    for i in range(n):
        a, b = theta[(i - w) % n], theta[(i + w - 1) % n]
        turn[i] = abs((b - a + math.pi) % (2 * math.pi) - math.pi) / (2 * w - 1)
    v = np.minimum(TOP_SPEED, TURN_RATE * spec.get("ai_turn", 1.0) / np.maximum(turn / spacing, 1e-6))
    # Brake ahead of the corners: two passes round the loop.
    for _ in range(2):
        for i in range(n - 1, -1, -1):
            v[i] = min(v[i], math.sqrt(v[(i + 1) % n] ** 2 + 2 * BRAKE * spacing))
    u = d / (np.linalg.norm(d, axis=1, keepdims=True) + 1e-9)
    # Right of travel is (-dy, dx) in screen coordinates (y down).
    return dict(n=n, x=pts[:, 0].round().astype(int), y=pts[:, 1].round().astype(int),
                h=np.array([game_angle(*q) for q in d]),
                l=np.array([room(dist, pts[i], u[i, 1], -u[i, 0]) for i in range(n)]),
                r=np.array([room(dist, pts[i], -u[i, 1], u[i, 0]) for i in range(n)]),
                v=np.minimum(255, v * 64).astype(int))
