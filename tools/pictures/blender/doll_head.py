"""A young, round head, sculpted in Blender: soft shapes melted together, smoothed, then made light. Writes tools/pictures/pnt_doll.json, which pnt_doll.py puts on a body.

    node tools/godot/cli.mjs blender run tools/pictures/blender/doll_head.py      (or Blender's own Python)
Length 1 is the body from sole to crown, as in pnt_mesh.py: x to her left, y up, z ahead. Middle between the eyes: EYES.
"""
import json
import math
import os

import bpy

EYES = (0.0, 0.868, 0.112)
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
# The face from the brow down, height by height: half its width, how far ahead it comes, and where its under side ends behind (the line of the jaw, which rises to the ear).
FACE = [(0.925, 0.1000, 0.1120, -0.030), (0.905, 0.1045, 0.1135, -0.030), (0.885, 0.1072, 0.1142, -0.030), (0.868, 0.1078, 0.1142, -0.016), (0.852, 0.1045, 0.1138, 0.002), (0.838, 0.0935, 0.1130, 0.018),
        (0.825, 0.0785, 0.1118, 0.033), (0.813, 0.0605, 0.1100, 0.046), (0.803, 0.0420, 0.1070, 0.057), (0.796, 0.0265, 0.1040, 0.066), (0.791, 0.0150, 0.1000, 0.068)]


def loft(rows, parts=64):
    pos, tri = [], []
    for y, wide, front, back in rows:
        mid, deep = (front + back) / 2, (front - back) / 2
        for i in range(parts):
            a = 2 * math.pi * i / parts
            c, s = math.cos(a), math.sin(a)
            flat = 0.86 if s > 0 else 1.0                             # the front of a face is a little flatter than an egg
            pos.append((wide * math.copysign(abs(c) ** 0.94, c), y, mid + deep * math.copysign(abs(s) ** flat, s)))
    n = len(rows)
    for r in range(n - 1):
        for i in range(parts):
            j = (i + 1) % parts
            tri.append((r * parts + i, r * parts + j, (r + 1) * parts + j, (r + 1) * parts + i))
    tri += [tuple(range(parts))[::-1], tuple(range((n - 1) * parts, n * parts))]
    m = bpy.data.meshes.new("face")
    m.from_pydata(pos, [], tri)
    o = bpy.data.objects.new("face", m)
    bpy.context.collection.objects.link(o)
    return o


head = melt([egg((0, 0.905, 0.006), (0.108, 0.100, 0.110)), loft(FACE)], 0.0030, 64)
more = [egg((0, 0.8490, 0.1098), (0.0068, 0.0064, 0.0082), 24)]
for s in (-1, 1):
    ear = egg((0, 0, 0), (0.0085, 0.030, 0.021), 32)
    ear.rotation_euler = (-0.18, s * 0.45, s * -0.12)
    ear.location = (s * 0.1120, 0.862, 0.008)
    bpy.ops.object.transform_apply(location=True, rotation=True)
    dent = egg((s * 0.1215, 0.863, 0.013), (0.0065, 0.019, 0.012), 32)
    cut = ear.modifiers.new("dent", "BOOLEAN")
    cut.operation, cut.object = "DIFFERENCE", dent
    bpy.context.view_layer.objects.active = ear
    bpy.ops.object.modifier_apply(modifier="dent")
    bpy.data.objects.remove(dent)
    more.append(ear)
head = melt([head] + more, 0.0022, 24)
m = head.modifiers.new("light", "DECIMATE")
m.ratio, m.use_symmetry, m.symmetry_axis = min(1.0, 3600 / (2 * len(head.data.polygons))), True, "X"
bpy.ops.object.modifier_apply(modifier="light")
m = head.modifiers.new("tri", "TRIANGULATE")
bpy.ops.object.modifier_apply(modifier="tri")
d = head.data
save([[round(c * 10000) for c in v.co] for v in d.vertices], [list(p.vertices) for p in d.polygons])
print("HEAD", len(d.vertices), "points", len(d.polygons), "triangles", os.path.getsize(OUT), "bytes")
