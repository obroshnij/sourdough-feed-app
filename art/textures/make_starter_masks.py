"""Starter runtime masks for Godot (D-037). Pure numpy, deterministic, no Blender.

Run from the repo root:
    python3 -I art/textures/make_starter_masks.py

Writes 8-bit PNGs (gray + alpha, linear data, never color-managed):
    assets/textures/starter_top_pits.png       512 x 512, tiles in u and v
    assets/textures/starter_liner_streaks.png  512 x 256, tiles in u; v is clamped
    assets/textures/starter_side_bubbles_wrap.png  2048 x 512, once around the jar, tiles in
                    u and v (6B, art-direction §24.2). Drawn last from the same generator.
    assets/textures/starter_side_mask_v2.png  2048 x 512, the same size, scale and channels as
                    the wrap mask, for the Phase 8 close-up bubbles (art-direction §25.2 and
                    §25.8.6): denser, partly merged large pockets, so pocket coverage reaches
                    about 62% at density 1 and size 1 (the wrap mask tops out at 46%). Drawn
                    after everything above from its own seed, so the masks above stay
                    byte-identical. The game reads it only once T2 ports the close-up layer.
    art/textures/side_mask_v2_coverage.json  the measured coverage grids of both side masks
                    and the proposed rise to (bubble_density, bubble_size) table for VisualMapper.
The old 512 x 512 starter_side_bubbles.png is retired in 6B. Its features are still drawn
first, without writing the file, so the masks above stay byte-identical.

    python3 -I art/textures/make_starter_masks.py --no-v2   skips the v2 mask and the JSON

Channel meaning (docs/art-direction.md §16.3 and §16.4 have the UV mapping and shader math):
    side, top   L = feature field F: 1 - rho inside a bubble or pit (rho = 0 at its
                    center, 1 at its full-size edge), 0 outside. Thresholding F at
                    1 - s shows every feature scaled to s about its own center, so
                    irregular outlines stay irregular at every size.
                A = presence rank P of the nearest feature (Voronoi), 0.02..0.90.
                    A feature exists when bubble_density > P. Big and clustered
                    features get low ranks, so they appear first. 1.0 = far from
                    any feature.
    liner       L = residue onset E: residue shows where E > 1 - streak_amount.
                    Ring at the peak line first, then drips, then a faint haze.
                    E above the threshold also reads as film thickness.
                A = drying breakup D: dried residue is removed where D < 0.35 x age.
                    Soft patches go first, so old film thins out, never into grit.

Every random draw comes from one seeded generator, so re-running gives
byte-identical files.
"""

import json
import math
import os
import struct
import sys
import zlib

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT_DIR = os.path.join(REPO, "assets", "textures")
SEED = 20261126

# --- Physical scales. Mirror these in the shader (art-direction.md §16.3). -----
STARTER_R_M = 0.0380                      # Starter_Body radius (mesh contract)
SIDE_PX = 512
SIDE_REPEATS = 4                          # tiles around the circumference
SIDE_TILE_M = 2.0 * math.pi * STARTER_R_M / SIDE_REPEATS     # 0.05969 m, square texels
# 6B wrap mask (art-direction §24.2): one tile all the way around, so the held jar never shows
# the same bubbles every 90 degrees. Same 0.1166 mm/px and the same 59.69 mm height per tile in v,
# so the shader keeps SIDE_TILE_M = 0.059690 and sets SIDE_REPEATS = 1.0.
SIDE_WRAP_W, SIDE_WRAP_H = 2048, 512
SIDE_WRAP_TILE_W_M = 2.0 * math.pi * STARTER_R_M                # 0.23876 m around
SIDE_WRAP_SCALE = 4                       # 4x the area of the 512 tile: 4x the features
TOP_PX = 512
TOP_TILE_M = 0.048                        # planar tile on the cap (cap is 76 mm across)
LINER_R_M = 0.03835                       # Starter_Liner radius
LINER_W, LINER_H = 512, 256
LINER_REPEATS = 2
LINER_TILE_W_M = 2.0 * math.pi * LINER_R_M / LINER_REPEATS  # 0.12048 m
LINER_SPAN_M = LINER_TILE_W_M * LINER_H / LINER_W            # 0.06024 m, square texels
LINER_EDGE_V = 0.10                       # the peak line sits at v = 0.10

P_MIN, P_MAX = 0.02, 0.90                 # rank range; density 1.0 shows every feature
VORONOI_PAD_PX = 20                       # rank cells reach this far past each feature


# =============================================================================
# PNG (gray + alpha, 8 bit) without PIL
# =============================================================================
def write_png_la(path, lum, alpha):
    """lum, alpha: float arrays in 0..1, shape (h, w). Row 0 is the top of the image."""
    h, w = lum.shape
    la = np.empty((h, w, 2), dtype=np.uint8)
    la[..., 0] = np.clip(np.round(lum * 255.0), 0, 255)
    la[..., 1] = np.clip(np.round(alpha * 255.0), 0, 255)
    raw = b"".join(b"\x00" + la[y].tobytes() for y in range(h))

    def chunk(tag, data):
        c = struct.pack(">I", len(data)) + tag + data
        return c + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 4, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(raw, 9))
    png += chunk(b"IEND", b"")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(png)
    return la


# =============================================================================
# Periodic noise helpers (everything tiles because it is built on a torus)
# =============================================================================
def periodic_noise(rng, h, w, scale_px, aniso=(1.0, 1.0)):
    """Smooth Gaussian random field that wraps in both axes. Returns 0..1, mean 0.5.

    scale_px: feature size in pixels. aniso = (sx, sy) stretches features by sx along
    x and sy along y (frequencies are scaled by it, so a bigger value = longer).
    """
    white = rng.standard_normal((h, w))
    fy = np.fft.fftfreq(h)[:, None] * aniso[1]
    fx = np.fft.fftfreq(w)[None, :] * aniso[0]
    k2 = fx * fx + fy * fy
    spec = np.exp(-k2 * (math.pi * scale_px) ** 2)
    field = np.real(np.fft.ifft2(np.fft.fft2(white) * spec))
    field = (field - field.mean()) / (field.std() + 1e-9)
    return np.clip(0.5 + 0.18 * field, 0.0, 1.0)


def rank_normalize(a):
    """Map values to their rank: an even 0..1 histogram, same ordering."""
    flat = a.ravel()
    order = np.argsort(flat, kind="stable")
    out = np.empty_like(flat, dtype=np.float64)
    out[order] = np.linspace(0.0, 1.0, flat.size)
    return out.reshape(a.shape)


def wrap_delta(d, period):
    return (d + period / 2.0) % period - period / 2.0


# =============================================================================
# Feature masks (side bubbles, top pits)
# =============================================================================
class Feature:
    __slots__ = ("cx", "cy", "r", "aspect", "tilt", "tear", "harm", "rank_key",
                 "size_key", "cluster_key", "parent", "p")

    def boundary(self, theta):
        """Unit-shape radius at local angle theta (y up). Star-shaped by construction."""
        rr = np.ones_like(theta)
        for k, (amp, ph) in enumerate(self.harm, start=2):
            rr = rr + amp * np.cos(k * theta + ph)
        # Egg plus a pinched tip: tear > 0 points the tip up, < 0 points it down.
        s = np.sin(theta) * np.sign(self.tear) if self.tear else 0.0
        if self.tear:
            t = abs(self.tear)
            rr = rr * (1.0 - 0.35 * t * s)                 # rounder at the head
            tip = np.clip(s, 0.0, 1.0) ** 6
            rr = rr * (1.0 + 0.55 * t * tip)               # elongated toward the tip
            rr = rr * (1.0 - 0.45 * t * tip * (np.cos(theta) ** 2))
        return np.maximum(rr, 0.35)


def make_shape(rng, cls, mm_per_px):
    f = Feature()
    lo, hi = cls["r_mm"]
    # Log-uniform radius: many small, a few large within each class.
    f.r = math.exp(rng.uniform(math.log(lo), math.log(hi))) / mm_per_px
    a_lo, a_hi = cls["aspect"]
    f.aspect = rng.uniform(a_lo, a_hi)
    if rng.random() < cls.get("flat_share", 0.0):          # a few lie sideways
        f.aspect = 1.0 / f.aspect
    f.tilt = rng.normal(0.0, cls.get("tilt_sd", 0.25))
    t_lo, t_hi = cls["tear"]
    tear = rng.uniform(t_lo, t_hi) if rng.random() < cls.get("tear_share", 0.0) else 0.0
    f.tear = tear * (1.0 if rng.random() < 0.7 else -1.0)
    w_lo, w_hi = cls["wobble"]
    wob = rng.uniform(w_lo, w_hi)
    f.harm = [(wob * rng.uniform(0.3, 1.0) / (k ** 0.6), rng.uniform(0, 2 * math.pi))
              for k in range(2, 7)]
    f.parent = None
    return f


def tile_size(size_px):
    """size_px is one int for a square tile, or (width, height) for a rectangular one."""
    if isinstance(size_px, tuple):
        return float(size_px[0]), float(size_px[1])
    return float(size_px), float(size_px)


def place_features(rng, size_px, mm_per_px, classes, n_clusters, cluster_sd_mm):
    W, H = tile_size(size_px)
    wh = np.array([W, H])
    # uniform(0, 1) * W gives the same bits as uniform(0, W), so square tiles are unchanged.
    parents = rng.uniform(0.0, 1.0, size=(n_clusters, 2)) * wh
    sds = rng.uniform(cluster_sd_mm[0], cluster_sd_mm[1], size=n_clusters) / mm_per_px
    placed = []
    pos = np.zeros((0, 2))
    rad = np.zeros(0)

    def cluster_density(x, y):
        dx = wrap_delta(parents[:, 0] - x, W)
        dy = wrap_delta(parents[:, 1] - y, H)
        return float(np.sum(np.exp(-(dx * dx + dy * dy) / (2.0 * sds * sds))))

    for cls in classes:
        for _ in range(cls["n"]):
            f = make_shape(rng, cls, mm_per_px)
            ext = f.r * math.sqrt(max(f.aspect, 1.0 / f.aspect))
            ok = False
            for _try in range(300):
                if rng.random() < cls["clustered"]:
                    j = rng.integers(n_clusters)
                    x, y = parents[j] + rng.normal(0, sds[j], size=2)
                else:
                    x, y = rng.uniform(0.0, 1.0, size=2) * wh
                x %= W
                y %= H
                if len(rad):
                    dx = wrap_delta(pos[:, 0] - x, W)
                    dy = wrap_delta(pos[:, 1] - y, H)
                    gap = np.hypot(dx, dy) - (rad + ext) * cls.get("spacing", 0.95)
                    if np.any(gap < 0):
                        continue
                ok = True
                break
            if not ok:
                continue
            f.cx, f.cy = x, y
            f.size_key = ext
            f.cluster_key = cluster_density(x, y)
            f.rank_key = rng.random()
            placed.append(f)
            pos = np.vstack([pos, [x, y]])
            rad = np.append(rad, ext)
            # Merged voids: a satellite overlapping the parent (peanut and lobed shapes).
            if rng.random() < cls.get("merge_share", 0.0):
                s = make_shape(rng, cls, mm_per_px)
                s.r = f.r * rng.uniform(0.45, 0.75)
                s.aspect = rng.uniform(1.0, 1.4)
                ang = rng.uniform(0, 2 * math.pi)
                d = (f.r + s.r) * rng.uniform(0.55, 0.85)
                s.cx = (x + d * math.cos(ang)) % W
                s.cy = (y + d * math.sin(ang)) % H
                s.parent = f
                s.size_key = ext
                s.cluster_key = f.cluster_key
                s.rank_key = f.rank_key
                placed.append(s)
    return placed


def assign_ranks(features, w_size, w_cluster, w_rand):
    roots = [f for f in features if f.parent is None]
    sizes = np.array([f.size_key for f in roots])
    clus = np.array([f.cluster_key for f in roots])
    rnd = np.array([f.rank_key for f in roots])
    size_pct = rank_normalize(sizes)
    clus_pct = rank_normalize(clus)
    score = w_size * (1.0 - size_pct) + w_cluster * (1.0 - clus_pct) + w_rand * rnd
    order = np.argsort(score, kind="stable")
    ranks = np.empty(len(roots))
    ranks[order] = np.linspace(P_MIN, P_MAX, len(roots))
    for f, p in zip(roots, ranks):
        f.p = float(p)
    for f in features:
        if f.parent is not None:
            f.p = f.parent.p


def footprint(f, W, H):
    """The texels around feature f: (index, rho, edge px to the outline along the ray)."""
    ext = f.r * math.sqrt(max(f.aspect, 1.0 / f.aspect)) * 1.6
    h = int(math.ceil(ext + VORONOI_PAD_PX))
    ix0, iy0 = int(math.floor(f.cx)), int(math.floor(f.cy))
    offs = np.arange(-h, h + 1)
    xs = ix0 + offs
    ys = iy0 + offs
    dx = (xs + 0.5 - f.cx)[None, :]
    dy_up = -(ys + 0.5 - f.cy)[:, None]            # image rows grow down; shapes use y up
    c, s = math.cos(f.tilt), math.sin(f.tilt)
    lx = c * dx + s * dy_up
    ly = -s * dx + c * dy_up
    sa = math.sqrt(f.aspect)
    qx = lx / (f.r / sa)
    qy = ly / (f.r * sa)
    qd = np.hypot(qx, qy)
    theta = np.arctan2(qy, qx)
    rho = qd / f.boundary(theta)
    dist = np.hypot(dx, dy_up)
    rw = np.where(rho > 1e-6, dist / np.maximum(rho, 1e-6), f.r)
    edge = dist - rw                                # px to the outline along the ray
    return np.ix_(ys % H, xs % W), rho, edge


def share_overlap_ranks(features, size_px):
    """Side mask v2: features whose outlines overlap become one void with one rank (its largest
    member's), so it appears all at once. Otherwise P switches rank inside the overlap and a pocket that is
    in while its neighbor is out gets cut along that line, a hard edge through its deep part (seen
    as a dark jagged strip in the 3x captures). Returns the group sizes."""
    W, H = (int(v) for v in tile_size(size_px))
    owner = np.full((H, W), -1, dtype=np.int64)
    up = list(range(len(features)))

    def find(i):
        while up[i] != i:
            up[i] = up[up[i]]
            i = up[i]
        return i

    for i, f in enumerate(features):
        sub, rho, _ = footprint(f, W, H)
        inside = rho < 1.0
        cur = owner[sub]
        for j in np.unique(cur[inside & (cur >= 0)]):
            a, b = find(i), find(int(j))
            if a != b:
                up[a] = b
        owner[sub] = np.where(inside & (cur < 0), i, cur)
    groups = {}
    for i in range(len(features)):
        groups.setdefault(find(i), []).append(i)
    for members in groups.values():
        p = features[max(members, key=lambda i: features[i].r)].p
        for i in members:
            features[i].p = p
    return sorted((len(m) for m in groups.values()), reverse=True)


def rasterize(features, size_px):
    W, H = (int(v) for v in tile_size(size_px))
    F = np.zeros((H, W))
    P = np.ones((H, W))
    best = np.full((H, W), float(VORONOI_PAD_PX))
    for f in features:
        sub, rho, edge = footprint(f, W, H)
        F[sub] = np.maximum(F[sub], np.clip(1.0 - rho, 0.0, 1.0))
        cur = best[sub]
        win = edge < cur
        best[sub] = np.where(win, edge, cur)
        P[sub] = np.where(win, f.p, P[sub])
    return F, P


SIDE_CLASSES = [
    # Pressed against the glass: flattened, mostly taller than wide, some teardrops
    # and merged lobes. Big ones are rarer and more irregular.
    dict(n=30, r_mm=(1.5, 4.6), aspect=(1.15, 2.1), flat_share=0.12, tilt_sd=0.30,
         tear=(0.25, 0.75), tear_share=0.55, wobble=(0.08, 0.22), clustered=0.75,
         merge_share=0.40, spacing=0.90),
    dict(n=110, r_mm=(0.7, 1.5), aspect=(1.0, 1.7), flat_share=0.15, tilt_sd=0.30,
         tear=(0.2, 0.6), tear_share=0.35, wobble=(0.05, 0.15), clustered=0.75,
         merge_share=0.18, spacing=0.92),
    dict(n=260, r_mm=(0.32, 0.7), aspect=(1.0, 1.4), flat_share=0.2, tilt_sd=0.35,
         tear=(0.1, 0.4), tear_share=0.15, wobble=(0.03, 0.09), clustered=0.7,
         merge_share=0.05, spacing=0.95),
    dict(n=520, r_mm=(0.23, 0.34), aspect=(1.0, 1.25), tilt_sd=0.4,
         tear=(0.0, 0.0), wobble=(0.0, 0.05), clustered=0.6, spacing=1.0),
]

TOP_CLASSES = [
    # Seen from above: rounder. Craters are popped bubbles, pits are smaller,
    # pinholes are the many tiny dark dots.
    dict(n=14, r_mm=(1.3, 3.0), aspect=(1.0, 1.3), tilt_sd=1.5,
         tear=(0.1, 0.3), tear_share=0.25, wobble=(0.10, 0.24), clustered=0.6,
         merge_share=0.35, spacing=0.95),
    dict(n=70, r_mm=(0.5, 1.3), aspect=(1.0, 1.25), tilt_sd=1.5,
         tear=(0.0, 0.0), wobble=(0.05, 0.15), clustered=0.65, merge_share=0.12,
         spacing=0.95),
    dict(n=420, r_mm=(0.19, 0.45), aspect=(1.0, 1.15), tilt_sd=1.5,
         tear=(0.0, 0.0), wobble=(0.0, 0.06), clustered=0.6, spacing=1.05),
]


def feature_mask(rng, size_px, tile_m, classes, n_clusters, cluster_sd_mm):
    """tile_m is the tile's width in meters. Texels are square."""
    mm_per_px = tile_m * 1000.0 / tile_size(size_px)[0]
    feats = place_features(rng, size_px, mm_per_px, classes, n_clusters, cluster_sd_mm)
    assign_ranks(feats, w_size=0.40, w_cluster=0.25, w_rand=0.35)
    F, P = rasterize(feats, size_px)
    return F, P, feats, mm_per_px


# =============================================================================
# Liner residue (ring at the peak line, lacy film, a few drips, haze)
# =============================================================================
LINER_IMPRINT_CLASSES = [
    # Where bubbles touched the glass, the film is missing: residue is a negative
    # print of the bubble pattern, a little stretched by the slide down.
    dict(n=46, r_mm=(1.4, 3.8), aspect=(1.2, 2.2), tilt_sd=0.25, tear=(0.2, 0.6),
         tear_share=0.4, wobble=(0.08, 0.2), clustered=0.5, merge_share=0.35, spacing=0.85),
    dict(n=300, r_mm=(0.6, 1.4), aspect=(1.0, 1.8), tilt_sd=0.3, tear=(0.1, 0.5),
         tear_share=0.25, wobble=(0.05, 0.14), clustered=0.5, merge_share=0.15, spacing=0.88),
    dict(n=600, r_mm=(0.4, 0.6), aspect=(1.0, 1.3), tilt_sd=0.4, tear=(0.0, 0.0),
         wobble=(0.0, 0.06), clustered=0.4, spacing=0.95),
]


def cell_crackle(rng, h, w, cell_w, cell_h):
    """Jittered-grid Voronoi on a torus: (d2 - d1) in px, small along cell edges."""
    gw, gh = w // cell_w, h // cell_h
    jit = rng.uniform(0.1, 0.9, size=(gh, gw, 2))
    yy, xx = np.mgrid[0:h, 0:w] + 0.5
    cx, cy = xx / cell_w, yy / cell_h
    ix, iy = np.floor(cx).astype(int), np.floor(cy).astype(int)
    d1 = np.full((h, w), 1e9)
    d2 = np.full((h, w), 1e9)
    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            nx, ny = ix + ox, iy + oy
            j = jit[ny % gh, nx % gw]
            px = (nx + j[..., 0]) * cell_w
            py = (ny + j[..., 1]) * cell_h
            d = np.hypot(xx - px, yy - py)
            d2 = np.where(d < d1, d1, np.minimum(d2, d))
            d1 = np.minimum(d1, d)
    return d2 - d1


def liner_mask(rng):
    W, H = LINER_W, LINER_H
    mm = LINER_TILE_W_M * 1000.0 / W                    # mm per px
    edge_row = LINER_EDGE_V * H                         # peak line, 25.6 px from the top
    x = np.arange(W) + 0.5
    rows = (np.arange(H) + 0.5)[:, None]

    # Peak line: a soft wave plus rounded scallops where dome bubbles touched the glass.
    wave = (periodic_noise(rng, 8, W, 22.0)[4] - 0.5) * 6.0
    edge = edge_row + wave
    for _ in range(30):
        xc = rng.uniform(0, W)
        half = rng.uniform(2.5, 9.0)
        lift = rng.uniform(0.5, 1.4) * half * 0.55
        d = wrap_delta(x - xc, W) / half
        bump = np.where(np.abs(d) < 1.0, lift * np.sqrt(np.clip(1.0 - d * d, 0, 1)), 0.0)
        edge = np.minimum(edge, edge_row + wave - bump)
    depth = rows - edge[None, :]                        # px below the peak line
    below = np.clip(depth + 0.5, 0.0, 1.0)              # 1 px anti-aliased top edge

    streaky = periodic_noise(rng, H, W, 2.2, aniso=(1.0, 14.0))    # vertical smear grain
    blotch = periodic_noise(rng, H, W, 9.0, aniso=(1.0, 2.2))      # patchy, a little taller

    # Ring: the high-water mark, 3 to 8 mm deep, thickest at the very top.
    ring_w = (5.5 + (periodic_noise(rng, 8, W, 26.0)[2] - 0.5) * 9.0) / mm
    ring_w = ring_w[None, :] * (0.8 + 0.4 * blotch)
    ridge = np.exp(-np.clip(depth, 0, None) / (0.9 / mm))
    ring = np.clip(1.0 - (depth - ring_w) / (2.5 / mm), 0.0, 1.0)
    E_ring = (0.82 + 0.18 * ridge) * ring

    # Lace film: thins with depth, streaked downward, holes where bubbles were.
    film = (0.66 - 0.56 * np.clip(depth / (40.0 / mm), 0, 1)) * (0.45 + 1.1 * streaky)
    film = film * (0.55 + 0.9 * blotch)
    feats = place_features(rng, W, mm, LINER_IMPRINT_CLASSES, n_clusters=18,
                           cluster_sd_mm=(3.0, 9.0))
    for f in feats:
        f.p = 0.5
    imp, _ = rasterize(feats, W)
    imp = imp[:H]
    holes = np.clip((imp - 0.08) / 0.10, 0, 1)
    film = film * (1.0 - holes)
    E_ring = E_ring * (1.0 - 0.85 * holes * np.clip(depth / (1.2 / mm), 0, 1))

    # Drips: a few soft runs from the ring, wavy, tapering, some ending in a bead.
    E_drip = np.zeros((H, W))
    for _ in range(24):
        x0 = rng.uniform(0, W)
        top = float(np.interp(x0, x, edge)) + rng.uniform(0.5, 1.0) * float(ring_w.mean())
        length = math.exp(rng.uniform(math.log(4.0 / mm), math.log(34.0 / mm)))
        w0 = rng.uniform(0.9, 3.0) / mm
        s0 = rng.uniform(0.7, 0.95)
        bead = rng.random() < 0.5
        t = (rows - top) / length
        tc = np.clip(t, 0, 1)
        cx = x0 + rng.uniform(0.5, 2.0) * np.sin(tc * rng.uniform(2.0, 4.0) + rng.uniform(0, 6.3))
        width = w0 * (1.0 - 0.6 * tc)
        if bead:
            width = width * (1.0 + 0.7 * np.exp(-((t - 0.95) / 0.05) ** 2))
        dx = wrap_delta(x[None, :] - cx, W)
        across = np.clip(1.0 - (2.0 * dx / np.maximum(width, 0.8)) ** 2, 0, 1)
        along = s0 * (1.0 - 0.35 * tc) * (0.85 + 0.3 * streaky)
        tip = np.clip((1.0 - t) * length / max(w0 * 0.5, 1.0), 0, 1)
        start = np.clip((rows - top + 6.0) / 6.0, 0, 1)
        E_drip = np.maximum(E_drip, along * np.sqrt(across) * tip * start)

    # Haze: a thin wet film that shows only at high streak_amount.
    haze = (0.08 + 0.2 * streaky) * np.clip(1.0 - depth / (50.0 / mm), 0, 1)

    E = np.maximum.reduce([E_ring, film, E_drip, haze]) * below
    fade_bottom = np.clip((H - 2.0 - rows) / 6.0, 0, 1)    # clamp-safe: last rows are zero
    E = np.clip(E * fade_bottom, 0, 1)

    # Drying breakup: soft patches about 5 to 8 mm across, with only a hint of
    # cracking at their edges. Fine cells read as grit at game distance, and the
    # gaps showed dark hooch and the sage wall as olive specks (Phase 2 review).
    crack = np.clip(cell_crackle(rng, H, W, 22, 30) / 8.0, 0, 1)
    fine = periodic_noise(rng, H, W, 4.0)
    coarse = periodic_noise(rng, H, W, 14.0, aniso=(1.0, 1.6))
    D = rank_normalize(0.15 * crack + 0.25 * fine + 0.60 * coarse)
    return E, D, edge


# =============================================================================
# Side mask v2 (Phase 8, art-direction §25.2 and §25.8.6)
# =============================================================================
SEED_V2 = 20261222
# Per 512 x 512 tile, times SIDE_WRAP_SCALE for the wrap. Same scale as the wrap mask (0.1166 mm/px).
# Against SIDE_CLASSES: a new class of big lobed pockets, more large and medium pockets, a little less
# spacing so neighbors touch and merge, and twice the share of lobes on the big ones. Coverage at
# density 1 and size 1 is about 62% (union of the outlines), so paste walls always show between them.
SIDE_V2_CLASSES = [
    dict(n=9, r_mm=(3.0, 5.4), aspect=(1.1, 1.8), flat_share=0.15, tilt_sd=0.30,
         tear=(0.25, 0.7), tear_share=0.45, wobble=(0.10, 0.24), clustered=0.6,
         merge_share=0.60, spacing=0.86),
    dict(n=36, r_mm=(1.6, 3.0), aspect=(1.1, 2.0), flat_share=0.12, tilt_sd=0.30,
         tear=(0.25, 0.75), tear_share=0.5, wobble=(0.08, 0.22), clustered=0.7,
         merge_share=0.40, spacing=0.88),
    dict(n=150, r_mm=(0.75, 1.6), aspect=(1.0, 1.7), flat_share=0.15, tilt_sd=0.30,
         tear=(0.2, 0.6), tear_share=0.35, wobble=(0.05, 0.15), clustered=0.7,
         merge_share=0.18, spacing=0.88),
    dict(n=340, r_mm=(0.34, 0.75), aspect=(1.0, 1.4), flat_share=0.2, tilt_sd=0.35,
         tear=(0.1, 0.4), tear_share=0.15, wobble=(0.03, 0.09), clustered=0.6,
         merge_share=0.05, spacing=0.92),
    dict(n=700, r_mm=(0.23, 0.34), aspect=(1.0, 1.25), tilt_sd=0.4,
         tear=(0.0, 0.0), wobble=(0.0, 0.05), clustered=0.5, spacing=1.0),
]
# Rank weights: less weight on size than v1 (0.40), so coverage keeps growing with density instead of
# saturating once the big pockets are in.
V2_RANK_W = (0.25, 0.25, 0.50)

# The shader's feature() constants (starter_common.gdshaderinc). Coverage below mirrors feature():
# a texel is pocket where F > 1 - frac, frac = (SIZE_MIN + (1 - SIZE_MIN) * size) * grow.
GROW_RAMP = 0.08
SIZE_MIN = 0.12
# §25.2's target, agreed with sci-p8: about (1 - 0.9 / rise) - 0.10, capped near 60% at rise 3.0.
COVER_OFFSET = 0.10
# The proposed density path: pockets keep appearing until rise 2.5. size is then solved per rise so
# coverage meets the target on the v2 mask.
DENSITY_AT_1, DENSITY_FULL_RISE = 0.15, 2.5


def _smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def quantize(a):
    return np.round(np.clip(a, 0.0, 1.0) * 255.0) / 255.0


def coverage(F, P, density, size):
    """Share of texels inside a pocket at (density, size), as the shader's feature() draws it."""
    grow = _smoothstep(P, P + GROW_RAMP, density)
    frac = (SIZE_MIN + (1.0 - SIZE_MIN) * size) * grow
    return float(np.mean((F > 1.0 - frac) & (frac >= 0.002)))


def cover_target(rise):
    return max(0.0, 1.0 - 0.9 / rise - COVER_OFFSET)


def density_for_rise(rise):
    k = (rise - 1.0) / (DENSITY_FULL_RISE - 1.0)
    return min(1.0, max(0.0, DENSITY_AT_1 + (1.0 - DENSITY_AT_1) * k))


def size_for(F, P, density, target):
    """Smallest size in 0..1 whose coverage reaches target at this density (bisection)."""
    if coverage(F, P, density, 0.0) >= target:
        return 0.0
    if coverage(F, P, density, 1.0) <= target:
        return 1.0
    lo, hi = 0.0, 1.0
    for _ in range(14):
        mid = 0.5 * (lo + hi)
        if coverage(F, P, density, mid) >= target:
            hi = mid
        else:
            lo = mid
    return hi


def side_mask_v2():
    rng = np.random.default_rng(SEED_V2)
    classes = [dict(c, n=c["n"] * SIDE_WRAP_SCALE) for c in SIDE_V2_CLASSES]
    size_px = (SIDE_WRAP_W, SIDE_WRAP_H)
    mmpp = SIDE_WRAP_TILE_W_M * 1000.0 / SIDE_WRAP_W
    feats = place_features(rng, size_px, mmpp, classes, 12 * SIDE_WRAP_SCALE, (3.0, 9.0))
    assign_ranks(feats, *V2_RANK_W)
    groups = share_overlap_ranks(feats, size_px)
    F, P = rasterize(feats, size_px)
    return F, P, feats, mmpp, groups


def coverage_report(F1, P1, F2, P2):
    """The measured grids and the proposed rise table, on the masks as stored (8 bit)."""
    F1, P1, F2, P2 = quantize(F1), quantize(P1), quantize(F2), quantize(P2)
    steps = [round(0.1 * i, 1) for i in range(11)]
    grid = {}
    for name, F, P in (("v1_wrap", F1, P1), ("v2", F2, P2)):
        grid[name] = [[round(100.0 * coverage(F, P, d, s), 1) for s in steps] for d in steps]
    looks = {"freshly_fed": (0.1, 0.1), "active": (0.7, 0.35), "at_peak": (0.65, 0.8),
             "collapsing": (0.4, 0.75), "hungry": (0.2, 0.85)}
    today = {k: {"density": d, "size": s, "v1_pct": round(100.0 * coverage(F1, P1, d, s), 1),
                 "v2_pct": round(100.0 * coverage(F2, P2, d, s), 1)} for k, (d, s) in looks.items()}
    table = []
    last = -1.0
    for i in range(21):
        rise = round(1.0 + 0.1 * i, 1)
        target = cover_target(rise)
        d = density_for_rise(rise)
        s = size_for(F2, P2, d, target)
        got = coverage(F2, P2, d, s)
        assert got >= last - 1e-9, "coverage must grow with rise"
        last = got
        table.append({"rise": rise, "target_pct": round(100.0 * target, 1), "bubble_density": round(d, 3),
                      "bubble_size": round(s, 3), "v2_pct": round(100.0 * got, 1)})
    return {
        "about": "Pocket coverage in percent: the share of side-mask texels inside a pocket at "
                 "(bubble_density, bubble_size), as starter.gdshader feature() draws it (air > 0.5), "
                 "on the 8-bit masks as stored. Rows are density 0.0 to 1.0, columns size 0.0 to 1.0, "
                 "step 0.1. Mask measurement, not a render. art-direction.md §25.2 and §25.8.6.",
        "steps": steps,
        "grid_pct": grid,
        "today_looks": today,
        "rise_table": {
            "about": "Proposed VisualMapper path for the side layer only (new side_density and "
                     "side_size; the cap and the bubble pops keep bubble_density and bubble_size), on the "
                     "v2 mask, for white_bread (SIZE_K 1, no liquid): keep today's flour and liquid factors "
                     "on top. target = max(0, 1 - 0.9 / rise - 0.10). density = clamp(0.15 + 0.85 * "
                     "(rise - 1) / 1.5). size is solved so coverage meets the target; read it linearly "
                     "between rows. Feed it rise_eff = rise + min(0.5 * (peak_rise - rise), 0.2), so a "
                     "collapsing starter keeps a little of its peak's pockets and never more than the peak's.",
            "rows": table,
        },
    }


# =============================================================================
def main():
    rng = np.random.default_rng(SEED)
    os.makedirs(OUT_DIR, exist_ok=True)

    # The old 512 tile is still drawn, so the generator reaches the top and liner masks in the same
    # state and they stay byte-identical. It is no longer written: the game and the Blender reference
    # renders use the wrap tile below (6B, art-direction §24.2).
    F, P, feats, mmpp = feature_mask(rng, SIDE_PX, SIDE_TILE_M, SIDE_CLASSES,
                                     n_clusters=12, cluster_sd_mm=(3.0, 8.0))
    print("SKIPPED starter_side_bubbles.png (retired in 6B), %d features drawn to keep the sequence"
          % len(feats))

    F, P, feats, mmpp = feature_mask(rng, TOP_PX, TOP_TILE_M, TOP_CLASSES,
                                     n_clusters=9, cluster_sd_mm=(2.5, 6.0))
    path = os.path.join(OUT_DIR, "starter_top_pits.png")
    write_png_la(path, F, P)
    print("WROTE %s  %dx%d  %d features  %.4f mm/px  tile %.2f mm  coverage %.1f%%"
          % (path, TOP_PX, TOP_PX, len(feats), mmpp, TOP_TILE_M * 1000,
             100.0 * np.mean(F > 0)))

    E, D, _edge = liner_mask(rng)
    path = os.path.join(OUT_DIR, "starter_liner_streaks.png")
    write_png_la(path, E, D)
    print("WROTE %s  %dx%d  %.4f mm/px  span %.2f mm  peak line at v=%.2f"
          % (path, LINER_W, LINER_H, LINER_TILE_W_M * 1000 / LINER_W,
             LINER_SPAN_M * 1000, LINER_EDGE_V))

    wrap_classes = [dict(c, n=c["n"] * SIDE_WRAP_SCALE) for c in SIDE_CLASSES]
    F, P, feats, mmpp = feature_mask(rng, (SIDE_WRAP_W, SIDE_WRAP_H), SIDE_WRAP_TILE_W_M,
                                     wrap_classes, n_clusters=12 * SIDE_WRAP_SCALE,
                                     cluster_sd_mm=(3.0, 8.0))
    path = os.path.join(OUT_DIR, "starter_side_bubbles_wrap.png")
    write_png_la(path, F, P)
    print("WROTE %s  %dx%d  %d features  %.4f mm/px  around %.2f mm, v span %.2f mm  coverage %.1f%%"
          % (path, SIDE_WRAP_W, SIDE_WRAP_H, len(feats), mmpp, SIDE_WRAP_TILE_W_M * 1000,
             SIDE_WRAP_TILE_W_M * 1000 * SIDE_WRAP_H / SIDE_WRAP_W, 100.0 * np.mean(F > 0)))

    if "--no-v2" in sys.argv[1:]:
        return
    F2, P2, feats2, mmpp2, groups = side_mask_v2()
    path = os.path.join(OUT_DIR, "starter_side_mask_v2.png")
    write_png_la(path, F2, P2)
    print("WROTE %s  %dx%d  %d features in %d voids (largest %s)  %.4f mm/px  coverage %.1f%% (8 bit, density 1, size 1)"
          % (path, SIDE_WRAP_W, SIDE_WRAP_H, len(feats2), len(groups), groups[:5], mmpp2,
             100.0 * coverage(quantize(F2), quantize(P2), 1.0, 1.0)))
    report = coverage_report(F, P, F2, P2)
    path = os.path.join(HERE, "side_mask_v2_coverage.json")
    with open(path, "w") as f:
        json.dump(report, f, indent=1)
        f.write("\n")
    print("WROTE %s" % path)
    for row in report["rise_table"]["rows"][::2]:
        print("  rise %.1f  target %4.1f%%  density %.3f  size %.3f  v2 %4.1f%%"
              % (row["rise"], row["target_pct"], row["bubble_density"], row["bubble_size"], row["v2_pct"]))


if __name__ == "__main__":
    main()
