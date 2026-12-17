"""Build the editable survivor from the pinned MPFB and Quaternius source files."""

import argparse
from math import atan2, cos, pi, sin, sqrt
from pathlib import Path
import sys

import bpy
from mathutils import Matrix, Quaternion, Vector

from bl_ext.user_default.mpfb.services.humanservice import HumanService
from bl_ext.user_default.mpfb.services.targetservice import TargetService


sys.path.insert(0, str(Path(__file__).resolve().parent))
from survivor_clips import CLIPS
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


def pose_orientation(bone, goal):
    parent = bone.parent
    local_rest = parent.bone.matrix_local.inverted() @ bone.bone.matrix_local
    rest_in_pose = (parent.matrix @ local_rest).to_quaternion()
    bone.rotation_quaternion = rest_in_pose.inverted() @ goal
    bpy.context.view_layer.update()


def set_static_stance(rig, width, stagger, extension):
    bones = rig.pose.bones
    center = (bones["foot_l"].head + bones["foot_r"].head) / 2
    forward = Vector((0, -1, 0))
    for side in ("l", "r"):
        thigh, calf, foot = (bones[f"{joint}_{side}"] for joint in ("thigh", "calf", "foot"))
        hip = thigh.head.copy()
        ankle = foot.head.copy()
        ankle.x = center.x + (ankle.x - center.x) * width
        ankle.y = center.y + (ankle.y - center.y) * stagger

        # Set the extension independently of the stance width. Let the knee bend
        # forward so closing the stance cannot push the knee out to the side.
        distance = (thigh.length + calf.length) * extension
        ankle.z = hip.z - sqrt(distance**2 - (ankle.xy - hip.xy).length_squared)
        axis = (ankle - hip).normalized()
        bend = (forward - axis * forward.dot(axis)).normalized()
        along = (thigh.length**2 - calf.length**2 + distance**2) / (2 * distance)
        offset = sqrt(thigh.length**2 - along**2)
        knee_goal = hip + axis * along + bend * offset

        foot_forward = foot.tail - foot.head
        toe_angle = atan2(foot_forward.x, -foot_forward.y)
        toe_out = max(-.19, min(.19, toe_angle))
        foot_goal = Quaternion((0, 0, 1), toe_out - toe_angle) @ foot.matrix.to_quaternion()
        pose_orientation(thigh, (thigh.tail - hip).rotation_difference(knee_goal - hip)
                         @ thigh.matrix.to_quaternion())
        pose_orientation(calf, (calf.tail - calf.head).rotation_difference(ankle - calf.head)
                         @ calf.matrix.to_quaternion())
        pose_orientation(foot, foot_goal)


def bake(rig, source, shoes):
    scene = bpy.context.scene
    action_by_name = {clip.source: bpy.data.actions[clip.source] for clip in CLIPS.values()}
    mapping = make_retarget_map(source, rig)
    actions = {}
    body_parts = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
    down_pose = {}
    for clip, (original, count, _, loop) in CLIPS.items():
        pose = bpy.data.actions.new("Survivor_" + clip)
        pose.use_fake_user = True
        actions[clip] = pose
        rig.animation_data_clear()
        rig.location = (0, 0, 0)
        rig.animation_data_create().action = pose
        for frame in range(count):
            proportion = frame / (count if loop else count - 1)
            if clip == "aim_walk":
                upper_source = "Pistol_Aim_Neutral"
                upper_progress = .68
            elif clip in ("shoot_walk", "reload_walk"):
                upper_source = original
                upper_progress = proportion
            else:
                upper_source = ""
            if upper_source:
                select_action(source, action_by_name[upper_source], upper_progress)
                upper_pose = {bone.name: bone.matrix.to_quaternion() for bone in source.pose.bones}
                proportion *= {"aim_walk": 1.0, "shoot_walk": .55, "reload_walk": 2.8}[clip]
                select_action(source, action_by_name["Walk_Loop"], proportion % 1.0)
            else:
                if clip == "aim":
                    proportion = .68
                elif clip == "death":
                    # Use more samples during impact and fewer once the body has settled.
                    proportion = (0, .10, .18, .27, .38, .48, .55, .63, .73, 1)[frame]
                elif clip == "down":
                    proportion = (0, .055, .074, .096, .117, .143, .18)[frame]
                elif clip == "aid":
                    proportion = (0, .051, .075, .101, .148, .21, .29, .36, .44, .53, .64)[frame]
                elif clip == "down_death":
                    proportion = (.33, .395, .435, .475, .50, .56, .68, 1.0)[frame]
                select_action(source, action_by_name[original], proportion)
            for target in rig.pose.bones:
                target.rotation_mode = "QUATERNION"
                target.matrix_basis = Matrix.Identity(4)
            rig.location = (0, 0, 0)
            bpy.context.view_layer.update()
            for target, name, correction in mapping:
                donor = source.pose.bones[name]
                orientation = donor.matrix.to_quaternion()
                if upper_source and target.name.startswith(UPPER):
                    orientation = upper_pose[name]
                goal = orientation @ correction
                if clip == "down":
                    # The wounded survivor lists toward the supporting hand,
                    # while the other arm folds back toward the ribs.
                    weight = min(1.0, proportion / .18) ** 2
                    slump = {"spine_01": (.13, -.17), "spine_02": (.28, -.36), "spine_03": (.39, -.48),
                             "neck_01": (.50, -.48), "head": (.58, -.52),
                             "upperarm_r": (-.09, -.12), "lowerarm_r": (-.19, -.19),
                             "upperarm_l": (.18, -.35), "lowerarm_l": (.40, .53)}
                    if target.name in slump:
                        forward, sideways = slump[target.name]
                        goal = (Quaternion((0, 1, 0), sideways * weight)
                                @ Quaternion((1, 0, 0), forward * weight) @ goal)
                    if frame == count - 1:
                        down_pose[target.name] = goal
                elif clip == "aid":
                    # The helper stays taller on one knee and reaches outward.
                    weight = min(1.0, proportion / .148)
                    lift = {"spine_01": -.16, "spine_02": -.27, "spine_03": -.38,
                            "neck_01": -.29, "head": -.31, "lowerarm_r": -.24,
                            "lowerarm_l": -.25}.get(target.name, 0.0)
                    if lift:
                        goal = Quaternion((1, 0, 0), lift * weight) @ goal
                elif clip == "down_death":
                    weight = (0.0, .3, .64, .88, 1.0, 1.0, 1.0, 1.0)[frame]
                    goal = down_pose[target.name].slerp(goal, weight)
                pose_orientation(target, goal)
            if clip in ("idle", "hurt", "interact"):
                set_static_stance(rig, .60, .34, .995)
            elif clip in ("aim", "shoot", "reload"):
                set_static_stance(rig, .72, .65, .986)
            elif clip == "pickup":
                # Quaternius reaches for a table. Add a short lean for objects nearer the floor.
                lean = sin(pi * proportion) ** 2
                spine = rig.pose.bones["spine_01"]
                pose_orientation(spine, Quaternion((1, 0, 0), .33 * lean) @ spine.matrix.to_quaternion())
                set_static_stance(rig, .62, .43, .995 - .016 * lean)
            elif clip in ("death", "down_death"):
                pelvis = source.pose.bones["pelvis"]
                shift = pelvis.head - pelvis.bone.head_local
                blend = min(1.0, frame / 4.0) if clip == "down_death" else 1.0
                rig.location.x = shift.x * blend
                rig.location.y = shift.y * .90 * blend
                bpy.context.view_layer.update()
            depsgraph = bpy.context.evaluated_depsgraph_get()
            parts = body_parts if clip in ("death", "down", "aid", "down_death") else (shoes,)
            floor = float("inf")
            for part in parts:
                mesh = part.evaluated_get(depsgraph)
                if len(mesh.data.vertices):
                    floor = min(floor, min((mesh.matrix_world @ v.co).z for v in mesh.data.vertices))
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
    # The curled middle and ring fingers define the space occupied by the grip.
    bones = rig.pose.bones
    middle = bones["middle_01_r"].head.lerp(bones["middle_01_r"].tail, .55)
    ring = bones["ring_01_r"].head.lerp(bones["ring_01_r"].tail, .55)
    grip_center = rig.matrix_world @ middle.lerp(ring, .52)
    grip = rounded("Pistol grip", grip_center, (.032,.052,.082), polymer,.006)
    grip.rotation_euler.x = .18
    bpy.context.view_layer.update()
    attach(grip, rig, "hand_r")
    slide = rounded("Pistol upper", grip_center + Vector((0,-.041,.051)),
                    (.034,.164,.037), steel,.005)
    attach(slide, rig, "hand_r")
    muzzle = bpy.data.objects.new("Muzzle", None)
    bpy.context.collection.objects.link(muzzle)
    muzzle.parent = slide
    muzzle.location = (0, -.082, .002)
    sight = rounded("Pistol sight", grip_center + Vector((0,-.106,.073)),
                    (.013,.018,.010), steel,.003)
    attach(sight, rig, "hand_r")

    rig.animation_data.action = bpy.data.actions["Survivor_reload"]
    bpy.context.scene.frame_set(7)
    middle = bones["middle_01_l"].head.lerp(bones["middle_01_l"].tail, .5)
    ring = bones["ring_01_l"].head.lerp(bones["ring_01_l"].tail, .5)
    magazine_center = rig.matrix_world @ middle.lerp(ring, .5)
    magazine = rounded("Reload magazine", magazine_center, (.027,.043,.081), steel,.004)
    attach(magazine, rig, "hand_l")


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
