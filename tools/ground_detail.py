"""Bake a repeatable 6 m material tile. RGB = turf strokes, path gravel, stone relief."""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

size = 512
rng = np.random.default_rng(77041)
z, x = np.mgrid[0:size, 0:size]


def field(radius):
    noise = gaussian_filter(rng.normal(size=x.shape), radius, mode="wrap")
    return noise / noise.std()


def dab(layer, point, angle, length, width, strength, blade):
    """A tapered leaf or a worn stone with a recessed border and one bright edge."""
    i, j = point.astype(int)
    r = int(length * 1.4) + 1
    b, a = np.mgrid[-r:r + 1, -r:r + 1]
    ca, sa = np.cos(angle), np.sin(angle)
    u = (ca * a + sa * b) / length
    v = (ca * b - sa * a) / width
    if blade:
        radius = np.hypot(u, (v - u * u * 0.63) / np.maximum(0.3, 1 - u * 0.65))
        weight = np.clip((1.04 - radius) * 3, 0, 1) * (strength + u * 0.13)
    else:
        radius = np.hypot(u, v) + 0.09 * np.cos(4 * np.arctan2(v, u) + angle)
        weight = (strength - 0.13 * v) * np.clip((1 - radius) * 5, 0, 1)
        weight -= 0.16 * np.clip(1 - abs(radius - 1) * 4, 0, 1)
    layer[(b + j) % size, (a + i) % size] += weight


flow = field(34)
grain = field(0.9)
clumps = field(8)
grass = 0.43 + 0.07 * clumps + 0.05 * grain
path = 0.47 + 0.07 * field(3) + 0.06 * grain
for center in rng.random((1250, 2)) * size:
    direction = flow[int(center[1]), int(center[0])] * 0.5 - 0.7
    for _ in range(7):
        dab(grass, center + rng.normal(0, 5, 2), direction + rng.normal() * 0.5,
            rng.uniform(3, 10), rng.uniform(0.75, 2), rng.uniform(-0.25, 0.34), True)
    if rng.random() < 0.4:
        for _ in range(4):
            radius = 1.5 + 8 * rng.random() ** 3
            dab(path, center + rng.normal(0, 12, 2), rng.uniform(-1, 1),
                radius, radius * rng.uniform(0.45, 0.85), rng.uniform(-0.05, 0.37), False)

# Warped, periodic Voronoi borders form the fissures of larger exposed rock.
cells = cKDTree(rng.random((43, 2)) * size, boxsize=size)
uv = np.stack([x + flow * 9 + 2 * clumps, z * 2 + field(25) * 12 + field(5) * 3], axis=-1)
dist, ids = cells.query(uv % size, k=2)
gap = dist[:, :, 1] - dist[:, :, 0]
rock = 0.51 + rng.uniform(-0.1, 0.1, 43)[ids[:, :, 0]] + clumps * 0.06 + grain * 0.05
rock -= 0.33 * np.exp(-gap * 0.38)
rock += 0.11 * np.exp(-abs(gap - 6) * 0.42)
packed = np.stack([grass, path, rock], axis=-1)
out = Path(__file__).resolve().parents[1] / "assets/archipelago/ground_detail.png"
Image.fromarray(np.clip(packed * 255, 0, 255).astype(np.uint8)).save(out)
