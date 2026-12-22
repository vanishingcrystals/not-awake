#!/usr/bin/env python3
"""
Shop dummy and head, from the Human Base Meshes bundle (Blender Studio, CC0).

usage: people.py <bundle.blend> <pov dir> <texture dir>
"""
import sys, bpy
BLEND, POV, TEX = sys.argv[1:4]
sys.argv = ['props.py', '.', POV, TEX]
import props


def load(pred):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    with bpy.data.libraries.load(BLEND) as (a, b): b.objects = [o for o in a.objects if pred(o)]
    for o in b.objects:
        if o and o.type == 'MESH': bpy.context.collection.objects.link(o)


load(lambda n: n.startswith('GEO-') and 'male_primitive_realistic' in n and 'female' not in n)
bpy.context.view_layer.update()
ob, me, size = props.prepare('dummy', 6000)
props.export('dummy', ob, me, size, 'bare')
load(lambda n: n in ('GEO-head_animation_realistic',))
ob, me, size = props.prepare('head', 7000)
props.export('head', ob, me, size, 'bare')
