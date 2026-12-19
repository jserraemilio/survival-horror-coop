"""Prueba opcional de la cámara del exportador. No produce imágenes ni guarda la escena."""
from math import sqrt
from pathlib import Path
import sys

import bpy
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools/art"))
import render_sprites as exporter


def project(scene, size, u, v, z):
    point = Vector(((u - v) * 32 / 43, -(u + v) * 32 / 43, z))
    p = world_to_camera_view(scene, scene.camera, point)
    return Vector((p.x * size, (1 - p.y) * size))


scene = exporter.configure_scene(Path(".godot"))
for cell in (96, 160):
    scene.render.resolution_x = scene.render.resolution_y = cell * exporter.OVERSAMPLE
    scene.camera.data.ortho_scale = cell / exporter.PIXELS_PER_METER
    bpy.context.view_layer.update()
    pivot = Vector((cell / 2, cell / 2 + 28))
    for u, v, z in [(0, 0, 0), (1, 0, 0), (0, 1, 0), (0, 0, 1), (3, 4, 2.15)]:
        expected = Vector(((u - v) * 32, (u + v) * 16 - 43 * sqrt(3) / 2 * z))
        delta = project(scene, cell, u, v, z) - pivot
        print(cell, (u, v, z), delta)
        if (delta - expected).length > 0.0001:
            raise ValueError(f"Proyección incorrecta para celda {cell}, se esperaba {expected}")
