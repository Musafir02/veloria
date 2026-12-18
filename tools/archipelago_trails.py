"""Bake traversable trail centerlines into an aligned terrain mask.

Run from the project root: python3 tools/archipelago_trails.py
Requires the imported Veloria manifest, RAW elevation, and unnormalized biome IDs.
"""
from array import array
from heapq import heappop, heappush
from itertools import pairwise
from math import ceil, floor, hypot
from pathlib import Path
import json
import sys
import zlib

DATA = Path("assets/archipelago")
WIDTH = 2049
SPACING = 4000 / 2048
STRIDE = 4
GRID = (WIDTH - 1) // STRIDE + 1
GRID_SPACING = SPACING * STRIDE
MAX_SLOPE = 0.58
DIAGONAL = 2**0.5
DIRECTIONS = [
    (-1, 0, 1), (1, 0, 1), (0, -1, 1), (0, 1, 1),
    (-1, -1, DIAGONAL), (1, -1, DIAGONAL), (-1, 1, DIAGONAL), (1, 1, DIAGONAL),
]

manifest = json.loads((DATA / "manifest.json").read_text())
heights = array("H", (DATA / "height.r16").read_bytes())
if sys.byteorder != "little":
    heights.byteswap()
biomes = (DATA / "biomes.bin").read_bytes()

def source_index(x, z):
    return (z * WIDTH + x) * STRIDE

def height_at(index):
    return heights[index] * (740 / 65535) - 60

def walkable(cell, lake=False):
    x, z = cell
    index = source_index(x, z)
    return biomes[index] >= 2 and height_at(index) > (27.6 if lake else 1.0)

def approach(location):
    x, z = (round(value / GRID_SPACING) for value in location)
    for radius in range(6):
        candidates = [
            (x + dx, z + dz)
            for dz in range(-radius, radius + 1)
            for dx in range(-radius, radius + 1)
            if max(abs(dx), abs(dz)) == radius
            and 0 <= x + dx < GRID and 0 <= z + dz < GRID
            and walkable((x + dx, z + dz))
        ]
        if candidates:
            return min(candidates, key=lambda p: hypot(p[0] - x, p[1] - z))
    return None

def trail(start, goal):
    if start is None or goal is None:
        return []
    frontier = [(0, 0, start)]
    costs = {start: 0}
    previous = {}
    while frontier:
        _, cost, cell = heappop(frontier)
        if cell == goal:
            path = [goal]
            while path[-1] != start:
                path.append(previous[path[-1]])
            return [
                (x * GRID_SPACING, z * GRID_SPACING) for x, z in reversed(path)
            ]
        if cost != costs[cell]:
            continue
        x, z = cell
        source = height_at(source_index(x, z))
        for dx, dz, length in DIRECTIONS:
            neighbor = x + dx, z + dz
            nx, nz = neighbor
            if not (0 <= nx < GRID and 0 <= nz < GRID):
                continue
            if not walkable(neighbor, lake=607 < nx * GRID_SPACING < 1073 and 1720 < nz * GRID_SPACING < 2110):
                continue
            rise = abs(height_at(source_index(nx, nz)) - source)
            slope = rise / (GRID_SPACING * length)
            if slope > MAX_SLOPE:
                continue
            updated = cost + length * (1 + 6 * slope**2)
            if updated >= costs.get(neighbor, float("inf")):
                continue
            costs[neighbor] = updated
            previous[neighbor] = cell
            heuristic = hypot(nx - goal[0], nz - goal[1])
            heappush(frontier, (updated + heuristic, updated, neighbor))
    return []

def paint_route(mask, route):
    for (ax, az), (bx, bz) in pairwise(route):
        length = hypot(bx - ax, bz - az)
        if length == 0:
            continue
        for z in range(max(0, floor((min(az, bz) - 4) / SPACING)), min(WIDTH, ceil((max(az, bz) + 4) / SPACING))):
            for x in range(max(0, floor((min(ax, bx) - 4) / SPACING)), min(WIDTH, ceil((max(ax, bx) + 4) / SPACING))):
                px, pz = x * SPACING, z * SPACING
                t = max(0.0, min(1.0, ((px - ax) * (bx - ax) + (pz - az) * (bz - az)) / length**2))
                distance = hypot(px - ax - t * (bx - ax), pz - az - t * (bz - az))
                normalized = max(0.0, 1.0 - max(0.0, distance - 0.8) / 2.6)
                index = z * WIDTH + x
                mask[index] = max(mask[index], round(255 * normalized))

def smooth(route):
    """Cut short corners while keeping the route in its navigable grid corridor."""
    if len(route) < 3:
        return route
    result = [route[0]]
    for a, b in pairwise(route):
        result += [
            (0.82 * a[0] + 0.18 * b[0], 0.82 * a[1] + 0.18 * b[1]),
            (0.18 * a[0] + 0.82 * b[0], 0.18 * a[1] + 0.82 * b[1]),
        ]
    return result + [route[-1]]

def main():
    assert len(heights) == len(biomes) == WIDTH * WIDTH
    points = {site["id"]: (site["x_m"], site["z_m"]) for site in manifest["landmarks"]}
    mask = bytearray(WIDTH * WIDTH)
    authored_approaches = (
        [(957, 540), (970, 535), (980, 535), (985, 534), (990, 529),
         (994, 527), (1007, 527), (1020, 533), (1039, 543)],
        [(2758, 1878), (2759, 1863), (2766, 1850), (2764, 1841), (2767, 1835),
         (2773, 1830), (2771.48, 1817), (2773.44, 1812.5)],
        [(1036, 1396), (1037, 1408), (1040, 1416), (1044, 1425), (1046, 1435)],
        [(1034, 1489), (1034, 1476), (1039, 1459), (1039, 1447)],
        [(575, 1120), (577, 1109), (578, 1100), (580, 1091), (579, 1084), (579, 1077), (579, 1071)],
        [(2128, 2504), (2125, 2489), (2119, 2482), (2119, 2478)],
    )
    for route in authored_approaches:
        paint_route(mask, smooth(route))
    edges = sorted({tuple(sorted(pair)) for route in manifest["suggested_landmark_routes"] for pair in pairwise(route)})
    for start, end in edges:
        path = trail(approach(points[start]), approach(points[end]))
        print(start, end, f"{len(path)} points" if path else "separated by water or steep terrain")
        if not path:
            continue
        # The southern routes share one winding path across the sword meadow.
        if (start, end) == ("M", "O"):
            path = [(2759, 1863)] + [point for point in path if point[1] >= 1867]
        elif (start, end) == ("M", "P"):
            path = [(2758, 1878), (2763, 1885), (2776, 1890)] + [point for point in path if point[1] >= 1897]
        paint_route(mask, smooth(path))
    (DATA / "trails.bin").write_bytes(zlib.compress(mask, level=9))

if __name__ == "__main__":
    main()
