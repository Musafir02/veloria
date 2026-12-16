from math import sin, cos, sqrt
from pathlib import Path
import subprocess
import sys

root = Path(__file__).resolve().parents[1]
build = root / "build"
build.mkdir(exist_ok=True)
source = root / "tools" / "meadow.sculta"
raw = build / "meadow-solid.obj"
lines = []
for i in range(12):
    a = i * 2.399963
    r = 0.248 * sqrt((i + 0.5) / 12)
    height = 0.57 + 0.125 * sin(i * 4.1) + 0.093 * cos(i * 1.74)
    reach = 0.105 + 0.077 * cos(i * 1.74)
    width = 0.041 + 0.012 * sin(i * 3.75)
    rows = []
    for t in (0, 0.48, 0.78, 1):
        radius = r + reach * t * t
        twist = a + 0.48 * sin(i * 2.3) + 0.55 * t
        x = radius * cos(a) + 0.077 * t * t
        y = radius * sin(a) + 0.031 * t
        z = height * t - 0.053 * (1 - t)
        w = width * (1 - 0.97 * t ** 1.54)
        pair = [(x - side*w*sin(twist),y + side*w*cos(twist),z) for side in (-1,1)]
        rows.append("[" + ",".join("(%f,%f,%f)" % point for point in pair) + "]")
    lines.append(f"blade{i:02} = sheet([{','.join(rows)}],t=0.001)")
source.write_text("\n".join(lines) + "\n")
subprocess.run([sys.argv[1],"eval","--scene","-o",raw,"--render",build/"tuft.png","--view","iso",source],check=True)
parts = {}
for line in raw.read_text().splitlines():
    if line.startswith("o "):
        points = parts[line[2:]] = []
    elif line.startswith("v "):
        points.append(tuple(map(float,line.split()[1:])))
if len(parts) != 12 or any(len(p) != 16 for p in parts.values()):
    raise ValueError("Unexpected Sculta sheet layout")
for detail in ("tuft","tuft_far"):
    obj = ["o " + detail]
    start = 1
    for i, name in enumerate(sorted(parts)):
        p = parts[name]
        mid = [tuple((x+y)*0.5 for x,y in zip(a,b)) for a,b in zip(p[::2],p[1::2])]
        tip = tuple((x+y)*0.5 for x,y in zip(*mid[6:8]))
        curved = detail == "tuft" and i % 3 != 1
        strip = mid[:4 if curved else 2] + [tip]
        for j,(x,y,z) in enumerate(strip):
            u = 0.12 + 0.32 * ((i * 7) % 12) / 11
            t = 1 if j == len(strip)-1 else 0.48 if j > 1 else 0
            obj += [f"v {x:.6f} {z:.6f} {-y:.6f}",f"vt {u:.6f} {1-t:.6f}"]
        for j in range(len(strip)-2):
            a = start + j
            tri = (a,a+1,a+2) if j % 2 == 0 else (a+1,a,a+2)
            obj.append("f " + " ".join(f"{k}/{k}" for k in tri))
        start += len(strip)
    (root / "assets" / "meadow" / (detail+".obj")).write_text("\n".join(obj)+"\n")
