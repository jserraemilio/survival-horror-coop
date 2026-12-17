"""Build the editable survivor from the pinned MPFB and Quaternius source files."""

import argparse
from math import cos, pi
from pathlib import Path
import sys

import bpy
from mathutils import Matrix, Vector

from bl_ext.user_default.mpfb.services.humanservice import HumanService
from bl_ext.user_default.mpfb.services.targetservice import TargetService


CLIPS = {
    "idle": ("Idle_Loop", 4),
    "walk": ("Walk_Loop", 8),
    "aim": ("Pistol_Aim_Neutral", 4),
    "aim_walk": ("Walk_Loop", 8),
}
UPPER = ("spine", "neck", "head", "clavicle", "upperarm", "lowerarm",
         "hand", "index", "middle", "pinky", "ring", "thumb")


def linear(rgb):
    return [c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4 for c in rgb]


def worn_material(name, dark, light, texture=None, image_weight=.23, scale=19):
    material = bpy.data.materials.new(name)
    material.diffuse_color = (*linear(light), 1)
    material.use_nodes = True
    nodes = material.node_tree.nodes
    links = material.node_tree.links
    surface = nodes.get("Principled BSDF")
    surface.inputs["Roughness"].default_value = .88
    surface.inputs["Specular IOR Level"].default_value = .22
    coordinates = nodes.new("ShaderNodeTexCoord")
    noise = nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = scale
    noise.inputs["Detail"].default_value = 2.7
    links.new(coordinates.outputs["Generated"], noise.inputs["Vector"])
    colors = nodes.new("ShaderNodeValToRGB")
    colors.color_ramp.elements[0].position = .26
    colors.color_ramp.elements[0].color = (*linear(dark), 1)
    colors.color_ramp.elements[1].position = .78
    colors.color_ramp.elements[1].color = (*linear(light), 1)
    links.new(noise.outputs["Fac"], colors.inputs["Fac"])
    output = colors.outputs["Color"]
    if texture:
        image = nodes.new("ShaderNodeTexImage")
        image.image = bpy.data.images.load(str(texture), check_existing=True)
        gray = nodes.new("ShaderNodeRGBToBW")
        links.new(image.outputs["Color"], gray.inputs[0])
        preserve_seams = nodes.new("ShaderNodeMapRange")
        preserve_seams.inputs["From Max"].default_value = .52
        preserve_seams.inputs["To Min"].default_value = .40
        preserve_seams.inputs["To Max"].default_value = 1.36
        links.new(gray.outputs[0], preserve_seams.inputs[0])
        mul = nodes.new("ShaderNodeMixRGB")
        mul.blend_type = "MULTIPLY"
        mul.inputs[0].default_value = image_weight
        links.new(output, mul.inputs[1])
        links.new(preserve_seams.outputs[0], mul.inputs[2])
        output = mul.outputs[0]
    links.new(output, surface.inputs["Base Color"])
    return material


def attach(item, rig, bone):
    transform = item.matrix_world.copy()
    item.parent = rig
    item.parent_type = "BONE"
    item.parent_bone = bone
    bpy.context.view_layer.update()
    item.matrix_world = transform
    return item


def rounded(name, center, size, material, bevel=.012):
    bpy.ops.mesh.primitive_cube_add(size=1, location=center)
    item = bpy.context.object
    item.name = name
    item.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    modifier = item.modifiers.new("Soft edges", "BEVEL")
    modifier.width = bevel
    modifier.segments = 3
    item.modifiers.new("Weighted corner normals", "WEIGHTED_NORMAL")
    item.data.materials.append(material)
    bpy.context.view_layer.update()
    return item


def webbing(name, points, width, material):
    vertices = [(x + sign * width / 2, y, z) for x, y, z in points for sign in (-1, 1)]
    faces = [(i, i + 1, i + 3, i + 2) for i in range(0, len(vertices) - 2, 2)]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    strap = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(strap)
    strap.data.materials.append(material)
    modifier = strap.modifiers.new("Canvas thickness", "SOLIDIFY")
    modifier.thickness = .004
    bpy.context.view_layer.update()
    return strap


def dress(rig, human, assets):
    suit = assets / "clothes/male_casualsuit05"
    boots = assets / "clothes/shoes03"
    hair = assets / "hair/short01"

    def add_clothes(folder, kind):
        return HumanService.add_mhclo_asset(
            str(folder / f"{folder.name}.mhclo"), human, asset_type=kind,
            material_type="GAMEENGINE", subdiv_levels=1,
        )

    clothing = add_clothes(suit, "Clothes")
    shoes = add_clothes(boots, "Clothes")
    hairstyle = add_clothes(hair, "Hair")
    jacket = worn_material("Faded olive canvas", (.22,.23,.17), (.48,.49,.35),
                           suit / "male_casualsuit05_diffuse.png", .84, 23)
    trousers = worn_material("Washed charcoal denim", (.115,.125,.133), (.29,.31,.32),
                             suit / "male_casualsuit05_diffuse.png", .80, 18)
    clothing.data.materials.clear()
    clothing.data.materials.append(jacket)
    clothing.data.materials.append(trousers)
    # The source mesh includes separate upper and lower pieces with a common atlas.
    for polygon in clothing.data.polygons:
        polygon.material_index = int(polygon.center.z < .965)
    leather = worn_material("Worn black leather", (.10,.082,.071), (.26,.23,.195),
                            boots / "shoes03_diffuse.png", .55, 24)
    shoes.data.materials.clear()
    shoes.data.materials.append(leather)
    # Retain the CC0 scalp texture and its original hairline alpha.
    for surface in hairstyle.data.materials:
        if surface and surface.use_nodes:
            for node in surface.node_tree.nodes:
                if node.type == "BSDF_PRINCIPLED":
                    node.inputs["Roughness"].default_value = .88

    skin = assets / "skins/middleage_caucasian_male/middleage_caucasian_male.mhmat"
    HumanService.set_character_skin(str(skin), human, skin_type="GAMEENGINE")
    for surface in human.data.materials:
        if surface and surface.use_nodes:
            for node in surface.node_tree.nodes:
                if node.type == "BSDF_PRINCIPLED":
                    node.inputs["Roughness"].default_value = .8
                    color = node.inputs["Base Color"]
                    if color.is_linked:
                        tree = surface.node_tree
                        input_color = color.links[0].from_socket
                        tint = tree.nodes.new("ShaderNodeHueSaturation")
                        tint.inputs["Saturation"].default_value = .82
                        tint.inputs["Value"].default_value = .86
                        tree.links.new(input_color, tint.inputs["Color"])
                        tree.links.new(tint.outputs[0], color)

    canvas = worn_material("Russet pack", (.245,.15,.105), (.44,.31,.225), scale=16)
    trim = worn_material("Oiled tan webbing", (.22,.17,.115), (.43,.36,.25), scale=19)
    metal = worn_material("Tarnished brass", (.25,.205,.135), (.54,.46,.31))
    scarf = worn_material("Faded brick cotton", (.24,.111,.095), (.435,.225,.173))
    for name, pos, size, material, bevel in [
        ("Canvas rucksack", (0,.181,1.235), (.275,.153,.326), canvas,.044),
        ("Rucksack lid", (0,.212,1.351), (.257,.126,.100), canvas,.026),
        ("Rucksack pocket", (.04,.256,1.186), (.137,.047,.142), canvas,.019),
        ("Zip tab", (.097,.281,1.224), (.015,.009,.023), metal,.003),
        ("Neckerchief fold", (0,-.093,1.453), (.119,.104,.047), scarf,.024),
        ("Neckerchief knot", (.033,-.139,1.417), (.058,.027,.077), scarf,.015),
    ]:
        attach(rounded(name, pos, size, material, bevel), rig, "spine_03")
    for side in (-1, 1):
        x = side * .108
        strap = webbing("Shoulder webbing", [(x,.242,1.26), (x,.246,1.382),
            (x,.104,1.46), (x,-.045,1.455), (x,-.153,1.349), (x,-.152,1.222),
            (x,-.092,1.14)], .028, trim)
        attach(strap, rig, "spine_03")
        clasp = rounded("Shoulder clasp", (x,-.157,1.304), (.038,.012,.024), metal,.004)
        attach(clasp, rig, "spine_03")
        pocket = rounded("Cargo pocket", (side*.213,-.032,.689), (.053,.105,.136), trousers,.019)
        attach(pocket, rig, "thigh_l" if side > 0 else "thigh_r")
    return shoes


def import_reference(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(path))
    imported = set(bpy.data.objects) - before
    src = next(item for item in imported if item.type == "ARMATURE")
    for track in list(src.animation_data.nla_tracks):
        src.animation_data.nla_tracks.remove(track)
    for item in imported - {src}:
        bpy.data.objects.remove(item, do_unlink=True)
    return src


def select_action(src, action, proportion):
    src.animation_data.action = action
    src.animation_data.action_slot = action.slots[0]
    start, end = action.frame_range
    frame = start + (end - start) * proportion
    bpy.context.scene.frame_set(int(frame), subframe=frame-int(frame))


def make_retarget_map(source, rig):
    mapping = []
    chains = {
        "upperarm": "lowerarm", "lowerarm": "hand", "hand": "middle_01",
        "thigh": "calf", "calf": "foot", "foot": "ball",
    }
    for target in rig.pose.bones:
        donor = source.pose.bones.get("Head" if target.name == "head" else target.name)
        if donor is None:
            continue
        donor_rest = donor.bone.matrix_local.to_quaternion()
        target_rest = target.bone.matrix_local.to_quaternion()
        align = Matrix.Identity(3).to_quaternion()
        if target.name[:-2] in chains:
            link = chains[target.name[:-2]] + target.name[-2:]
            limb = rig.data.bones[link].head_local - target.bone.head_local
            reference = source.data.bones[link].head_local - donor.bone.head_local
            align = limb.rotation_difference(reference)
        elif target.name.startswith(("index_", "middle_", "ring_", "pinky_", "thumb_")):
            align = (target.bone.tail_local - target.bone.head_local).rotation_difference(
                donor.bone.tail_local - donor.bone.head_local)
        mapping.append((target, donor.name, donor_rest.inverted() @ align @ target_rest))
    return mapping


def bake(rig, source, shoes):
    scene = bpy.context.scene
    action_by_name = {original: bpy.data.actions[original] for original, _ in CLIPS.values()}
    mapping = make_retarget_map(source, rig)
    actions = {}
    for clip, (original, count) in CLIPS.items():
        pose = bpy.data.actions.new("Survivor_" + clip)
        pose.use_fake_user = True
        actions[clip] = pose
        rig.animation_data_clear()
        rig.location = (0, 0, 0)
        rig.animation_data_create().action = pose
        for frame in range(count):
            if clip == "aim_walk":
                select_action(source, action_by_name["Pistol_Aim_Neutral"], .68)
                upper_pose = {bone.name: bone.matrix.to_quaternion() for bone in source.pose.bones}
            select_action(source, action_by_name[original], .68 if clip == "aim" else frame / count)
            for target in rig.pose.bones:
                target.rotation_mode = "QUATERNION"
                target.matrix_basis = Matrix.Identity(4)
            rig.location = (0, 0, 0)
            bpy.context.view_layer.update()
            for target, name, correction in mapping:
                donor = source.pose.bones[name]
                orientation = donor.matrix.to_quaternion()
                if clip == "aim_walk" and target.name.startswith(UPPER):
                    orientation = upper_pose[name]
                goal = orientation @ correction
                parent = target.parent
                local_rest = parent.bone.matrix_local.inverted() @ target.bone.matrix_local
                rest_in_pose = (parent.matrix @ local_rest).to_quaternion()
                target.rotation_quaternion = rest_in_pose.inverted() @ goal
                bpy.context.view_layer.update()
            depsgraph = bpy.context.evaluated_depsgraph_get()
            mesh = shoes.evaluated_get(depsgraph)
            floor = min((mesh.matrix_world @ v.co).z for v in mesh.data.vertices)
            rig.location.z = -floor
            if clip == "aim":
                rig.location.z += .004 * (1.0 - cos(2 * pi * frame / count))
            for target, _, _ in mapping:
                target.keyframe_insert(data_path="rotation_quaternion", frame=frame + 1, group=target.name)
            rig.keyframe_insert(data_path="location", frame=frame + 1)
        print(f"Baked {clip}: {count} frames from {original}", flush=True)
    bpy.data.objects.remove(source, do_unlink=True)
    for action in list(bpy.data.actions):
        if not action.name.startswith("Survivor_"):
            bpy.data.actions.remove(action)
    rig.animation_data.action = actions["idle"]
    scene.frame_set(1)


def build_weapon(rig):
    steel = worn_material("Dull gunmetal", (.13,.142,.146), (.32,.35,.36), scale=12)
    polymer = worn_material("Charcoal grip", (.077,.08,.08), (.21,.21,.205), scale=14)
    # Position verified against the baked firing stance and rotated only by the sprite root.
    attach(rounded("Pistol upper", (-.062,-.624,1.299), (.034,.182,.042), steel,.006), rig, "hand_r")
    attach(rounded("Pistol grip", (-.062,-.572,1.254), (.031,.071,.085), polymer,.007), rig, "hand_r")
    attach(rounded("Pistol sight", (-.062,-.676,1.326), (.018,.019,.012), steel,.003), rig, "hand_r")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--vendor", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    args.vendor = args.vendor.resolve()

    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    macro = TargetService.get_default_macro_info_dict()
    macro.update(gender=1.0, age=.56, muscle=.56, weight=.46)
    human = HumanService.create_human(macro_detail_dict=macro)
    rig = HumanService.add_builtin_rig(human, "game_engine")
    rig.name = "SurvivorRig"
    for polygon in human.data.polygons:
        polygon.use_smooth = True
    shoes = dress(rig, human, args.vendor / "mh-system")
    source = import_reference(args.vendor / "Universal Animation Library[Standard]/Unreal-Godot/UAL1_Standard.glb")
    bake(rig, source, shoes)

    rig.animation_data.action = bpy.data.actions["Survivor_aim"]
    bpy.context.scene.frame_set(1)
    build_weapon(rig)
    rig.animation_data.action = bpy.data.actions["Survivor_idle"]
    bpy.context.scene.frame_set(1)
    root = bpy.data.objects.new("SpriteRoot", None)
    bpy.context.collection.objects.link(root)
    rig.parent = root
    bpy.context.preferences.filepaths.save_version = 0
    bpy.data.orphans_purge(do_recursive=True)
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=str(args.output.resolve()), compress=True)


if __name__ == "__main__":
    main()
