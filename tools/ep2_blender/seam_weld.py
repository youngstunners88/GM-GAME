"""Weld a Tripo / Meshy shell before it is decimated, so COLLAPSE cannot pull its UV seams apart (skill ep2-seam-weld-sweep).

weld(ob, rim) joins coincident vertices (UVs live on the face corners, so the texture is untouched), then joins vertices that sit on an
open edge to their neighbours within `rim` metres. reshade(ob) gives the
welded, decimated shell fresh smooth normals (the source's stored ones no longer fit its faces and shade black). open_edges(ob) counts what is left. double_sided(ob) draws both faces of every
material (glTF doubleSided on export).
"""
import math

import bmesh
import bpy


def open_edges(ob):
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    n = sum(1 for e in bm.edges if len(e.link_faces) == 1)
    bm.free()
    return n


def weld(ob, rim=0.002, eps=1e-5):
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=eps)
    for d in (rim * 0.25, rim * 0.5, rim):
        edge = [v for v in bm.verts if any(len(e.link_faces) == 1 for e in v.link_edges)]
        bmesh.ops.remove_doubles(bm, verts=edge, dist=d)
    bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if len(e.link_faces) == 1], sides=4)
    loose = [v for v in bm.verts if not v.link_faces]
    bmesh.ops.delete(bm, geom=loose, context="VERTS")
    bm.to_mesh(ob.data)
    bm.free()
    ob.data.update()


def double_sided(ob):
    for m in ob.data.materials:
        if m is not None:
            m.use_backface_culling = False


def reshade(ob, degrees=55.0):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    if ob.data.has_custom_normals:
        bpy.ops.mesh.customdata_custom_splitnormals_clear()
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(degrees))
