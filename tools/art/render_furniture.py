"""Exporta cuatro rumbos por mueble desde las colecciones editables de Blender."""

import argparse
from math import cos, radians
from pathlib import Path
import sys

import bpy
import numpy as np
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from render_sprites import (OVERSAMPLE, PITCH, PIXELS_PER_METER, PIVOT_OFFSET,
                            configure_scene, pixel_bounds, rgba_pixels, write_png)

CELL = 160
PIVOT = (CELL // 2, CELL // 2 + PIVOT_OFFSET)
FACINGS = (("POS_V", -45), ("POS_U", 45), ("NEG_V", 135), ("NEG_U", 225))
ATLAS = "res://art/furniture/mansion.png"


def verify_projection(scene):
    for xyz in [(0, 0, 0), (1, -1, 0), (-1, -1, 0), (0, 0, 1)]:
        x, y, z = xyz
        point = world_to_camera_view(scene, scene.camera, Vector(xyz))
        measured = Vector((point.x * CELL, (1 - point.y) * CELL))
        expected = Vector(PIVOT) + Vector((x, -.5 * y - z * cos(radians(PITCH)))) * PIXELS_PER_METER
        if (measured - expected).length > .001:
            raise ValueError(f"{xyz}: la cámara no conserva la proyección aprobada")


def verify_size(asset, root):
    bpy.context.view_layer.update()
    depsgraph = bpy.context.evaluated_depsgraph_get()
    to_local = root.matrix_world.inverted()
    bounds = []
    for obj in asset.all_objects:
        if obj.type in {"MESH", "CURVE"}:
            evaluated = obj.evaluated_get(depsgraph)
            transform = to_local @ evaluated.matrix_world
            mesh = evaluated.to_mesh()
            bounds.extend(transform @ vertex.co for vertex in mesh.vertices)
            evaluated.to_mesh_clear()
    low, high = map(Vector, zip(*[(min(p[i] for p in bounds), max(p[i] for p in bounds))
                                  for i in range(3)]))
    size = high - low
    expected = Vector(asset["size_m"])
    if abs(low.z) > .003 or max(abs(size[i] - expected[i]) for i in range(3)) > .025:
        raise ValueError(f"{asset.name}: cotas medidas {tuple(round(v, 3) for v in size)} "
                         f"frente a {tuple(expected)}, apoyo Z={low.z:.3f}")
    print(f"{asset.name}: {tuple(round(v, 3) for v in size)} m, apoyo Z={low.z:.3f}", flush=True)


def number(value):
    return f"{value:.4f}".rstrip("0").rstrip(".")


def vector(values):
    return "Vector2(" + ", ".join(number(n) for n in values) + ")"


def write_catalog(path, assets):
    lines = [
        "extends RefCounted",
        "## Generado por tools/art/render_furniture.py. Las medidas del .blend están en metros.",
        "",
        "enum Facing { " + ", ".join(name for name, _ in FACINGS) + " }",
        f'const ATLAS := preload("{ATLAS}")',
        f"const CELL := {CELL}",
        f"const PIVOT := Vector2{PIVOT}",
        "",
    ]
    for row, asset in enumerate(assets):
        shadow = vector(asset["occluder_m"]) if "occluder_m" in asset else "Vector2.ZERO"
        lines += [
            f"const {asset.name.upper()} := {{",
            f'	"row": {row},',
            f'	"footprint": {vector(asset["footprint_m"])},',
            f'	"occluder": {shadow},',
            f'	"wall_sort": {str(asset["wall_sort"]).lower()},',
            "}",
        ]
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--catalog", type=Path, required=True)
    parser.add_argument("--work", type=Path, required=True)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    assets = [c for c in bpy.context.scene.collection.children if "footprint_m" in c]
    if not assets:
        raise ValueError("El archivo no contiene colecciones de mobiliario")
    args.work.mkdir(parents=True, exist_ok=True)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    shot = (args.work / "frame.png").resolve()
    scene = configure_scene(shot)
    scene.camera.data.ortho_scale = CELL / PIXELS_PER_METER
    scene.render.resolution_x = scene.render.resolution_y = CELL * OVERSAMPLE
    bpy.context.view_layer.update()
    verify_projection(scene)
    atlas = np.zeros((CELL * len(assets), CELL * len(FACINGS), 4), dtype=np.uint8)
    for row, asset in enumerate(assets):
        for collection in assets:
            collection.hide_render = collection != asset
        root = asset.objects[asset.name]
        root.location = (0, 0, 0)
        verify_size(asset, root)
        for col, (facing, angle) in enumerate(FACINGS):
            root.rotation_euler.z = radians(angle)
            bpy.ops.render.render(write_still=True)
            rgba = rgba_pixels(shot, CELL)
            bounds = pixel_bounds(rgba, f"{asset.name}/{facing}")
            print(f"{asset.name}/{facing}: {bounds}", flush=True)
            atlas[row * CELL:(row + 1) * CELL, col * CELL:(col + 1) * CELL] = rgba
    write_png(args.output, atlas)
    write_catalog(args.catalog, assets)


if __name__ == "__main__":
    main()
