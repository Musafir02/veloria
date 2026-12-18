"""Bake the Blade, meadow stones and Skyfall masonry with Sculta 0.4.7."""
import sys
from math import cos, pi, sin

import numpy as np

from sculta_mesh import Sculpture, loft, plate, rotate, volume
from sculpt_sites import oval, turned

GILT = "f8c967"
BRONZE = "ad7337"
SLATE = "384352"
IVORY = "ddd4b6"


def sprig(model, center, scale, yaw=0):
    """A shared branching rune on the blade, the sentinels and Skyfall banners."""
    axes = rotate(y=yaw) * scale
    strokes = [(0, -1.25, 0, 1.42)]
    for side in (-1, 1):
        for y in (-.73, -.04, .65):
            strokes.append((0, y, side * .43, y + .58))
        strokes.append((side*.43, -.15, side*.23, .22))
        strokes.append((side*.43, .54, side*.23, .91))
        strokes.extend([(0, -1.76, side * .27, -1.45), (side * .27, -1.45, 0, -1.13)])
    for x, y, u, v in strokes:
        angle = np.degrees(np.arctan2(x-u, v-y))
        midpoint = np.array(center) + axes @ [(x+u)/2, (y+v)/2, 0]
        shape = volume([.062, np.hypot(u-x, v-y)+.045, .061], .012)
        model.add("glyph", shape, GILT, 0, midpoint, axes @ rotate(z=angle))


def sword():
    model = Sculpture("buried_blade")
    # Narrow cutting edges on a thick, flat spine. The fuller sits under the guard.
    section = [(-3.65, 0), (-2.58, -.62), (2.58, -.62), (3.65, 0),
               (2.58, .62), (-2.58, .62)]
    model.add("edge", loft([(y, np.array(section)*r) for y, r in
                            [(-4, .88), (2, 1), (21, 1), (23, .91)]]), "eef2e4", .49, smooth=21)
    guard = [(-7.6, 22.2), (-6.55, 21.42), (-5.86, 22.2), (-2, 22.9),
             (0, 21.6), (2, 22.9), (5.86, 22.2), (6.55, 21.42), (7.6, 22.2),
             (6.74, 24.43), (5.98, 23.93), (1.4, 24.95), (0, 25.6),
             (-1.4, 24.95), (-5.98, 23.93), (-6.74, 24.43)]
    model.add("quillons", plate(guard, 2.15, .16), BRONZE, .46)
    for yaw in (0, 180):
        frame = rotate(y=yaw)
        model.add("steel", volume([5.13, 22.5, .12], .04), "848d91", .39,
                  frame @ [0, 11, .62], frame)
        fuller = [(-1.42, 22.4), (-1.42, 6.8), (0, 2), (1.42, 6.8), (1.42, 22.4)]
        model.add("channel", plate(fuller, .12, .035), "54504b", .15, frame @ [0, 0, .704], frame)
        sprig(model, frame @ [0, 13.74, .788], 4.61, yaw)
        for side in (-1, 1):
            model.add("fillet", volume([.105, 21.8, .11], .023), GILT, 0,
                      frame @ [side*2.25, 11, .686], frame)
            for width, depth, color in [(1.08, 1.10, GILT), (.81, 1.23, "564536")]:
                model.add("wing", volume([5.95, width, .22], .079), color, .09,
                          frame @ [side*4.06, 23.27, depth], frame @ rotate(z=-side*11))
            for j in range(3):
                model.add("stud", volume([.32, .32, .13], .045), GILT, 0,
                          frame @ [side*(3+j*1.3), 23.47-j*.25, 1.39], frame @ rotate(z=45))
        for size, depth, color in [(3.55, 1.28, GILT), (2.85, 1.54, SLATE),
                                   (1.69, 1.78, BRONZE), (1.15, 2.01, "465254")]:
            model.add("boss", volume([size, size, .45], .13), color, .05,
                      frame @ [0, 23.47, depth], frame @ rotate(z=45))
    model.add("grip", oval([(24, 1.21, 1, 0, 0), (29, .83, .81, 0, 0),
                            (33, .99, .96, 0, 0)]), "753727", .05)
    for j in range(11):
        r = 1.14 - .16*sin(j*pi/10)
        model.add("binding", turned([(r-.22, -.13), (r, -.13), (r+.07, 0),
                                     (r, .13), (r-.22, .13)], 16),
                  "b47749" if j % 3 else BRONZE, .06, (0, 25.48+j*.71, 0), rotate(z=13 if j%3 else 0))
    for y in (25.4, 32.74):
        model.add("collar", turned([(.63, -.5), (1.18, -.5), (1.39, 0), (1.18, .5), (.63, .5)]),
                  GILT, .15, (0, y, 0))
    model.add("pommel", "torus(1.86,.55,segs=20,rings=8) | rot(90,0,0)",
              "bd935d", .13, (0, 34.88, 0), smooth=24)
    for z in (-.43, .43):
        model.add("rim", "torus(1.86,.11,segs=20,rings=5) | rot(90,0,0)",
                  GILT, .06, (0, 34.88, z))
    model.add("finial", volume([.55, .55, 1.22], .08), GILT, 0, (0, 37.1, 0), rotate(z=45))
    model.ivy = [(-2.86, 21.96, 1.43, 9.8, 11, .36), (1.72, 21.91, 1.31, 6.5, 9, .32),
                 (-6.72, 23.68, 1.12, 2.42, 5, .22)]
    return model


def sentinel():
    model = Sculpture("meadow_sentinel")
    edge = [(-1.55, -.39), (-1.14, -.91), (.85, -.87), (1.38, -.59),
            (1.48, .38), (.98, .86), (-.97, .86), (-1.47, .61)]
    rings = [(h, np.array(edge)*[w, d]+[offset, 0]) for h, w, d, offset in
             [(-1.3, 1.15, 1.14, -.17), (.94, 1, 1, 0), (4.94, .93, 1, 0),
              (5.72, .83, .86, .09), (6.15, .54, .61, .38), (6.32, .24, .38, .56)]]
    model.add("slab", loft(rings), "999580", 1, smooth=24)
    sprig(model, (0, 3.0, .884), 1.24)
    model.ivy = [(-1.11, 5.57, .58, 2, 6, .18), (.53, 6.04, .55, 1.32, 4, .17)]
    return model


def standard():
    model = Sculpture("skyfall_standard")
    outline = [(-.78, .61), (0, 0), (.78, .61), (.78, 3.49), (-.78, 3.49)]
    model.add("hem", plate(outline, .08, .014), GILT, 0)
    model.add("blue", plate(outline, .12, .017), "165176", 0,
              (0, .11, 0), np.diag([.91, .97, 1]))
    for side in (-1, 1):
        sprig(model, (0, 1.65, side*.078), .64, 0 if side > 0 else 180)
    return model


def sky_gate():
    model = Sculpture("skyfall_gate")
    # Built in courses so the joints continue around both reveals of the arch.
    for side in (-1, 1):
        x = side * 2.78
        for y, w, h, color in [
                (-.31, 2.13, 1.64, "878775"), (.64, 1.91, .32, IVORY),
                (.98, 1.58, .36, "a19982"), (1.71, 1.39, 1.1, "c0b69d"),
                (2.75, 1.41, .97, "b6af99"), (3.64, 1.44, .81, "c8bda6"),
                (4.12, 1.73, .21, "897f68"), (4.39, 1.96, .37, IVORY),
                (4.73, 1.74, .32, "929075")]:
            model.add("course", volume([w, h, w*1.1], min(.087, h*.26)), color, .86, (x,y,0))
        for face in (-1, 1):
            for offset in (-.57, .57):
                model.add("flute", volume([.18, 2.94, .22], .047), IVORY, .65, (x+offset, 2.61, face*.74))
            pennant = [(-.47, 1.11), (0, .58), (.47, 1.11), (.47, 3.65), (-.47, 3.65)]
            model.add("trim", plate(pennant, .08, .014), GILT, 0, (x, .33, face*.88))
            model.add("silk", plate(pennant, .08, .014), "155273", 0, (x, .42, face*.923),
                      np.diag([.87,.96,1]))
            sprig(model, (x, 2.68, face*.98), .55, 0 if face > 0 else 180)
            model.add("rod", volume([1.29, .12, .14], .03), BRONZE, .2, (x, 4, face*.99))
    count = 13
    for i in range(count):
        a = (i+.5)*pi/count
        for r, outer, thickness, tint in [
                (2.12, 3.48, 1.55, ["b8b29f", "aca48f", "c8c0a9"][i%3]),
                (2.17, 2.38, 1.71, IVORY), (3.28, 3.53, 1.69, "97957e")]:
            if i == count//2:
                if r != 2.12:
                    continue
                r, outer, thickness, tint = 1.94, 3.81, 1.97, IVORY
            half = pi/(2*count)-.002
            profile = [(d*cos(t), d*sin(t)) for d,t in
                       [(r,a-half),(outer,a-half),(outer,a+half),(r,a+half)]]
            model.add("voussoir", plate(profile, thickness, .039), tint, .92, (0,4.88,0))
    model.ivy = [(-3.36, 5.46, 1.02, 2.25, 7, .21), (-2.46, 7.12, 1.63, 2.6, 10, .19),
                 (-1.36, 8.01, 1.06, 1.48, 6, .22), (2.17, 5.94, .81, 1.86, 6, .16)]
    return model


if __name__ == "__main__":
    for make in (sword, sentinel, sky_gate, standard):
        make().bake(sys.argv[1])
