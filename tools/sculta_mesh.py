"""Offline bridge for Sculta 0.4.7. Merge its GLB parts into one Godot surface per asset."""
from pathlib import Path
import json
import struct
import subprocess

import numpy as np
from scipy.spatial import cKDTree
from scipy.spatial.transform import Rotation

ROOT = Path(__file__).resolve().parents[1]
STAGE = ROOT / 'build' / 'sculpt'
ASSETS = ROOT / 'assets' / 'archipelago'


def rotate(x=0, y=0, z=0):
    return Rotation.from_euler('xyz', [x, y, z], degrees=True).as_matrix()


def points(items):
    return '[' + ','.join('(' + ','.join(f'{v:.6f}' for v in p) + ')' for p in items) + ']'


def loft(rings, subdivide=0):
    """Cross sections are supplied as (height, [(right, forward), ...])."""
    rows = [f'({y:.6f},{points((x, -z) for x, z in ring)})' for y, ring in rings]
    return 'loft([' + ','.join(rows) + '])' + (f' | subsurf(levels={subdivide})' if subdivide else '')


def plate(outline, depth, bevel):
    solid = f'extrude2d({points(outline)}, {-depth * .5}, {depth * .5})'
    return solid + f' | bevel(all,{bevel},segs=2) | rot(90,0,0)'


def volume(size, bevel):
    x, y, z = size
    return f'box({x},{z},{y}) | bevel(all,{bevel},segs=2)'


def drape_ivy(pos, norm, color, idx, banks):
    """Drape paired, folded leaves over the actual +Z surface, in asset space.
    Use the high-water mark of each strand to let it hang free under a ledge.
    """
    rng = np.random.default_rng(835)
    triangles = pos[idx.reshape(-1, 3)]
    lower = triangles.min(axis=1)
    upper = triangles.max(axis=1)
    vertices, normals, tints, indices = [], [], [], []
    green = np.array([.359, .526, .138])
    stem = np.array([.29, .36, .1])

    def leaf_patch(ring, faces, tone):
        start = len(pos) + len(vertices)
        vertices.extend(ring)
        tints.extend([(*tone, 0)] * len(ring))
        shading = np.zeros((len(ring), 3))
        for a,b,c in faces:
            indices.extend((start+a, start+b, start+c))
            normal = np.cross(ring[b]-ring[a], ring[c]-ring[a])
            shading[[a,b,c]] += normal * np.sign(normal[2])
        shading /= np.maximum(np.linalg.norm(shading, axis=1, keepdims=True), 1e-8)
        normals.extend(shading * .79 + [0, .28, .12])

    for x0, y0, width, drop, count, size in banks:
        # Clip the triangle search to one patch before sampling each stem.
        active = ((lower[:, 0] < x0 + width + .5) & (upper[:, 0] > x0 - .5) &
                  (lower[:, 1] < y0 + .5) & (upper[:, 1] > y0 - drop * 1.5 - .5))
        a, b, c = triangles[active].transpose(1, 0, 2)
        u, v = b-a, c-a
        det = u[:, 0]*v[:, 1] - u[:, 1]*v[:, 0]
        det[np.abs(det) < 1e-9] = np.nan
        for j in range(count):
            x = x0 + width * (j + rng.uniform(.1,.9)) / count
            y = y0 + rng.uniform(-.25,.25)
            length = drop * rng.uniform(.53,1.25)
            z = None
            previous = None
            tint = green * rng.uniform(.69,1.24) * [rng.uniform(.81,1.08),1,1]
            for k in range(int(length/(size*.58))):
                px = x + size*.52*np.sin(.51*k+j)
                py = y - k*size*.58
                r = ((px-a[:,0])*v[:,1] - (py-a[:,1])*v[:,0]) / det
                s = (u[:,0]*(py-a[:,1]) - u[:,1]*(px-a[:,0])) / det
                mask = (r >= 0) & (s >= 0) & (r + s <= 1)
                if mask.any():
                    surface = (a[:,2] + u[:,2]*r + v[:,2]*s)[mask].max()
                    if z is not None and surface > z + size * 3:
                        break  # A separate foreground surface crossed the strand.
                    z = surface if z is None else max(z-.03, surface)
                if z is None:
                    continue
                origin = np.array([px, py, z + .063 + .023*np.sin(j+k*.4)])
                if previous is not None:
                    edge = np.array([size*.053,0.,0.])
                    leaf_patch([previous-edge, origin-edge, previous+edge, origin+edge],
                               [(0,1,2),(1,3,2)], stem)
                previous = origin
                scale = size * rng.uniform(.68,1.13)
                sign = -1 if k % 2 == 0 else 1
                along = np.array([sign*rng.uniform(.13,.93),-.96,rng.uniform(.2,.79)]) * scale
                across = np.array([.37,sign*.24,rng.uniform(-.34,.34)]) * scale
                ridge = origin + along*.39 + [0,0,scale*.23]
                # Heart-shaped lobes and a raised midrib catch the light separately.
                leaf_patch([origin, origin+along*.03-across*.69, origin+along*.35-across,
                            ridge, origin+along*.03+across*.69, origin+along*.35+across, origin+along],
                           [(0,1,3),(1,2,3),(3,2,6),(0,3,4),(3,5,4),(3,6,5)],
                           tint * rng.uniform(.80,1.16))

    return tuple(np.concatenate([original, extra]) for original, extra in
                 [(pos, vertices), (norm, normals), (color, tints), (idx, indices)])


class Sculpture:
    def __init__(self, name):
        self.name = name
        self.shapes = {}
        self.parts = []
        self.ivy = []

    def add(self, name, expression, color, moss, center=(0, 0, 0), axes=np.eye(3), smooth=59):
        source = f'{expression} | smooth({smooth})'
        if source not in self.shapes:
            self.shapes[source] = name + str(len(self.shapes))
        rgb = np.array(list(bytes.fromhex(color))) / 255
        self.parts.append((self.shapes[source], rgb, moss, np.array(center), axes))

    def bake(self, sculta):
        STAGE.mkdir(parents=True, exist_ok=True)
        script = STAGE / (self.name + '.sculta')
        script.write_text(''.join(f'{key} = {expr}\n' for expr, key in self.shapes.items()))
        raw = script.with_suffix('.glb')
        report = subprocess.run([sculta, 'eval', '--strict', '--scene', '-o', raw, script],
                                stdout=subprocess.PIPE, text=True, check=True)
        script.with_suffix('.log').write_text(report.stdout)
        data = raw.read_bytes()
        length = struct.unpack_from('<I', data, 12)[0]
        doc = json.loads(data[20:20 + length])
        assert doc['asset']['extras']['sculta_yup']

        def array(idx):
            entry = doc['accessors'][idx]
            view = doc['bufferViews'][entry['bufferView']]
            offset = length + 28 + view.get('byteOffset', 0) + entry.get('byteOffset', 0)
            dtype = {5123: '<u2', 5125: '<u4', 5126: '<f4'}[entry['componentType']]
            width = 3 if entry['type'] == 'VEC3' else 1
            return np.frombuffer(data, dtype, entry['count'] * width, offset).reshape(-1, width)

        meshes = {}
        for node in doc['nodes']:
            assert node['extras']['sculta']['watertight'], node['name']
            prim = doc['meshes'][node['mesh']]['primitives'][0]
            attrs = prim['attributes']
            meshes[node['name']] = (array(attrs['POSITION']), array(attrs['NORMAL']),
                                    array(prim['indices']).flatten().astype(np.uint32))
        vertices, normals, colors, triangles = [], [], [], []
        offset = 0
        for name, rgb, moss, center, axes in self.parts:
            p, n, ids = meshes[name]
            vertices.append(p @ axes.T + center)
            normal = n @ np.linalg.inv(axes)
            normal /= np.maximum(np.linalg.norm(normal, axis=1, keepdims=True), 1e-6)
            normals.append(normal)
            colors.append(np.tile([*rgb, moss], (len(p), 1)))
            triangles.append(ids + offset)
            offset += len(p)
        pos, norm, color, idx = map(np.concatenate, (vertices, normals, colors, triangles))
        # Bake soft crevice darkening from nearby geometry in the outward hemisphere.
        unique = np.unique(pos.round(4), axis=0)
        tree = cKDTree(unique)
        for start in range(0, len(pos), 2048):
            s = slice(start, start + 2048)
            dist, near = tree.query(pos[s], k=40)
            dot = np.einsum('ijk,ik->ij', unique[near] - pos[s, None, :], norm[s])
            shade = (np.maximum(0, dot - .015) / (dist + .02) * np.exp(-dist / .54)).mean(axis=1)
            color[s, :3] *= np.clip(1 - 1.72 * shade[:, None], .53, 1)
        if self.ivy:
            pos, norm, color, idx = drape_ivy(pos, norm, color, idx, self.ivy)
        color[:, :3] = ((color[:, :3] + .055) / 1.055) ** 2.4
        assert np.isfinite(pos).all() and idx.max() < len(pos) and len(idx) % 3 == 0
        print(self.name, len(meshes), 'Sculta solids,', len(idx) // 3, 'triangles', pos.min(0), pos.max(0))
        self._write(doc['asset'], pos, norm, color, idx)

    def _write(self, asset, pos, norm, color, idx):
        # Keep Sculta's normals and triangles. Pack static transforms and tints into
        # one indexed primitive so the phone never instantiates individual carvings.
        data = bytearray()
        views, accessors = [], []
        for array, dtype, kind, component in [(pos, '<f4', 'VEC3', 5126), (norm, '<f4', 'VEC3', 5126),
                (np.round(color * 255), 'u1', 'VEC4', 5121), (idx, '<u4', 'SCALAR', 5125)]:
            buf = array.astype(dtype).tobytes()
            views.append(dict(buffer=0, byteOffset=len(data), byteLength=len(buf),
                              target=34963 if array is idx else 34962))
            accessors.append(dict(bufferView=len(accessors), count=len(array), componentType=component, type=kind))
            data.extend(buf)
        accessors[0].update(min=pos.min(0).tolist(), max=pos.max(0).tolist())
        accessors[2]['normalized'] = True
        primitive = dict(attributes=dict(POSITION=0, NORMAL=1, COLOR_0=2), indices=3)
        doc = dict(asset=asset, scene=0, scenes=[dict(nodes=[0])], nodes=[dict(name=self.name, mesh=0)],
                   buffers=[dict(byteLength=len(data))], bufferViews=views, accessors=accessors,
                   meshes=[dict(name=self.name, primitives=[primitive])])
        header = json.dumps(doc, separators=(',', ':')).encode()
        header += b' ' * (-len(header) % 4)
        with (ASSETS / (self.name + '.glb')).open('wb') as out:
            out.write(struct.pack('<4sIII4s', b'glTF', 2, 28 + len(header) + len(data), len(header), b'JSON'))
            out.write(header)
            out.write(struct.pack('<I4s', len(data), b'BIN\0'))
            out.write(data)
