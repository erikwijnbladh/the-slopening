"""Small modelling helpers for Blender 4.x. Coordinates match Godot (Y up).

One static GLB per independently moving part. Vertex paint stores the palette
and baked ambient occlusion. UV carries roughness and metallic coefficients.
The geometry is authored here so art can be regenerated without linked assets.
"""
import json
import math
import os
import random
import struct
from functools import lru_cache
from pathlib import Path
from math import cos, sin, sqrt, pi, tau

import bpy
import bmesh
import numpy as np
from mathutils import Vector as V, Matrix, Euler
from mathutils.bvhtree import BVHTree

BASE = Path(__file__).resolve().parents[2]
OUT = BASE / "assets" / "models"
OUT.mkdir(exist_ok=True)
X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))
O = V((0, 0, 0))


def rot(x=0, y=0, z=0):
    return Euler(tuple(map(math.radians, (x, y, z))), "XYZ").to_matrix()


def align(axis):
    return Y.rotation_difference(V(axis).normalized()).to_matrix()


def tint(color, mul):
    return tuple(min(1.0, c * mul) for c in rgb(color))


@lru_cache(maxsize=16384)
def rgb(code):
    if isinstance(code, str):
        return tuple(v / 255.0 for v in bytes.fromhex(code.lstrip("#")))
    return code


def vlist(points):
    return [V(p) for p in points]


@lru_cache(maxsize=16)
def font_file(name):
    return bpy.data.fonts.load(str(BASE / "assets" / "fonts" / (name + ".ttf")))


def clean_faces(vertices, faces):
    bm = bmesh.new()
    vs = [bm.verts.new(p) for p in vertices]
    for f in faces:
        bm.faces.new([vs[j] for j in f])
    return bm


class Model:
    def __init__(self):
        self.vertices = []
        self.normals = []
        self.colors = []
        self.uv = []
        self.tri = []
        self._rot = Matrix.Identity(3)
        self._pos = O.copy()
        self._scale = 1.0
        self.rand = random.Random(919)

    def place(self, pos=O, rotation=None, scale=1.0):
        self._pos = V(pos)
        self._rot = rotation if rotation is not None else Matrix.Identity(3)
        self._scale = scale

    def append(self, points, faces, color, normals=None, rough=.78, metal=0):
        base = len(self.vertices)
        self.vertices.extend([self._pos + self._rot @ V(p) * self._scale for p in points])
        self.normals.extend([(self._rot @ n).normalized() for n in normals])
        self.colors.extend([rgb(color)] * len(points))
        self.uv.extend([(rough, metal)] * len(points))
        for face in faces:
            for j in range(1, len(face) - 1):
                self.tri.append((base + face[0], base + face[j], base + face[j + 1]))

    def mesh(self, vertices, faces, color, bevel=0, smooth=True, rough=.78,
             metal=0, segments=2, recalc=True):
        if not bevel and not smooth:
            for face in faces:
                pts = [V(vertices[i]) for i in face]
                n = (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized()
                self.append(pts, [tuple(range(len(pts)))], color, [n] * len(pts), rough, metal)
            return
        bm = clean_faces(vertices, faces)
        if recalc:
            bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
        if bevel:
            edges = [e for e in bm.edges if e.is_manifold and e.calc_face_angle(0) > .21]
            if edges:
                bmesh.ops.bevel(bm, geom=edges, offset=bevel, offset_type="OFFSET",
                                segments=segments, profile=.5, affect="EDGES", clamp_overlap=True)
        bm.normal_update()
        bm.verts.index_update()
        if smooth:
            weighted = [V((0, 0, 0)) for v in bm.verts]
            for f in bm.faces:
                area = f.calc_area() ** .67
                for loop in f.loops:
                    weighted[loop.vert.index] += f.normal * (area * loop.calc_angle())
            bmesh.ops.triangulate(bm, faces=list(bm.faces), quad_method="BEAUTY")
            self.append([v.co.copy() for v in bm.verts],
                        [tuple(v.index for v in f.verts) for f in bm.faces],
                        color, weighted, rough, metal)
        else:
            for f in bm.faces:
                self.append([v.co.copy() for v in f.verts], [tuple(range(len(f.verts)))],
                            color, [f.normal.copy()] * len(f.verts), rough, metal)
        bm.free()

    def box(self, p, size, color, bevel=0, rotation=None, **kw):
        basis = rotation if rotation is not None else Matrix.Identity(3)
        points = [V(p) + basis @ (V(v) * V(size) * .5)
                  for v in [(-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),
                            (-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)]]
        self.mesh(points, [(3,2,1,0),(4,5,6,7),(0,1,5,4),(2,3,7,6),(0,4,7,3),(1,2,6,5)],
                  color, bevel, smooth=bool(bevel), **kw)

    def beam(self, a, b, w, d, color, bevel=0, **kw):
        a,b = V(a),V(b)
        self.box((a+b)*.5, (w,(b-a).length,d), color, bevel, align(b-a), **kw)

    def lathe(self, p, profile, color, sides=18, axis=Y, close=False,
              bevel=0, smooth=True, **kw):
        """profile contains successive (height, radius) pairs from base to tip."""
        basis = align(axis)
        pts = [V(p) + basis @ V((r*cos(a*tau/sides), h, r*sin(a*tau/sides)))
               for h,r in profile for a in range(sides)]
        faces = []
        for j in range(len(profile) if close else len(profile)-1):
            k = (j+1) % len(profile)
            for i in range(sides):
                q = (i+1) % sides
                faces.append((j*sides+i,k*sides+i,k*sides+q,j*sides+q))
        if not close:
            faces += [tuple(range(sides)), tuple(reversed(range(len(pts)-sides, len(pts))))]
        self.mesh(pts, faces, color, bevel, smooth=smooth, **kw)

    def pipe(self, a, b, r, color, r2=None, sides=12, bevel=0, **kw):
        a,b = V(a),V(b)
        self.lathe(a, [(0, r), ((b-a).length, r if r2 is None else r2)], color, sides, b-a,
                   bevel=bevel, **kw)

    def tube(self, path, r, color, sides=10, **kw):
        vs = vlist(path)
        ring = []
        faces = []
        tang = (vs[1]-vs[0]).normalized()
        u = tang.orthogonal().normalized()
        for i,v in enumerate(vs):
            tang = (vs[min(i+1, len(vs)-1)] - vs[max(0, i-1)]).normalized()
            u = (u - tang * u.dot(tang)).normalized()
            w = tang.cross(u)
            radius = r[i] if isinstance(r, list) else r
            for j in range(sides):
                a = tau*j/sides
                ring.append(v + (u * cos(a) + w * sin(a)) * radius)
                if i > 0:
                    k = i*sides+j
                    q = i*sides+(j+1)%sides
                    faces.append((k-sides,q-sides,q,k))
        faces += [tuple(reversed(range(sides))), tuple(range(len(ring)-sides, len(ring)))]
        self.mesh(ring, faces, color, **kw)

    def ring(self, p, radius, width, color, axis=Z, sides=24, detail=8, **kw):
        profile = [(width*sin(i*tau/detail),radius + width*cos(i*tau/detail)) for i in range(detail)]
        self.lathe(p,profile,color,sides,axis,True,**kw)

    def ball(self, p, radii, color, rotation=None, sides=12, rings=7, rough=.78, metal=0):
        basis = rotation if rotation is not None else Matrix.Identity(3)
        size = V((radii,)*3 if isinstance(radii, (int,float)) else radii)
        points,normals,faces = [],[],[]
        for j in range(rings+1):
            a = pi*j/rings
            for i in range(sides):
                b = tau*i/sides
                unit = V((sin(a)*cos(b),cos(a),sin(a)*sin(b)))
                points.append(V(p)+basis @ (unit * size))
                normals.append(basis @ V(tuple(x/r for x,r in zip(unit,size))))
                if j:
                    u,v = j*sides+i, j*sides+(i+1)%sides
                    if j > 1:
                        faces.append((u-sides,v-sides,u))
                    if j < rings:
                        faces.append((v-sides,v,u))
        self.append(points, faces, color, normals, rough, metal)

    def panel(self, xy, p, depth, color, bevel=0, rotation=None, **kw):
        """Extrude a simple outline, described in the XY plane."""
        basis = rotation if rotation is not None else Matrix.Identity(3)
        pts = [V(p)+basis @ V((x,y,z)) for z in (-.5*depth,.5*depth) for x,y in xy]
        n = len(xy)
        faces = [tuple(reversed(range(n))),tuple(range(n,2*n))]
        faces += [(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]
        self.mesh(pts, faces, color, bevel=bevel, **kw)

    def text(self, word, p, width, color, depth=.02, rotation=None,
             font="Anton-Regular", max_h=100, **kw):
        # Blender fonts live in XY with the extrusion facing +Z.
        basis = rotation if rotation is not None else Matrix.Identity(3)
        f = bpy.data.curves.new("Lettering", type="FONT")
        f.body = word
        f.font = font_file(font)
        f.align_x, f.align_y = "CENTER", "CENTER"
        f.resolution_u = 3
        f.extrude = .01
        obj = bpy.data.objects.new("Temp", f)
        bpy.context.collection.objects.link(obj)
        dg = bpy.context.evaluated_depsgraph_get()
        eval_obj = obj.evaluated_get(dg)
        geo = eval_obj.to_mesh()
        low = V(tuple(min(v.co[i] for v in geo.vertices) for i in range(3)))
        high = V(tuple(max(v.co[i] for v in geo.vertices) for i in range(3)))
        size = high - low
        scale = min(width/size.x, max_h/size.y)
        shape = V((scale,scale,depth/max(.0001,size.z)))
        pts = [V(p) + basis @ ((v.co - (high+low)*.5)*shape) for v in geo.vertices]
        self.mesh(pts,[list(f.vertices) for f in geo.polygons],color,smooth=False,**kw)
        eval_obj.to_mesh_clear()
        bpy.data.objects.remove(obj, do_unlink=True)
        bpy.data.curves.remove(f)

    def ao(self, reach, samples):
        if not samples:
            return [1.0] * len(self.vertices)
        tree = BVHTree.FromPolygons(self.vertices, self.tri, all_triangles=True)
        rays = []
        for j in range(samples):
            t = (j+.5)/samples
            a = 2.39996323*j
            rays.append(V((cos(a)*sqrt(t),sin(a)*sqrt(t),sqrt(1-t))))
        occ = []
        cache = {}
        for v,n in zip(self.vertices, self.normals):
            key = (*v, *n)
            if key not in cache:
                dark = 0.0
                basis = Z.rotation_difference(n).to_matrix()
                origin = v+n*reach*.006
                for ray in rays:
                    hit = tree.ray_cast(origin, basis @ ray, reach)[3]
                    if hit is not None:
                        dark += (1.0 - hit/reach)**1.25
                cache[key] = max(.5, 1.0-.52*dark/samples)
            occ.append(cache[key])
        return occ

    def save(self, name, reach=.42, samples=8):
        """Self-contained glTF 2.0, with one mesh, no external dependencies."""
        ao = self.ao(reach,samples)
        pos = np.asarray(self.vertices, dtype="<f4")
        norm = np.asarray(self.normals, dtype="<f4")
        uv = np.asarray(self.uv, dtype="<f4")
        # Store linear base colour in glTF, with baked soft occlusion.
        col = np.asarray(self.colors) * np.asarray(ao)[:,None]
        col = np.where(col<.04045, col/12.92, ((col+.055)/1.055)**2.4)
        col = np.column_stack((col,np.ones(len(col)))).astype("<f4")
        idx = np.asarray(self.tri,dtype="<u4").reshape(-1)
        data = bytearray()
        views, accessors = [],[]
        for a,t in zip((pos,norm,uv,col,idx),("VEC3","VEC3","VEC2","VEC4","SCALAR")):
            block = a.tobytes()
            accessors.append(dict(bufferView=len(views),byteOffset=0,
                                  componentType=5125 if t=="SCALAR" else 5126,
                                  count=len(a),type=t))
            if a is pos:
                accessors[0].update(min=pos.min(0).tolist(),max=pos.max(0).tolist())
            views.append(dict(buffer=0,byteOffset=len(data),byteLength=len(block),
                              target=34963 if t=="SCALAR" else 34962))
            data += block
        doc = dict(asset=dict(version="2.0",generator="This Beach Sucks / Blender"),scene=0,
                   scenes=[dict(nodes=[0])],nodes=[dict(mesh=0,name=name)],
                   meshes=[dict(primitives=[dict(indices=4,attributes=dict(
                       POSITION=0,NORMAL=1,TEXCOORD_0=2,COLOR_0=3),material=0)])],
                   materials=[dict(pbrMetallicRoughness=dict(metallicFactor=0,roughnessFactor=.65))],
                   buffers=[dict(byteLength=len(data))], bufferViews=views,accessors=accessors)
        header = json.dumps(doc,separators=(",",":")).encode()
        header += b" " * (-len(header)%4)
        with (OUT / (name + ".glb")).open("wb") as file:
            file.write(struct.pack("<4sIII4s",b"glTF",2,28+len(header)+len(data),len(header),b"JSON"))
            file.write(header)
            file.write(struct.pack("<I4s",len(data),b"BIN\0"))
            file.write(data)
        print(f"{name}: {len(self.tri)} faces, {len(data)/1e3:.1f} kB",flush=True)
