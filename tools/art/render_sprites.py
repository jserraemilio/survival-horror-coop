"""Render an editable Blender character into a checked PNG atlas and Godot SpriteFrames."""

import argparse
import hashlib
import json
from math import atan2, cos, pi, radians, sin
from pathlib import Path
import struct
import sys
import zlib

import bpy
import numpy as np
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Vector


sys.path.insert(0, str(Path(__file__).resolve().parent))
from survivor_clips import CLIPS
from creature_clips import CLIPS as CREATURE_CLIPS

DIRECTIONS = ("e", "se", "s", "sw", "w", "nw", "n", "ne")
# (exported clip, Blender action, weapon visible)
PAGES = {
    "survivor": (96, (
        ("idle", "idle", False), ("walk", "walk", False),
        ("aim", "aim", True), ("aim_walk", "aim_walk", True),
    )),
    "survivor_combat": (96, (
        ("armed_idle", "idle", True), ("armed_walk", "walk", True),
        ("shoot", "shoot", True), ("shoot_walk", "shoot_walk", True),
        ("hurt", "hurt", False), ("armed_hurt", "hurt", True),
    )),
    "survivor_reload": (96, (
        ("reload", "reload", True), ("reload_walk", "reload_walk", True),
    )),
    "survivor_gestures": (96, (
        ("interact", "interact", False), ("armed_interact", "interact", True),
        ("pickup", "pickup", False), ("armed_pickup", "pickup", True),
    )),
    "survivor_rescue": (96, (("down", "down", False), ("aid", "aid", False))),
    "survivor_fall": (160, (
        ("death", "death", False), ("armed_death", "death", True),
    )),
    "survivor_down_fall": (160, (("down_death", "down_death", False),)),
}
CREATURE_PAGES = {
    "creature": (96, (("idle", "idle", False), ("walk", "walk", False), ("hurt", "hurt", False))),
    "creature_attack": (96, (
        ("windup", "windup", False), ("swing", "swing", False), ("recovery", "recovery", False),
    )),
    "creature_fall": (160, (("death", "death", False),)),
}
PIVOT_OFFSET = 28
PITCH = 30.0
PIXELS_PER_METER = 43.0
OVERSAMPLE = 2


def screen_heading(sector):
    angle = sector * pi / 4
    return atan2(cos(angle), sin(angle) / sin(radians(PITCH)))


def point_at(item, at):
    item.rotation_euler = (Vector(at) - item.location).to_track_quat("-Z", "Y").to_euler()


def configure_scene(output):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE_NEXT"
    scene.render.film_transparent = True
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.color_depth = "8"
    scene.render.filepath = str(output)
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    if hasattr(scene.eevee, "taa_render_samples"):
        scene.eevee.taa_render_samples = 8

    pitch = radians(PITCH)
    up = Vector((0, sin(pitch), cos(pitch)))
    center = up * (PIVOT_OFFSET / PIXELS_PER_METER)
    camera_data = bpy.data.cameras.new("Sprite orthographic")
    camera_data.type = "ORTHO"
    camera = bpy.data.objects.new(camera_data.name, camera_data)
    scene.collection.objects.link(camera)
    camera.location = center + Vector((0, -cos(pitch), sin(pitch))) * 7
    point_at(camera, center)
    scene.camera = camera

    for name, pos, energy, size in [
        ("Soft ceiling", (-2.0,-3.0,5.0), 610, 4.2),
        ("Side fill", (2.0,-1.8,2.4), 170, 3.4),
        ("Back fill", (1.1,2.25,3.8), 320, 3.8),
    ]:
        light = bpy.data.lights.new(name, "AREA")
        light.size = size
        light.energy = energy
        item = bpy.data.objects.new(name, light)
        scene.collection.objects.link(item)
        item.location = pos
        point_at(item, (0.0, 0.0, .9))
    return scene


def rgba_pixels(path, cell):
    img = bpy.data.images.load(str(path), check_existing=False)
    img.colorspace_settings.name = "Non-Color"
    size = cell * OVERSAMPLE
    pixels = np.empty(size * size * 4, dtype=np.float32)
    img.pixels.foreach_get(pixels)
    bpy.data.images.remove(img)
    sample = np.flipud(pixels.reshape(size, size, 4))
    blocks = sample.reshape(cell, OVERSAMPLE, cell, OVERSAMPLE, 4)
    alpha = blocks[..., 3].mean(axis=(1, 3))
    rgb = (blocks[..., :3] * blocks[..., 3:4]).mean(axis=(1, 3))
    rgb /= np.maximum(alpha[..., None], .001)
    # Stable tonal steps and a coverage mask preserve pixel clusters and avoid halos.
    rgb = np.rint(np.clip(rgb, 0, 1) * 40) / 40
    rgba = np.zeros((cell, cell, 4), dtype=np.uint8)
    visible = alpha >= .47
    rgba[visible, :3] = np.rint(rgb[visible] * 255).astype(np.uint8)
    rgba[visible, 3] = 255
    return rgba


def pixel_bounds(image, label):
    y, x = np.where(image[..., 3] != 0)
    if x.size < 240:
        raise ValueError(f"{label}: empty/incomplete sprite ({x.size} visible pixels)")
    if min(x.min(), y.min()) < 2 or max(x.max(), y.max()) >= image.shape[0] - 2:
        raise ValueError(f"{label}: artwork reaches cell border")
    return [int(x.min()), int(y.min()), int(x.max())+1, int(y.max())+1]


def write_png(path, rgba):
    def chunk(name, data):
        return struct.pack(">I", len(data)) + name + data + struct.pack(">I", zlib.crc32(name + data))

    height, width, _ = rgba.shape
    rows = b"".join(b"\x00" + row.tobytes() for row in rgba)
    path.write_bytes(b"\x89PNG\r\n\x1a\n" +
                     chunk(b"IHDR", struct.pack(">2I5B", width, height, 8, 6, 0, 0, 0)) +
                     chunk(b"IDAT", zlib.compress(rows, 9)) + chunk(b"IEND", b""))

def write_spriteframes(path, animations, pages, character):
    atlas_ids = {name: str(i + 1) for i, name in enumerate(pages)}
    sections = ['[gd_resource type="SpriteFrames" load_steps=%d format=3]' %
                (1 + len(pages) + sum(len(clip["cells"]) for clip in animations.values()))]
    for name, atlas_id in atlas_ids.items():
        sections.append(f'[ext_resource type="Texture2D" path="res://art/{character}/{name}.png" id="{atlas_id}"]')
    entries = []
    for name, clip in animations.items():
        frames = []
        size = clip["cell"]
        atlas = atlas_ids[clip["atlas"]]
        for i, (x, y) in enumerate(clip["cells"]):
            frame = f"{name}_{i}"
            sections.append(f'[sub_resource type="AtlasTexture" id="{frame}"]\n'
                            f'atlas = ExtResource("{atlas}")\nregion = Rect2({x}, {y}, {size}, {size})\n'
                            'filter_clip = true')
            frames.append(f'{{"duration": 1.0, "texture": SubResource("{frame}")}}')
        loop = str(clip["loop"]).lower()
        entries.append('{"frames": [%s], "loop": %s, "name": &"%s", "speed": %.1f}' %
                       (", ".join(frames), loop, name, clip["fps"]))
    points = {}
    for name, clip in animations.items():
        if "muzzle" in clip:
            x, y = clip["muzzle"]
            points[f'"{name}"'] = f'Vector2({x}, {y})'
    metadata = ", ".join(f"{key}: {value}" for key, value in points.items())
    sections.append("[resource]\nanimations = [" + ",\n".join(entries) + "]\nmetadata/muzzle = {" + metadata + "}")
    path.write_text("\n\n".join(sections) + "\n", encoding="utf-8", newline="\n")


def render_atlas(scene, page, frame_path, preview, output, animations, bounds, pages, clips, character):
    cell, variants = pages[page]
    prefix = character.capitalize()
    scene.render.resolution_x = cell * OVERSAMPLE
    scene.render.resolution_y = cell * OVERSAMPLE
    scene.camera.data.ortho_scale = cell / PIXELS_PER_METER
    root = bpy.data.objects["SpriteRoot"]
    rig = bpy.data.objects[prefix + "Rig"]
    weapon = [item for item in bpy.data.objects if item.name.startswith("Pistol ")]
    magazine = bpy.data.objects.get("Reload magazine")
    muzzle = bpy.data.objects.get("Muzzle")
    columns = len(variants) if preview else sum(clips[clip].frames for _, clip, _ in variants)
    sheet = np.zeros((cell * len(DIRECTIONS), cell * columns, 4), dtype=np.uint8)
    for sector, direction in enumerate(DIRECTIONS):
        root.rotation_euler.z = screen_heading(sector)
        x = 0
        y = sector * cell
        for variant, clip, armed in variants:
            settings = clips[clip]
            action = bpy.data.actions[prefix + "_" + clip]
            rig.animation_data.action = action
            rig.animation_data.action_slot = action.slots[0]
            for part in weapon:
                part.hide_render = not armed
            label = f"{variant}_{direction}"
            cells = []
            bounds[label] = []
            sample = 2 if clip.startswith("shoot") else settings.frames // 2 + 1
            if clip in ("death", "down_death", "down", "windup"):
                sample = settings.frames
            elif clip == "swing":
                sample = 1
            frame_numbers = [sample] if preview else range(1, settings.frames + 1)
            muzzle_offset = None
            for frame in frame_numbers:
                if magazine is not None:
                    magazine.hide_render = not (clip.startswith("reload") and 4 <= frame <= 8)
                scene.frame_set(frame)
                if clip.startswith("shoot") and frame == 1:
                    point = world_to_camera_view(scene, scene.camera, muzzle.matrix_world.translation)
                    muzzle_offset = [round(point.x * cell - cell / 2, 1),
                                     round((.5 - point.y) * cell - PIVOT_OFFSET, 1)]
                frame_path.unlink(missing_ok=True)
                result = bpy.ops.render.render(write_still=True)
                if "FINISHED" not in result or not frame_path.is_file():
                    raise RuntimeError(f"{label} {frame}: no frame was exported")
                pixels = rgba_pixels(frame_path, cell)
                bounds[label].append(pixel_bounds(pixels, f"{label} {frame}"))
                sheet[y:y+cell, x:x+cell] = pixels
                cells.append([x, y])
                x += cell
            animations[label] = {"fps": settings.fps, "loop": settings.loop, "atlas": page,
                                 "cell": cell, "cells": cells}
            if muzzle_offset is not None:
                animations[label]["muzzle"] = muzzle_offset
            print(f"Checked {label}: {len(cells)} frames", flush=True)

    atlas = output / (f"preview-{page}.png" if preview else f"{page}.png")
    write_png(atlas, sheet)
    print(f"Saved {atlas}", flush=True)
    return atlas


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--work", type=Path, required=True)
    parser.add_argument("--preview", action="store_true", help="Render one sample per clip and direction")
    parser.add_argument("--character", choices=("survivor", "creature"), default="survivor")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    args.output.mkdir(parents=True, exist_ok=True)
    args.work.mkdir(parents=True, exist_ok=True)
    frame_path = (args.work / "frame.png").resolve()
    scene = configure_scene(frame_path)
    animations = {}
    bounds = {}
    atlases = {}
    pages, clips = (CREATURE_PAGES, CREATURE_CLIPS) if args.character == "creature" else (PAGES, CLIPS)
    for page in pages:
        atlas = render_atlas(scene, page, frame_path, args.preview, args.output, animations, bounds,
                             pages, clips, args.character)
        size = pages[page][0]
        atlases[page] = {"cell": [size, size], "pivot": [size // 2, size // 2 + PIVOT_OFFSET],
                        "sha256": hashlib.sha256(atlas.read_bytes()).hexdigest()}
    if not args.preview:
        manifest = {"pitch": PITCH, "pixels_per_meter": PIXELS_PER_METER,
                    "directions": list(DIRECTIONS), "atlases": atlases, "animations": animations}
        metadata = "\n".join(f"    {json.dumps(key)}: {json.dumps(value)}{',' if i < len(animations) - 1 else ''}"
                             for i, (key, value) in enumerate(animations.items()))
        header = json.dumps({key: value for key, value in manifest.items() if key != "animations"}, indent=2)
        (args.output / f"{args.character}.json").write_text(header[:-2] + ',\n  "animations": {\n' +
                                                   metadata + "\n  }\n}\n", encoding="utf-8", newline="\n")
        write_spriteframes(args.output / f"{args.character}_frames.tres", animations, pages, args.character)
    (args.work / "bounds.json").write_text(json.dumps(bounds), encoding="utf-8")


if __name__ == "__main__":
    main()
