"""A young, round head, sculpted in Blender: soft shapes melted together, smoothed, then made light. Writes tools/pictures/pnt_doll.json, which pnt_doll.py puts on a body.

    node tools/godot/cli.mjs blender run tools/pictures/blender/doll_head.py      (or Blender's own Python)
Length 1 is the body from sole to crown, as in pnt_mesh.py: x to her left, y up, z ahead. Middle between the eyes: EYES.
"""
import json
import os

import bpy

EYES = (0.0, 0.880, 0.110)
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "pnt_doll.json")


def egg(mid, size, parts=48):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=parts, ring_count=parts // 2, location=mid)
    o = bpy.context.object
    o.scale = size
    bpy.ops.object.transform_apply(location=True, scale=True)
    return o


def melt(things, cell, times, share=0.5):
    """All of them one skin, and their seams stroked smooth."""
    bpy.ops.object.select_all(action="DESELECT")
    for o in things:
        o.select_set(True)
    bpy.context.view_layer.objects.active = things[0]
    if len(things) > 1:
        bpy.ops.object.join()
    o = bpy.context.object
    m = o.modifiers.new("one", "REMESH")
    m.mode, m.voxel_size = "VOXEL", cell
    bpy.ops.object.modifier_apply(modifier="one")
    m = o.modifiers.new("soft", "SMOOTH")
    m.factor, m.iterations = share, times
    bpy.ops.object.modifier_apply(modifier="soft")
    return o


def save(pos, tri):
    """Neighbours one after the other, and only the steps from number to number: a third of the room."""
    tri = sorted(tri, key=min)
    new = {}
    for i in (i for t in tri for i in t):
        new.setdefault(i, len(new))
    steps = lambda a: [a[0]] + [y - x for x, y in zip(a, a[1:])]
    order = sorted(new, key=new.get)
    with open(OUT, "w") as f:
        json.dump({"eyes": EYES, "pos": [steps([pos[i][k] for i in order]) for k in range(3)], "tri": [steps([new[t[k]] for t in tri]) for k in range(3)]}, f, separators=(",", ":"))


for o in list(bpy.data.objects):
    bpy.data.objects.remove(o)
head = [egg((0, 0.900, 0.016), (0.106, 0.104, 0.110)), egg((0, 0.866, 0.040), (0.088, 0.078, 0.083)), egg((0, 0.812, 0.066), (0.027, 0.034, 0.036))]
head += [egg((s * 0.032, 0.844, 0.062), (0.044, 0.043, 0.045)) for s in (-1, 1)]
head = melt(head, 0.0035, 220)
more = [egg((0, 0.8515, 0.1200), (0.0085, 0.0075, 0.0095), 24)]
for s in (-1, 1):
    ear = egg((0, 0, 0), (0.0085, 0.030, 0.021), 32)
    ear.rotation_euler = (-0.18, s * 0.45, s * -0.12)
    ear.location = (s * 0.1085, 0.868, 0.008)
    bpy.ops.object.transform_apply(location=True, rotation=True)
    dent = egg((s * 0.1180, 0.869, 0.013), (0.0065, 0.019, 0.012), 32)
    cut = ear.modifiers.new("dent", "BOOLEAN")
    cut.operation, cut.object = "DIFFERENCE", dent
    bpy.context.view_layer.objects.active = ear
    bpy.ops.object.modifier_apply(modifier="dent")
    bpy.data.objects.remove(dent)
    more.append(ear)
head = melt([head] + more, 0.0022, 7)
m = head.modifiers.new("light", "DECIMATE")
m.ratio, m.use_symmetry, m.symmetry_axis = min(1.0, 3600 / (2 * len(head.data.polygons))), True, "X"
bpy.ops.object.modifier_apply(modifier="light")
m = head.modifiers.new("tri", "TRIANGULATE")
bpy.ops.object.modifier_apply(modifier="tri")
d = head.data
save([[round(c * 10000) for c in v.co] for v in d.vertices], [list(p.vertices) for p in d.polygons])
print("HEAD", len(d.vertices), "points", len(d.polygons), "triangles", os.path.getsize(OUT), "bytes")
