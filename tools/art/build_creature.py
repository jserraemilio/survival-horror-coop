"""Build the editable infected civilian from the pinned CC0 source files."""

import argparse
from math import sin, pi
from pathlib import Path
import sys

import bmesh
import bpy
from mathutils import Matrix, Quaternion

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_survivor import (HumanService, TargetService, import_reference, make_retarget_map,
                            linear, pose_orientation, select_action, worn_material)
from creature_clips import CLIPS, SCRATCH_SAMPLES, DEATH_SAMPLES


def infection_material(skin, palette):
    shader = skin.node_tree
    surface = shader.nodes.get("Principled BSDF")
    base = surface.inputs["Base Color"]
    tint = shader.nodes.new("ShaderNodeHueSaturation")
    shader.links.new(base.links[0].from_socket, tint.inputs["Color"])
    tint.inputs["Saturation"].default_value = .35
    tint.inputs["Value"].default_value = 1.02
    coords = shader.nodes.new("ShaderNodeTexCoord")
    mottling = shader.nodes.new("ShaderNodeTexNoise")
    mottling.inputs["Scale"].default_value = 23.0
    mottling.inputs["Detail"].default_value = 4.0
    shader.links.new(coords.outputs["Generated"], mottling.inputs["Vector"])
    lesions = shader.nodes.new("ShaderNodeValToRGB")
    ramp = lesions.color_ramp
    ramp.elements[0].position = .26
    ramp.elements[0].color = (*linear(palette[0]), 1)
    ramp.elements[1].position = .69
    ramp.elements[1].color = (*linear(palette[2]), 1)
    ramp.elements.new(.50).color = (*linear(palette[1]), 1)
    shader.links.new(mottling.outputs["Fac"], lesions.inputs["Fac"])
    mix = shader.nodes.new("ShaderNodeMixRGB")
    mix.inputs[0].default_value = .75
    shader.links.new(tint.outputs[0], mix.inputs[1])
    shader.links.new(lesions.outputs["Color"], mix.inputs[2])
    shader.links.new(mix.outputs[0], base)
    surface.inputs["Roughness"].default_value = .82


def torn_sleeve(clothes, human, rig):
    # Cut across the right forearm in rest space and reveal the skin formerly
    # hidden by the garment. The irregular edge also changes the silhouette.
    wrist = rig.data.bones["hand_r"].head_local
    elbow = rig.data.bones["lowerarm_r"].head_local
    down_arm = wrist - elbow

    def along_forearm(co):
        return (co - elbow).dot(down_arm) / down_arm.length_squared

    def cut(co):
        return .43 + .085 * sin(154 * co.y + 83 * co.z)

    mesh = bmesh.new()
    mesh.from_mesh(clothes.data)
    removed = [face for face in mesh.faces if (co := face.calc_center_median()).x < -.38
               and along_forearm(co) > cut(co)]
    if not removed:
        raise ValueError("No sleeve faces found to tear")
    bmesh.ops.delete(mesh, geom=removed, context="FACES")
    mesh.to_mesh(clothes.data)
    mesh.free()
    mask = next(m for m in human.modifiers if m.type == "MASK" and m.name != "Hide helpers")
    group = human.vertex_groups[mask.vertex_group]
    group.remove([v.index for v in human.data.vertices if v.co.x < -.38
                  and .24 < along_forearm(v.co) < 1.13])


def dress(rig, human, assets):
    suit = assets / "clothes/male_casualsuit03"
    shoes_path = assets / "clothes/shoes04"
    hair_path = assets / "hair/short02"

    def add(folder, kind):
        return HumanService.add_mhclo_asset(
            str(folder / f"{folder.name}.mhclo"), human, asset_type=kind,
            material_type="GAMEENGINE", subdiv_levels=1,
        )

    clothing = add(suit, "Clothes")
    torn_sleeve(clothing, human, rig)
    shoes = add(shoes_path, "Clothes")
    hair = add(hair_path, "Hair")
    shirt = worn_material("Dusty smoke-blue cotton", (.19,.23,.23), (.43,.47,.45),
                          suit / "male_casualsuit03_diffuse.png", .88, 9)
    denim = worn_material("Faded umber trousers", (.135,.115,.09), (.32,.28,.234),
                          suit / "male_casualsuit03_diffuse.png", .75, 12)
    stain = worn_material("Rust-brown dirt and abrasion", (.12,.085,.075), (.34,.225,.173),
                          suit / "male_casualsuit03_diffuse.png", .72, 31)
    frayed = worn_material("Bare cotton at torn edge", (.30,.30,.253), (.57,.54,.42), scale=34)
    clothing.data.materials.clear()
    for material in (shirt, denim, stain, frayed):
        clothing.data.materials.append(material)
    sleeve = rig.data.bones["hand_r"].head_local - rig.data.bones["lowerarm_r"].head_local
    for polygon in clothing.data.polygons:
        x, y, z = polygon.center
        arm = (polygon.center - rig.data.bones["lowerarm_r"].head_local).dot(sleeve) / sleeve.length_squared
        if x < -.38 and .29 < arm < .60:
            polygon.material_index = 3
        elif ((x > .02 and y < -.065 and .99 < z < 1.26 and sin(26*x + 47*z + 8*y) > -.2)
              or (-.17 < x < -.065 and y < -.02 and .43 < z < .58 and sin(36*z + 19*x) > 0.0)):
            polygon.material_index = 2
        else:
            polygon.material_index = int(z < .94 and abs(x) < .24)
    shoes.data.materials.clear()
    shoes.data.materials.append(worn_material("Scuffed dress leather", (.08,.071,.061), (.27,.239,.20),
                                                  shoes_path / "shoes04_diffuse.png", .59, 22))
    for material in hair.data.materials:
        if material and material.use_nodes:
            surface = material.node_tree.nodes.get("Principled BSDF")
            if surface:
                surface.inputs["Roughness"].default_value = .92

    skin = assets / "skins/middleage_caucasian_male/middleage_caucasian_male.mhmat"
    HumanService.set_character_skin(str(skin), human, skin_type="GAMEENGINE")
    infection_material(human.data.materials[0], ((.27,.20,.205), (.53,.53,.465), (.74,.73,.60)))
    return shoes


def bake(rig, library1, library2, shoes):
    scene = bpy.context.scene
    action_by_name = {clip.source: bpy.data.actions[clip.source] for clip in CLIPS.values()}
    maps = {source: make_retarget_map(source, rig) for source in (library1, library2)}
    idle = action_by_name["Zombie_Idle_Loop"]
    select_action(library2, idle, .10)
    idle_pose = {bone.name: bone.matrix.to_quaternion() for bone in library2.pose.bones}
    body_parts = [obj for obj in scene.objects if obj.type == "MESH"]

    for clip, settings in CLIPS.items():
        falling = clip == "death"
        source = library2 if settings.source.startswith("Zombie_") else library1
        action = action_by_name[settings.source]
        mapping = maps[source]
        baked = bpy.data.actions.new("Creature_" + clip)
        baked.use_fake_user = True
        rig.animation_data_clear()
        rig.animation_data_create().action = baked
        for frame in range(settings.frames):
            t = frame / (settings.frames if settings.loop else settings.frames - 1)
            if clip in SCRATCH_SAMPLES:
                t = SCRATCH_SAMPLES[clip][frame]
            elif falling:
                t = DEATH_SAMPLES[frame]
            select_action(source, action, t)
            for target in rig.pose.bones:
                target.rotation_mode = "QUATERNION"
                target.matrix_basis = Matrix.Identity(4)
            rig.location = (0, 0, 0)
            bpy.context.view_layer.update()
            for target, name, correction in mapping:
                orientation = source.pose.bones[name].matrix.to_quaternion()
                if clip == "hurt":
                    weight = .75 * max(0.0, sin(pi * t)) ** .65
                    orientation = idle_pose[name].slerp(orientation, weight)
                elif falling:
                    orientation = idle_pose[name].slerp(orientation, min(1.0, t * 5.0))
                goal = orientation @ correction
                if clip in ("idle", "walk", "hurt"):
                    # Keep the head readable from the orthographic front while the
                    # pelvis and dropped shoulder preserve the asymmetric hunch.
                    lift = {"spine_01": -.11, "spine_02": -.15, "spine_03": -.18,
                            "neck_01": -.24, "head": -.31}.get(target.name, 0.0)
                    if lift:
                        goal = Quaternion((1, 0, 0), lift) @ goal
                elif falling:
                    settle = min(1.0, max(0.0, (t - .33) / .32))
                    roll = {"upperarm_l": ((0, 0, 1), .27), "lowerarm_l": ((1, 0, 0), -.34),
                            "thigh_r": ((0, 1, 0), .13), "calf_r": ((0, 1, 0), -.18)}
                    if target.name in roll:
                        axis, angle = roll[target.name]
                        goal = Quaternion(axis, angle * settle) @ goal
                pose_orientation(target, goal)
            pelvis = source.pose.bones["pelvis"]
            shift = pelvis.head - pelvis.bone.head_local
            if falling:
                rig.location.x = shift.x * .87
                rig.location.y = shift.y * .87
                depsgraph = bpy.context.evaluated_depsgraph_get()
                floor = min((obj.matrix_world @ vertex.co).z
                            for part in body_parts for obj in [part.evaluated_get(depsgraph)]
                            for vertex in obj.data.vertices)
            else:
                obj = shoes.evaluated_get(bpy.context.evaluated_depsgraph_get())
                floor = min((obj.matrix_world @ vertex.co).z for vertex in obj.data.vertices)
            rig.location.z = -floor
            for target, _, _ in mapping:
                target.keyframe_insert(data_path="rotation_quaternion", frame=frame + 1, group=target.name)
            rig.keyframe_insert(data_path="location", frame=frame + 1)
        print(f"Baked {clip}: {settings.frames} frames from {settings.source}", flush=True)

    for source in (library1, library2):
        bpy.data.objects.remove(source, do_unlink=True)
    for action in list(bpy.data.actions):
        if not action.name.startswith("Creature_"):
            bpy.data.actions.remove(action)
    rig.animation_data.action = bpy.data.actions["Creature_idle"]
    scene.frame_set(1)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--vendor", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    args.vendor = args.vendor.resolve()
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    macro = TargetService.get_default_macro_info_dict()
    macro.update(gender=1.0, age=.68, muscle=.30, weight=.37)
    human = HumanService.create_human(macro_detail_dict=macro)
    rig = HumanService.add_builtin_rig(human, "game_engine")
    rig.name = "CreatureRig"
    for polygon in human.data.polygons:
        polygon.use_smooth = True
    shoes = dress(rig, human, args.vendor / "mh-system")
    one = import_reference(args.vendor / "Universal Animation Library[Standard]/Unreal-Godot/UAL1_Standard.glb")
    two = import_reference(args.vendor / "Universal Animation Library 2[Standard]/Unreal-Godot/UAL2_Standard.glb")
    bake(rig, one, two, shoes)
    root = bpy.data.objects.new("SpriteRoot", None)
    bpy.context.collection.objects.link(root)
    rig.parent = root
    bpy.context.preferences.filepaths.save_version = 0
    bpy.data.orphans_purge(do_recursive=True)
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=str(args.output.resolve()), compress=True)


if __name__ == "__main__":
    main()
