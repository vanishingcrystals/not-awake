#!/usr/bin/env python3
"""
Downloads models from Poly Haven (CC0), reduces them to about 3200 triangles and
writes them as POV-Ray meshes, P_<name>, standing on y = 0.

usage: props.py <download dir> <pov dir> <texture dir> [name ...]
"""
import bpy, sys, os, json, subprocess, urllib.request
from concurrent.futures import ThreadPoolExecutor
from mathutils import Vector, Matrix
DL, POV, TEX = sys.argv[1:4]
TRIS = 3200
PROPS = """alarm_clock_01 ArmChair_01 BarberShopChair_01 bench_vice_01 bronze_whale_statue
carved_wooden_elephant CashRegister_01 ClassicNightstand_01 concrete_road_barrier dining_chair_02
dutch_ship_large_01 electric_stove exterior_aircon_unit fire_hydrant garden_gnome
gothic_statue korean_public_payphone_01 lifebuoy metal_jerrycan metal_toolbox
metal_trash_can old_tyre plastic_monobloc_chair_01 potted_plant_01 Rockingchair_01
rubber_boots rubber_duck_toy SchoolDesk_01 tea_set_01 Television_01
trashbag utility_box_01 vintage_grandfather_clock_01 vintage_radio_transceiver vintage_suitcase
WetFloorSign_01 wheelchair_01""".split()
names = sys.argv[4:] or PROPS
UA = {'User-Agent': 'not-awake-build/3'}


def get(url, path):
    if not os.path.exists(path):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        open(path, 'wb').write(urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=120).read())


def fetch(n):
    try:
        info = json.load(urllib.request.urlopen(urllib.request.Request(f'https://api.polyhaven.com/files/{n}', headers=UA), timeout=60))
        g = info['gltf']['1k']['gltf']; d = os.path.join(DL, n)
        get(g['url'], os.path.join(d, n + '.gltf'))
        for k, v in g['include'].items():
            if any(t in k.lower() for t in ('_nor', '_arm', '_rough', '_metal_', '_metalness')): continue      # only the colour map is wanted
            get(v['url'], os.path.join(d, k))
        return n, None
    except Exception as e:
        return n, repr(e)


def prepare(n, tris=TRIS):
    obs = [o for o in bpy.context.scene.objects if o.type == 'MESH']
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
    bpy.ops.object.make_single_user(object=True, obdata=True)
    bpy.ops.object.convert(target='MESH')
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if len(obs) > 1: bpy.ops.object.join()
    ob = bpy.context.object
    t = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    if t > tris:
        m = ob.modifiers.new('d', 'DECIMATE'); m.ratio = tris / t; m.use_collapse_triangulate = True
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    lo = Vector(min(v.co[i] for v in me.vertices) for i in range(3)); hi = Vector(max(v.co[i] for v in me.vertices) for i in range(3))
    me.transform(Matrix.Translation((-(lo.x + hi.x) / 2, -(lo.y + hi.y) / 2, -lo.z)))
    return ob, me, hi - lo


def export(n, ob, me, size, flat=None):
    me.calc_loop_triangles(); uv = me.uv_layers.active.data if me.uv_layers.active else None
    P = lambda v: '<%.4f,%.4f,%.4f>' % (v[0], v[2], v[1])
    parts = []; total = 0
    for mi in range(max(1, len(me.materials))):
        ts = [t for t in me.loop_triangles if t.material_index == mi]
        if not ts: continue
        img = None; col = (.6, .6, .6); mat = me.materials[mi] if me.materials else None
        if mat and mat.node_tree:
            for nd in mat.node_tree.nodes:
                if nd.type == 'BSDF_PRINCIPLED':
                    s = nd.inputs['Base Color']; col = tuple(s.default_value)[:3]
                    st = [l.from_node for l in s.links]; seen = 0
                    while st and seen < 9:
                        q = st.pop(); seen += 1
                        if q.type == 'TEX_IMAGE' and q.image: img = bpy.path.abspath(q.image.filepath); break
                        for i in q.inputs: st += [l.from_node for l in i.links]
        vs, us, ns, fs, ix = [], [], [], [], {}
        for t in ts:
            f = []
            for li, vi in zip(t.loops, t.vertices):
                u = tuple(round(c, 4) for c in uv[li].uv) if uv else (0, 0); no = tuple(round(c, 2) for c in me.corner_normals[li].vector)
                k = (vi, u, no)
                if k not in ix: ix[k] = len(vs); vs.append(me.vertices[vi].co[:]); us.append(u); ns.append(no if any(no) else (0, 0, 1))
                f.append(ix[k])
            fs.append(f)
        total += len(fs)
        if img and os.path.exists(img) and flat is None:
            tn = f'p_{n}_{mi}.png'
            subprocess.run(['convert', img, '-alpha', 'off', '-filter', 'Box', '-resize', '256x256!', '-unsharp', '0x0.6', '-depth', '8', 'PNG24:' + os.path.join(TEX, tn)], check=True)
            tex = 'texture { pigment { uv_mapping image_map { png "%s" } } finish { diffuse 0.85 } }' % tn
        elif flat == 'bare': tex = ''
        else: tex = 'texture { pigment { color rgb <%.3f,%.3f,%.3f> } finish { diffuse 0.8 specular 0.25 roughness 0.05 } }' % col
        j = lambda a: ',\n'.join(a)
        parts.append('mesh2 { vertex_vectors { %d,\n%s }\nnormal_vectors { %d,\n%s }\nuv_vectors { %d,\n%s }\nface_indices { %d,\n%s }\n%s }' % (
            len(vs), j(map(P, vs)), len(ns), j(map(P, ns)), len(us), j('<%g,%g>' % u for u in us), len(fs), j('<%d,%d,%d>' % tuple(f) for f in fs), tex))
    with open(os.path.join(POV, f'p_{n}.inc'), 'w') as f:
        f.write(f'// p_{n}.inc -- written by src/blender/props.py. {total} triangles, {size.x:.2f} x {size.z:.2f} x {size.y:.2f} m (w h d)\n')
        f.write(f'#ifndef (P_{n})\n#declare P_{n} = union {{\n' + '\n'.join(parts) + '\n}\n#end\n')
    print(f'{n}: {total} tris  {size.x:.2f} x {size.z:.2f} x {size.y:.2f} m')


if __name__ == '__main__':
    ph = [n for n in names if n != 'human']
    with ThreadPoolExecutor(6) as ex: res = dict(ex.map(fetch, ph))
    for n in ph:
        if res[n]: print('MISSING', n, res[n]); continue
        try:
            bpy.ops.wm.read_factory_settings(use_empty=True)
            bpy.ops.import_scene.gltf(filepath=os.path.join(DL, n, n + '.gltf'))
            export(n, *prepare(n))
        except Exception as e: print('FAILED', n, repr(e)[:200])
