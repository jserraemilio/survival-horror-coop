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
from mathutils import Vector


DIRECTIONS = ("e", "se", "s", "sw", "w", "nw", "n", "ne")
CLIPS = {"idle": (4, 3.0), "walk": (8, 8.0), "aim": (4, 4.0), "aim_walk": (8, 8.0)}
CELL = 96
PIVOT = (48, 76)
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
    scene.render.resolution_x = CELL * OVERSAMPLE
    scene.render.resolution_y = CELL * OVERSAMPLE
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
    center = up * ((PIVOT[1] - CELL / 2) / PIXELS_PER_METER)
    camera_data = bpy.data.cameras.new("Sprite orthographic")
    camera_data.type = "ORTHO"
    camera_data.ortho_scale = CELL / PIXELS_PER_METER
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


def rgba_pixels(path):
    img = bpy.data.images.load(str(path), check_existing=False)
    img.colorspace_settings.name = "Non-Color"
    size = CELL * OVERSAMPLE
    pixels = np.empty(size * size * 4, dtype=np.float32)
    img.pixels.foreach_get(pixels)
    bpy.data.images.remove(img)
    sample = np.flipud(pixels.reshape(size, size, 4))
    blocks = sample.reshape(CELL, OVERSAMPLE, CELL, OVERSAMPLE, 4)
    alpha = blocks[..., 3].mean(axis=(1, 3))
    rgb = (blocks[..., :3] * blocks[..., 3:4]).mean(axis=(1, 3))
    rgb /= np.maximum(alpha[..., None], .001)
    # Stable tonal steps and a coverage mask preserve pixel clusters and avoid halos.
    rgb = np.rint(np.clip(rgb, 0, 1) * 40) / 40
    rgba = np.zeros((CELL, CELL, 4), dtype=np.uint8)
    visible = alpha >= .47
    rgba[visible, :3] = np.rint(rgb[visible] * 255).astype(np.uint8)
    rgba[visible, 3] = 255
    return rgba


def pixel_bounds(image, label):
    y, x = np.where(image[..., 3] != 0)
    if x.size < 240:
        raise ValueError(f"{label}: empty/incomplete sprite ({x.size} visible pixels)")
    if min(x.min(), y.min()) < 2 or max(x.max(), y.max()) >= CELL - 2:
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


def write_spriteframes(path, animations):
    sections = ['[gd_resource type="SpriteFrames" load_steps=%d format=3]' %
                (2 + sum(len(clip["cells"]) for clip in animations.values())),
                '[ext_resource type="Texture2D" path="res://art/survivor/survivor.png" id="1"]']
    entries = []
    for name, clip in animations.items():
        frames = []
        for i, (x, y) in enumerate(clip["cells"]):
            frame = f"{name}_{i}"
            sections.append(f'[sub_resource type="AtlasTexture" id="{frame}"]\n'
                            f'atlas = ExtResource("1")\nregion = Rect2({x}, {y}, {CELL}, {CELL})\n'
                            'filter_clip = true')
            frames.append(f'{{"duration": 1.0, "texture": SubResource("{frame}")}}')
        entries.append('{"frames": [%s], "loop": true, "name": &"%s", "speed": %.1f}' %
                       (", ".join(frames), name, clip["fps"]))
    sections.append("[resource]\nanimations = [" + ",\n".join(entries) + "]")
    path.write_text("\n\n".join(sections) + "\n", encoding="utf-8", newline="\n")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--work", type=Path, required=True)
    parser.add_argument("--preview", action="store_true", help="Render one sample per clip and direction")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    args.output.mkdir(parents=True, exist_ok=True)
    args.work.mkdir(parents=True, exist_ok=True)
    frame_path = (args.work / "frame.png").resolve()
    scene = configure_scene(frame_path)
    root = bpy.data.objects["SpriteRoot"]
    rig = bpy.data.objects["SurvivorRig"]
    weapon = [item for item in bpy.data.objects if item.name.startswith("Pistol ")]
    animations = {}
    bounds = {}
    widths = {clip: 1 if args.preview else settings[0] for clip, settings in CLIPS.items()}
    sheet = np.zeros((CELL * len(DIRECTIONS), CELL * sum(widths.values()), 4), dtype=np.uint8)
    for sector, direction in enumerate(DIRECTIONS):
        root.rotation_euler.z = screen_heading(sector)
        x = 0
        y = sector * CELL
        for clip, (_, fps) in CLIPS.items():
            action = bpy.data.actions["Survivor_" + clip]
            rig.animation_data.action = action
            rig.animation_data.action_slot = action.slots[0]
            for part in weapon:
                part.hide_render = not clip.startswith("aim")
            label = f"{clip}_{direction}"
            cells = []
            bounds[label] = []
            count = widths[clip]
            for frame in range(count):
                scene.frame_set(frame + 1)
                frame_path.unlink(missing_ok=True)
                result = bpy.ops.render.render(write_still=True)
                if "FINISHED" not in result or not frame_path.is_file():
                    raise RuntimeError(f"{label} {frame + 1}: no frame was exported")
                pixels = rgba_pixels(frame_path)
                bounds[label].append(pixel_bounds(pixels, f"{label} {frame + 1}"))
                sheet[y:y+CELL, x:x+CELL] = pixels
                cells.append([x, y])
                x += CELL
            animations[label] = {"fps": fps, "cells": cells}
            print(f"Checked {label}: {count} frames", flush=True)

    atlas = args.output / ("preview.png" if args.preview else "survivor.png")
    write_png(atlas, sheet)
    if not args.preview:
        digest = hashlib.sha256(atlas.read_bytes()).hexdigest()
        manifest = {"cell": [CELL, CELL], "pivot": PIVOT, "pitch": PITCH,
                    "pixels_per_meter": PIXELS_PER_METER, "directions": list(DIRECTIONS),
                    "sha256": digest, "animations": animations}
        (args.output / "survivor.json").write_text(json.dumps(manifest, separators=(",", ":")) +
                                                  "\n", encoding="utf-8", newline="\n")
        write_spriteframes(args.output / "survivor_frames.tres", animations)
    (args.work / "bounds.json").write_text(json.dumps(bounds), encoding="utf-8")
    print(f"Saved {atlas}", flush=True)


if __name__ == "__main__":
    main()
