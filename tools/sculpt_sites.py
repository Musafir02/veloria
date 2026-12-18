"""Generate Veloria's two stone landmarks with Sculta 0.4.7.

Run python3 tools/sculpt_sites.py /path/to/sculta [monarch|hollow|roots|stone].
The editable Sculta-Pipe programs and unbatched GLBs go to build/sculpt/.
Design coordinates here use Godot metres, +Z toward the viewer.
"""
from math import pi, sin, cos, exp, sqrt
import sys

import numpy as np
from scipy.interpolate import PchipInterpolator

from sculta_mesh import Sculpture, rotate, loft, plate, points, volume

STONE, SLATE, GOLD, DARK = 'a7a696', '747e7c', 'd3ac61', '343f43'
TAU = 2 * pi


def oval(rows, sides=16, sub=1, power=1):
    """Each profile gives height, radii, then center offset."""
    def shape(t):
        return np.sign(t) * abs(t) ** power
    return loft([(y, [(x + w * shape(sin(t)), z + r * shape(cos(t)))
                      for t in np.arange(sides) * TAU / sides]) for y, w, r, x, z in rows], sub)


def sweep(path, radius, sides=7, taper=.65):
    cross = points((radius * cos(a), radius * sin(a)) for a in np.arange(sides) * TAU / sides)
    rail = points((x, -z, y) for x, y, z in path)
    return f'sweep({cross},{rail},scale_end={taper})'


def turned(profile, sides=32):
    return f'revolve({points(profile)},segs={sides})'


def head(model):
    axes = rotate(11, 7, -25)
    origin = np.array([9.5, 9.15, -1.7])

    def carve(label, solid, color, moss, center=(0, 0, 0), rot=np.eye(3), smooth=59):
        model.add(label, solid, color, moss, origin + axes @ center, axes @ rot, smooth)

    # Sectioned jaw, temples and cranium. The bridge, sockets and lips are
    # relief in the same skin as the cheeks, so there are no intersecting seams.
    profile = np.array([[-5.5, .62, 1.35, 1.53], [-5.23, 1.76, 2.5, 1.12],
        [-4.6, 2.79, 3.24, .73], [-3.4, 3.55, 3.91, .21], [-1.55, 4.12, 4.23, 0],
        [-.35, 4.46, 4.41, -.06], [1.36, 4.48, 4.46, -.02], [3.35, 4.26, 4.17, 0],
        [4.7, 3.6, 3.65, 0], [5.68, 2.08, 2.45, -.21], [6, .6, .74, -.47]])
    skull = PchipInterpolator(profile[:, 0], profile[:, 1:])

    def relief(x, y):
        u = abs(x)
        def hill(a, b, w, h):
            return exp(-((u - a) / w) ** 2 - ((y - b) / h) ** 2)
        lid = .35 + .14 * (u - 1.74) ** 2
        line = -2.61 - .16 * (u - .55) ** 2 + .09 * exp(-(u / .29) ** 2)
        return (.43 * hill(2.34, -.78, 1.25, .87) - .59 * hill(1.68, .62, 1.24, .88)
                + .62 * hill(1.66, 1.55 + .35 * sin(u - .62), 1.48, .35)
                + .35 * hill(1.71, .65, .91, .47) - .19 * hill(1.71, lid, .86, .11)
                + .95 * hill(0, .02, .56, 1.72) + 1.32 * hill(0, -1.05, .78, .57)
                + .67 * hill(.76, -1.21, .32, .35) - .44 * hill(.49, -1.46, .19, .14)
                + .25 * hill(0, -2.36, 1.73, .86) + .29 * hill(.35, line + .19, .92, .17)
                - .16 * hill(.44, line, .89, .09) + .32 * hill(0, line - .24, 1.08, .19)
                + .31 * hill(0, -4.28, 1.41, .61))

    def skin(x, y):
        w, r, dz = skull(y)
        return dz + r * sqrt(max(0, 1 - (x / w) ** 2)) + relief(x, y)

    angles = np.r_[np.linspace(-1.1, 1.1, 59), np.linspace(1.23, TAU - 1.23, 17)]
    sections = []
    for y in np.r_[[-5.5, -5.22, -4.91, -4.45, -3.92], np.linspace(-3.57, 2.4, 50),
                   [2.87, 3.42, 3.98, 4.72, 5.42, 5.85, 6]]:
        w, r, dz = skull(y)
        ring = [(w * sin(a), dz + r * cos(a) + (relief(w * sin(a), y) if cos(a) > .26 else 0))
                for a in angles]
        sections.append((y, ring))
    carve('effigy', loft(sections), 'b6b4a6', .56, smooth=78)
    for side in [-1, 1]:
        for name, tone, width, offset in [('lash', DARK, .091, 0), ('eyelid', 'b1ae99', .13, .17)]:
            path = []
            for x in np.linspace(.74, 2.84, 17):
                y = .35 + .14 * (x - 1.74)**2 + offset
                path.append((side*x, y, skin(x, y) + (.08 if not offset else .01)))
            carve(name, sweep(path, width), tone, .08)
        carve('nostril', 'sphere(.21,segs=12,rings=6) | scale(1.35,1,.58)', DARK, 0,
              (side * .58, -1.45, skin(.58, -1.45) + .06), rotate(18, side*9, side*15))
        carve('ear', oval([(-1.62,.41,.45,0,0), (-1,.81,.68,0,0), (.5,1.04,.81,0,0),
                           (1.35,.76,.51,0,0), (1.51,.45,.29,0,0)], 10),
              STONE, .81, (side * 4.39, -.25, -.07), rotate(8, side*22, -side*9))
        carve('earRing', 'torus(.58,.105,segs=18,rings=6) | rot(90,0,0)', GOLD, .21,
              (side * 4.47, -1.78, .42))
        # Locks turn down behind the ears into the broken stone of the neck.
        for j in range(4):
            t = 1.35 + j * .37
            path = [(side * (4.22 + .63 * sin(q*pi)) * sin(t+.18*q),
                    3.11-7.8*q, 4.5*cos(t+.27*q)-.39*q) for q in np.linspace(0,1,9)]
            carve('locks', sweep(path,.64,9,.65), '707770', .9)
    path = []
    for x in np.linspace(-1.43, 1.43, 23):
        y = -2.61 - .16 * (abs(x)-.55)**2 + .09 * exp(-(x/.29)**2)
        path.append((x, y, skin(x, y)+.098))
    carve('lips', sweep(path,.087,7,.9), '434740', .06)

    # Diadem with stepped gilt arrises, pointed crenels and inset lozenges.
    carve('diadem', turned([(3.84,2.77),(4.58,2.77),(4.72,2.92),(4.92,4.66),
                            (4.79,4.82),(3.87,4.82)]), SLATE, .72)
    for y,r in [(2.76,4.72),(4.42,4.94)]:
        carve('fillet', turned([(r-.33,-.16),(r,-.16),(r+.14,-.05),(r+.14,.12),
                                 (r-.02,.21),(r-.32,.21)]), GOLD, .23, (0,y,0))
    point = plate([(-1.51,-.44),(1.51,-.44),(1.42,.25),(.55,1.32),(.07,2.49),(-.54,1.21),(-1.46,.29)], .72,.095)
    jewel = plate([(0,-.84),(.64,0),(0,.84),(-.64,0)],.31,.065)
    for j in range(9):
        rot = rotate(-12, 40*j, 0)
        base = rotate(y=40*j) @ [0,4.64,4.62]
        carve('point',point,'898d7b',.68,base,rot)
        for r, depth, color in [(1.16,.48,GOLD),(.81,.64,DARK),(.51,.78,'cbb36b')]:
            carve('diamond',jewel,color,.11,base+rot@[0,-.54,depth],rot @ np.diag([r,r,.74]))


def monarch():
    m = Sculpture('fallen_monarch')
    head(m)
    m.add('torso', oval([(-6,13.2,5.8,0,0),(-2,13.8,6.5,0,0),(2.7,12.8,6.2,0,0),
          (5.85,10.1,5.8,1,0),(6.96,6.4,4.4,2,0),(7.2,4,3,3,0)],18),SLATE,1,(-5,1,-3),rotate(z=15))
    m.add('collar',oval([(-5.6,5,4,0,0),(-3,6.1,4.8,0,0),(1.7,4.85,4.6,0,0),
          (4,4.4,3.95,0,0)],18),'797d74',1,(4.85,4.1,-2.58),rotate(z=-26))
    m.add('pauldron',oval([(-6,5.6,5.6,0,0),(-2,7,5.6,0,0),(1.6,6.86,5.35,0,0),
          (4.6,5.2,4.94,0,0),(6.4,3.6,2.15,.2,0),(6.5,2.7,1,.35,0)],16,1,.79),
          '888f86',1,(-6.9,2.72,0),rotate(0,-12,-28))
    # Overlapping pointed mantle plates. The gilded edge wraps down along the sash.
    outline = [(-5.8,-2.6),(-6.05,.43),(-3.51,1.83),(-.44,4.13),(.06,4.35),
               (2.32,2.87),(4.13,.83),(4.85,-2.66),(1.9,-1.97),(-1.85,-2.26)]
    tilt = rotate(11, -16, -6)
    for j, (size, depth, tint) in enumerate([(1.08,0,'62695f'), (1,.57,'b9a06d'), (.91,1,'747f74')]):
        m.add('mantle',plate(outline,1.68,.14),tint,.88,[-2.9,5.99,2.43+depth],
              tilt @ np.diag([size,size,1]))
    rim = [(-5.6,.29),(-3.53,1.48),(-1.67,2.72),(-.34,3.76),(.07,3.95),(2.06,2.58),
           (3.78,.51),(4.47,-2.27)]
    m.add('edging', sweep([(x,y,0) for x,y in rim], .14,8,.95), GOLD, .54,
          [-2.9,5.99,3.43]+tilt@[0,0,.86],tilt)
    for k in range(3):
        m.add('gorget',sweep([(1.2,8.5,1.52),(2.4,7.91,2.06),(3.81,7.38,2.19),
              (5.17,6.9,2.03),(6.23,6.04,1.61)],.24,9,.96),
              ['ae955c','606c65','9c936f'][k],.81,(0,-.42*k,.12*k))
    # Arching plates follow the shoulder into a fluted vambrace.
    arm = rotate(102, 23, -3)
    m.add('vambrace',oval([(-1,4.85,4.86,0,0),(1.8,4.6,4.41,0,0),(5.4,3.64,3.41,0,0),
          (9.36,3.26,2.51,0,0),(11.28,3.22,2.12,0,0)],16,1,.84),
          '888e82',1,(-6.6,3.5,2),arm)
    for y,r,w in [(1.1,4.75,.38),(2,4.58,.19),(8.37,3.51,.33),(9.28,3.49,.14)]:
        m.add('cuff',turned([(r-.46,-w),(r,-w),(r+.14,0),(r,w),(r-.46,w)],24),
              'b49b68',.6,arm@[0,y,0]+[-6.6,3.5,2],arm@np.diag([1,1,.87]))
    m.add('palm',oval([(-3,3.23,1.93,0,0),(-1.5,4,1.86,0,0),(.84,4.05,1.77,0,0),
          (2.91,3.79,1.52,0,0),(3.24,3.5,1.07,0,0)],18,1,.76),
          STONE,1,(-1.57,1.11,13.4),rotate(98,12,4))
    for i in range(4):
        x = -4.2 + 1.86*i
        length = [4.38,5.06,4.68,3.81][i]
        joints = [np.array([x + (.54+.21*i)*q, y+.065*x, 15.03+length*q])
                  for q,y in [(0,1.65),(.40,1.28),(.78,.46),(1,-.68)]]
        for k,(a,b) in enumerate(zip(joints,joints[1:])):
            width = (.95 - .044*i)*[1,.82,.69][k]
            axis = (b-a)/np.linalg.norm(b-a)
            right = np.cross([0,1,0],axis)
            right /= np.linalg.norm(right)
            frame = np.stack([right, axis, np.cross(right,axis)],axis=1)
            m.add('finger', oval([(-.61,.6,.57,0,0),(-.49,1,.86,0,0),(-.27,1,.84,0,0),
                (.32,.88,.76,0,0),(.49,.87,.71,0,0),(.56,.62,.55,0,0)],10,1,.74),
                'a8aa9d',.86,(a+b)/2,frame@np.diag([width,np.linalg.norm(b-a),width]))
    m.add('thumb',sweep([(1,1,12),(2,1,12.2),(3.33,.75,12.99),(4.23,.31,13.84),
                        (4.67,-.13,14.67)],1.28,12,.62),STONE,.89)
    # Left edge, start height, spread, drop, strand count and leaf size in metres.
    m.ivy = [(-4.46, 9.81, 2.19, 3.8, 15, .32), (-1.16, 8.21, 1.62, 2.64, 7, .24),
             (-8.52, 7.0, 2.13, 3.25, 10, .28), (-6.3, 4.82, 1.62, 2.67, 9, .25),
             (4.49, 11.61, 1.65, 4.02, 9, .27), (-3.05, 2.96, 1.37, 1.18, 6, .19)]
    return m


def rock(seed):
    # Split stone along two principal bedding planes. Preserve individual fracture
    # lines through successive sections, but shear the stone as it rises.
    rng = np.random.default_rng(seed)
    outline = [(-.92,-.66),(-.39,-.96),(.51,-.9),(.96,-.42),(.89,.47),
               (.52,.91),(-.14,1),(-.67,.79),(-.97,.37),(-.99,-.29)]
    offset = rng.uniform(-.13,.13,(len(outline),2))
    lean = rng.uniform(-.29, .29,2)
    rings = []
    for y, r in [(-1,.56),(-.83,.85),(-.59,.98),(.18,1),(.63,.91),(.91,.76),(1,.56)]:
        section = (outline + offset) * r + lean * y + rng.uniform(-.072,.072,(len(outline),2))
        rings.append((y, section))
    return loft(rings)


def stone():
    m = Sculpture('weathered_rock')
    m.add('erratic', rock(461), 'aaa798', 1, smooth=37)
    return m


def pillar(m, side):
    origin = np.array([5.78 * side, -5.26, 12.44 + .41*side])
    axes = rotate(0, -side*7, -side*1.4)
    def add(name, shape, color, moss, y, z=0, scale=1):
        m.add(name, shape, color, moss, origin + axes @ [0, y, z], axes @ np.diag([scale,scale,1]),48)

    # Actual sunk relief: cut into the front of the shaft before fitting the brass.
    eye = [(0,-.69),(.54,0),(0,.69),(-.54,0)]
    stem = [(-.09,-1.52),(.09,-1.52),(.09,-.75),(.48,-.37),(.48,-.12),
            (.09,-.49),(.09,-.21),(-.09,-.21),(-.09,-.49),(-.48,-.12),(-.48,-.37),(-.09,-.75)]
    shaft = volume([1.66,3.74,1.54],.13)
    for outline, dy in [(eye,.68),(stem, -.02)]:
        cut = points((x, y+dy) for x,y in outline)
        shaft += f' | cut(extrude2d({cut},.62,.95) | rot(90,0,0))'
    add('stele',shaft,'b5ad97',.64,2.61)
    for y, width, h, color in [(.37,2.18,.93,SLATE),(.88,1.97,.25,STONE),
            (1.08,1.76,.15,'817e66'),(4.40,1.93,.23,'948976'),(4.65,1.86,.27,SLATE),
            (4.94,2.23,.43,'b2ae91'),(5.16,2.02,.15,'86896a')]:
        add('course',volume([width,h,width*.89],min(.12,h*.3)),color,.97,y)
    add('recess',plate(eye,.07,.01),DARK,0,3.29,.64,.985)
    add('frame',plate(eye,.15,.024),GOLD,.09,3.29,.706,.82)
    add('well',plate(eye,.09,.018),'475758',.05,3.29,.759,.59)
    add('iris',plate(eye,.12,.02),'9ec2ad',.1,3.29,.786,.37)
    add('trunk',plate(stem,.11,.019),GOLD,0,2.59,.69,.92)


def hollow():
    m = Sculpture('crystal_portal')
    blocks = [rock(j + 1234) for j in range(7)]

    def slab(center, radii, rotation, color, seed, moss=1):
        m.add('stratum', blocks[seed % len(blocks)], color, moss, center,
              rotate(*rotation) @ np.diag(radii), 31)

    # An inclined bedrock vault spans the original tunnel. Large slanted planes
    # are split by smaller, differently weathered ledges instead of radial rubble.
    slab((-2.8,3.64,6.4),(6.23,3.13,5.91),(-9,-4,13),'848781',0)
    slab((4,3.25,6.52),(5.12,3.05,5.47),(-8,11,-21),'757d77',1)
    slab((-.3,8.94,1.6),(8.6,6.86,6.5),(-10,9,12),'868981',2)
    slab((4.5,10.71,3.29),(4.23,8.2,6.07),(-13,-10,-18),'7f8179',4)
    slab((-3.51,9.3,6.4),(3.97,7.06,3.94),(-14,8,-23),'aaa38f',1)
    slab((-4.64,3.25,10.22),(3.17,1.53,3.41),(2,-21,21),'7b8072',2)
    slab((-1.25,2.36,10.5),(4.93,1.57,2.16),(-8,-4,9),'a9a696',3)
    slab((3.22,1.95,10.15),(2.94,1.73,2.19),(-6,7,-31),'918d84',5)
    slab((1.43,4.41,10),(3.04,1.32,2.68),(-11,8,9),'878a83',4)
    for side in [-1,1]:
        s = int(side > 0)
        pillar(m,side)
        slab((side*6.52,-1.73,8.61),(2.51,4.92,4.31),(7,-8*side,side*18),'727974',3+s)
        slab((side*8.92,-1.17,7.12),(3.32,6.46,4.13),(6,9,side*14),'8e9184',5+s)
        slab((side*10.21,-2.41,11.04),(3.67,3.65,2.94),(17,8,side*9),'959483',2+s)
        slab((side*7.06,4.62,3.97),(3.74,5.75,5.02),(15,9,side*11),'91938a',1+s)
        slab((side*6.07,1.62,10.25),(2.51,1.91,2.66),(10,6,side*22),'818982',5-s)
        slab((side*8.03,-2.47,12.17),(1.52,3.7,2.01),(8,-17,side*13),'929583',6-s)
        for j in range(5):
            z = 5.8 - j*4.7
            slab((side*(6.22+j*.41), 1.42+j*1.81, z), (2.83,5.75,4.1),
                 (11,j*21,-side*11),'797e77',j+s)
        for j,(x,y,z,r) in enumerate([(7.55,-4.02,14.36,1.53),(6.72,-4.91,15.74,1.1),
                (9,-3.44,13.64,2.01),(5.15,-5.11,14.53,.87),(8.82,-5.31,16.52,1.13),
                (9.52,-5.42,17.37,.7),(7.31,-5.74,18.31,.5)]):
            slab((side*x,y,z),(1.34*r,.94*r,r),(8,17*j,-side*21),'9a9a89',j+s)
    # Small tapering calcite spurs appear at different depths in the soffit.
    for j in range(13):
        x,z = 3.95*sin(2.4*j), 9.53-1.41*j
        y = -.51+(9.53-z)*.37-abs(x)*.22
        length = .91 + .86*(.5+.5*sin(j*3.71))
        m.add('calcite',oval([(-1,.033,.044,.15,.03),(-.4,.24,.24,.1,.07),
              (.09,.38,.42,.06,0),(1.76,.75,.7,0,0)],7,0), '5e706e',.05,
              (x,y,z),np.diag([1,length,1]))
    m.ivy = [(-5.01, 3.38, 2.47, 4.26, 12, .30), (-2.65, 3.74, 1.9, 3.51, 7, .27),
             (-1.24, 3.22, .72, 4.15, 2, .25), (3.73, 3.35, 2.18, 3.86, 10, .27),
             (5.91, .24, 1.35, 3.49, 7, .23), (-6.67, .23, .81, 2.8, 4, .23),
             (7.89, 5.2, 2.48, 2.94, 9, .32), (-10.29, 2.67, 2.88, 2.9, 10, .24)]
    return m


def roots():
    m = Sculpture('forest_roots')
    # One metre master. Radial buttresses clasp the trunk before forking and
    # disappearing below the tangent plane of the hillside.
    for i in range(6):
        frame = rotate(y=60*i + 11*sin(8*i)) @ np.diag([1+.2*cos(i*4.8), 1, 1])
        bend = .052 * sin(i*2.1)
        path = [(-.008,.143,0),(.027,.094,.008),(.049,.056,.013),
                (.116,.046,bend*.37),(.15,.027,bend*.81),
                (.21,.015,bend),(.262,.002,bend-.012),(.32,-.036,bend-.024)]
        # Anchor the crest inside the bole, then flatten and taper along the ground.
        radii = [(.011,.016),(.031,.033),(.045,.041),(.04,.031),
                 (.032,.026),(.022,.019),(.016,.012),(.008,.006)]
        section = [(-x, [(y+h*sin(a), z+w*cos(a)) for a in np.arange(7)*TAU/7])
                   for (x,y,z),(h,w) in zip(path, radii)]
        # Local loft Y follows the radial direction after this quarter-turn.
        m.add('buttress', loft(section[::-1]), '875d44' if i%2 else '7a5441', .47,
              axes=frame@rotate(z=90))
        if i % 2:
            branch = [path[4],(.174,.02,bend+.042),(.197,.018,bend+.084),
                      (.216,.005,bend+.125),(.26,-.042,bend+.18)]
            m.add('fork',sweep(branch,.016,6,.22),'6f4b32',.46,axes=frame)
    return m


if __name__ == '__main__':
    for name, make in [('monarch',monarch),('hollow',hollow),('roots',roots),('stone',stone)]:
        if len(sys.argv) < 3 or name in sys.argv[2:]:
            make().bake(sys.argv[1])
