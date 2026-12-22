#!/usr/bin/env python3
"""
Cloth simulation for the red robe and Dad's coat (Blender 5.3, bpy).
Writes POV-Ray mesh2 files.

usage: cloth.py <out dir>
"""
import bpy, sys, math, os
from mathutils import Vector
OUT = sys.argv[-1]


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.gravity = (0, 0, -9.81)


def mesh(name, verts, faces):
    me = bpy.data.meshes.new(name); me.from_pydata(verts, [], faces); me.update()
    ob = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(ob); return ob


def collider(ob, friction=20, thick=0.008):
    m = ob.modifiers.new('c', 'COLLISION')
    ob.collision.cloth_friction = friction; ob.collision.thickness_outer = thick
    return ob


def ball(loc, scale, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=40, ring_count=24, radius=1, location=loc, rotation=rot)
    o = bpy.context.object; o.scale = scale; bpy.ops.object.transform_apply(scale=True, rotation=True, location=True); return collider(o)


def cloth(ob, frames, group_pin=None, group_shrink=None, stiff=8, bend=0.25, mass=0.35, sway=()):
    m = ob.modifiers.new('cloth', 'CLOTH'); s = m.settings
    s.quality = 8; s.mass = mass; s.air_damping = 1.2
    s.tension_stiffness = s.compression_stiffness = stiff * 2; s.shear_stiffness = stiff; s.bending_stiffness = bend
    if group_pin: s.vertex_group_mass = group_pin
    if group_shrink: s.vertex_group_shrink = group_shrink; s.shrink_min = 0.0; s.shrink_max = 0.62
    c = m.collision_settings; c.collision_quality = 4; c.distance_min = 0.008
    c.use_self_collision = True; c.self_distance_min = 0.006
    last = max((frames,) + tuple(sway))
    m.point_cache.frame_end = last
    sc = bpy.context.scene; sc.frame_end = last
    if sway:
        bpy.ops.object.effector_add(type='WIND', location=(-3, 0, 0.6), rotation=(0, math.radians(90), 0))
        w = bpy.context.object.field; w.noise = 1.5
        w.strength = 0; w.keyframe_insert('strength', frame=frames)
        w.strength = 260; w.keyframe_insert('strength', frame=frames + 4)
        w.strength = -160; w.keyframe_insert('strength', frame=last)
    out = []
    for f in range(1, last + 1):
        sc.frame_set(f)
        if f == frames or f in sway:
            out.append(bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get())))
    return out if sway else out[0]


def write(me, name, keep=lambda c: True, smooth=1):
    co = [v.co.copy() for v in me.vertices]; me.calc_loop_triangles()
    nb = [[] for _ in co]
    for e in me.edges: nb[e.vertices[0]].append(e.vertices[1]); nb[e.vertices[1]].append(e.vertices[0])
    for _ in range(smooth): co = [c * 0.5 + sum((co[j] for j in n), Vector()) * (0.5 / len(n)) if n else c for c, n in zip(co, nb)]
    tris = [t.vertices[:] for t in me.loop_triangles if keep((co[t.vertices[0]] + co[t.vertices[1]] + co[t.vertices[2]]) / 3)]
    no = [Vector() for _ in co]
    for a, b, c in tris:
        n = (co[b] - co[a]).cross(co[c] - co[a])
        for k in (a, b, c): no[k] += n
    # Blender (x, y, z up, faces -y)  ->  POV (x, z up as y, y as z)
    P = lambda v: '<%.4f,%.4f,%.4f>' % (v.x, v.z, v.y)
    with open(os.path.join(OUT, name + '.inc'), 'w') as f:
        f.write('// %s.inc -- written by src/blender/cloth.py (Blender %s cloth). %d triangles\n' % (name, bpy.app.version_string, len(tris)))
        f.write('#declare %s = mesh2 {\n vertex_vectors { %d,\n%s }\n' % (name.upper(), len(co), ',\n'.join(P(v) for v in co)))
        f.write(' normal_vectors { %d,\n%s }\n' % (len(no), ',\n'.join(P(n.normalized() if n.length else Vector((0, 0, 1))) for n in no)))
        f.write(' face_indices { %d,\n%s }\n}\n' % (len(tris), ',\n'.join('<%d,%d,%d>' % tuple(t) for t in tris)))
    print(name, len(tris), 'triangles')


def figure():
    reset()
    ball((0, 0, 1.70), (0.125, 0.15, 0.165))                       # the head, a bit forward and down
    ball((0, 0.03, 1.40), (0.265, 0.135, 0.13))                    # shoulders
    ball((0, 0.05, 0.85), (0.19, 0.15, 0.62))                      # body
    for s in (-1, 1):
        ball((s * 0.255, -0.05, 1.08), (0.07, 0.085, 0.36), (math.radians(-14), math.radians(-s * 5), 0))
        ball((s * 0.20, -0.20, 0.80), (0.055, 0.14, 0.06), (math.radians(20), 0, 0))   # hands, held in front, under the cloth
    bpy.ops.mesh.primitive_plane_add(size=8); collider(bpy.context.object, 60)
    # the cloak: a disc, rings x spokes, starting just above the head
    R, NR, NS = 1.98, 86, 190
    vs = [(0, 0, 1.93)]; fs = []
    for i in range(1, NR + 1):
        r = R * i / NR
        for k in range(NS):
            a = 2 * math.pi * k / NS
            vs.append((r * math.cos(a), r * math.sin(a) + 0.02, 1.93 - 0.02 * r))
    for k in range(NS): fs.append((0, 1 + k, 1 + (k + 1) % NS))
    for i in range(1, NR):
        a, b = 1 + (i - 1) * NS, 1 + i * NS
        for k in range(NS): fs.append((a + k, b + k, b + (k + 1) % NS, a + (k + 1) % NS))
    ob = mesh('cloak', vs, fs)
    g = ob.vertex_groups.new(name='cord')
    for i, v in enumerate(vs):
        r = math.hypot(v[0], v[1] - 0.02)
        w = max(0, 1 - abs(r - 0.43) / 0.05)
        if w > 0: g.add([i], w, 'REPLACE')
    mes = cloth(ob, 75, group_shrink='cord', sway=(85, 93, 101))
    # the front of the hood: an opening, taller than wide, nothing behind it
    face = lambda c: not (c.y < -0.055 and (c.x / 0.088) ** 2 + ((c.z - 1.685) / 0.125) ** 2 < 1)
    write(mes[0], 'figure_cloth', face)
    for k, me in enumerate(mes[1:], 1): write(me, 'figure_sway%d' % k, face)


def coat():
    reset()
    bpy.ops.mesh.primitive_plane_add(size=6, location=(0, 0.075, 1), rotation=(math.radians(90), 0, 0)); collider(bpy.context.object, 40)
    # a coat laid out flat: body, two sleeves, a hood, cut from one grid; pinned at the loop
    N = 120; W, H = 1.7, 1.75; d = W / N; idx = {}; vs = []; fs = []
    def inside(x, z):
        if abs(x) < 0.33 + 0.10 * (1.3 - z) and -0.02 < z < 1.28: return True             # body, flared
        if 0.95 < z < 1.28 and abs(x) < 0.84 and z > 1.28 - 0.30 + 0.05 * abs(x): return True   # sleeves
        return abs(x) < 0.17 and 1.28 <= z < 1.62                                             # hood
    M = int(H / d)
    for j in range(M):
        for i in range(N):
            x, z = -W / 2 + (i + .5) * d, j * d
            if inside(x, z): idx[i, j] = len(vs); vs.append((x, 0.055 - 0.03 * math.cos(x * 9) - 0.05 * max(0, z - 1.28), z + 0.42))
    for (i, j), a in idx.items():
        q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
        if all(p in idx for p in q): fs.append(tuple(idx[p] for p in q))
    ob = mesh('coat', vs, fs)
    g = ob.vertex_groups.new(name='loop')
    for i, v in enumerate(vs):
        if abs(v[0]) < 0.03 and abs(v[2] - 0.42 - 1.27) < 0.03: g.add([i], 1, 'REPLACE')
    me = cloth(ob, 90, group_pin='loop', stiff=6, bend=0.12)
    write(me, 'coat_cloth', smooth=1)


figure()
coat()
