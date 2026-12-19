"""Modelos originales de la mansión. Metros, frontal hacia -Y, apoyo en Z = 0."""

import argparse
from math import cos, exp, pi, sin
from pathlib import Path
from random import Random
import sys

import bpy


def linear_color(hex_value):
    channels = [int(hex_value[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4 for c in channels) + (1.0,)


def material(name, colors, scale=(1, 1, 1), roughness=.66, metal=0, bump=.1):
    result = bpy.data.materials.new(name)
    result.diffuse_color = linear_color(colors[1])
    result.use_nodes = True
    tree = result.node_tree
    shader = tree.nodes.get("Principled BSDF")
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metal
    coord = tree.nodes.new("ShaderNodeTexCoord")
    stretch = tree.nodes.new("ShaderNodeVectorMath")
    stretch.operation = "MULTIPLY"
    stretch.inputs[1].default_value = scale
    tree.links.new(coord.outputs["Object"], stretch.inputs[0])
    noise = tree.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 1
    noise.inputs["Detail"].default_value = 3
    tree.links.new(stretch.outputs[0], noise.inputs["Vector"])
    ramp = tree.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = .19
    ramp.color_ramp.elements[0].color = linear_color(colors[0])
    ramp.color_ramp.elements[1].position = .80
    ramp.color_ramp.elements[1].color = linear_color(colors[2])
    ramp.color_ramp.elements.new(.50).color = linear_color(colors[1])
    tree.links.new(noise.outputs["Fac"], ramp.inputs[0])
    tree.links.new(ramp.outputs[0], shader.inputs["Base Color"])
    relief = tree.nodes.new("ShaderNodeBump")
    relief.inputs["Strength"].default_value = bump
    relief.inputs["Distance"].default_value = .012
    tree.links.new(noise.outputs["Fac"], relief.inputs["Height"])
    tree.links.new(relief.outputs[0], shader.inputs["Normal"])
    return result


def bevel(obj, width, segments=2):
    if width:
        edge = obj.modifiers.new("Cantos desgastados", "BEVEL")
        edge.width = width
        edge.segments = segments
        edge.limit_method = "ANGLE"
        normal = obj.modifiers.new("Normales de ebanistería", "WEIGHTED_NORMAL")
        normal.keep_sharp = True


class Model:
    def __init__(self, name, size, footprint, shadow=None, wall=False):
        self.collection = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(self.collection)
        self.root = bpy.data.objects.new(name, None)
        self.collection.objects.link(self.root)
        self.root.empty_display_size = .08
        self.collection["size_m"] = size
        self.collection["footprint_m"] = footprint
        self.collection["wall_sort"] = wall
        if shadow:
            self.collection["occluder_m"] = shadow

    def piece(self, obj, name, finish):
        obj.name = name
        for collection in list(obj.users_collection):
            collection.objects.unlink(obj)
        self.collection.objects.link(obj)
        obj.parent = self.root
        obj.data.materials.append(finish)
        return obj

    def mesh(self, name, vertices, faces, finish, smooth=False):
        data = bpy.data.meshes.new(name)
        data.from_pydata(vertices, [], faces)
        data.update()
        for face in data.polygons:
            face.use_smooth = smooth
        return self.piece(bpy.data.objects.new(name, data), name, finish)

    def box(self, name, xyz, size, finish, edge=.008):
        # Vertices locales en metros para que la veta tenga la misma frecuencia en cada tabla.
        x, y, z = (axis / 2 for axis in size)
        corners = [(-x, -y, -z), (x, -y, -z), (x, y, -z), (-x, y, -z),
                   (-x, -y, z), (x, -y, z), (x, y, z), (-x, y, z)]
        faces = [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4),
                 (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
        obj = self.mesh(name, corners, faces, finish)
        obj.location = xyz
        bevel(obj, edge, 4 if edge >= .03 else 2)
        return obj

    def tube(self, name, points, radius, finish):
        data = bpy.data.curves.new(name, "CURVE")
        data.dimensions = "3D"
        data.bevel_depth = radius
        data.bevel_resolution = 2
        spline = data.splines.new("POLY")
        spline.points.add(len(points) - 1)
        for point, position in zip(spline.points, points):
            point.co = (*position, 1)
        return self.piece(bpy.data.objects.new(name, data), name, finish)

    def disk(self, name, xyz, radius, depth, finish, facing=True):
        bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=radius, depth=depth, location=xyz)
        obj = self.piece(bpy.context.object, name, finish)
        if facing:
            obj.rotation_euler.x = pi / 2
        bevel(obj, min(.003, depth * .19))
        return obj

    def turned_foot(self, x, y, height, radius, finish):
        profile = [(0, .66), (.16, .86), (.28, .85), (.48, .55), (.65, .71),
                   (.78, 1), (.90, .92), (.93, .64), (1, .72)]
        sides = 16
        vertices = [(x + radius * r * cos(i * 2 * pi / sides),
                     y + radius * r * sin(i * 2 * pi / sides), z * height)
                    for z, r in profile for i in range(sides)]
        faces = [(j * sides + i, j * sides + (i + 1) % sides,
                  (j + 1) * sides + (i + 1) % sides, (j + 1) * sides + i)
                 for j in range(len(profile) - 1) for i in range(sides)]
        faces += [tuple(reversed(range(sides))), tuple(range(len(vertices) - sides, len(vertices)))]
        self.mesh("Pata torneada", vertices, faces, finish, True)


def finishes():
    def wood(name, colors, grain=(30, 25, 2.8)):
        return material(name, colors, grain, .66, bump=.13)

    return dict(
        walnut=wood("Nogal ennegrecido", ("1e1411", "4b3021", "805739")),
        walnut_cross=wood("Nogal · veta del larguero", ("221610", "503323", "916846"), (2.5, 35, 40)),
        oak=wood("Roble ahumado", ("2b1c12", "5a3b28", "937047")),
        oak_cross=wood("Roble · veta de la tabla", ("302015", "67482e", "a17b52"), (2.5, 29, 34)),
        worn=wood("Madera expuesta", ("573721", "9b7049", "b69365"), (5, 37, 46)),
        dark=wood("Madera de interior", ("120e0c", "251a13", "433022")),
        brass=material("Latón patinado", ("424035", "8d7141", "c6a363"), (38, 42, 33), .43, .48),
        ivory=material("Esmalte marfil cuarteado", ("6c5a48", "b8a489", "dbca9e"), (33, 25, 43), .62),
        ink=material("Tinta y hierro", ("201b19", "332923", "4b3b2b"), roughness=.7),
        leather=material("Cuero granate agrietado", ("291513", "572b27", "9c604c"), (22, 23, 24), .67, bump=.16),
        piping=material("Cordón granate", ("231211", "43221d", "744131"), (32, 38, 29), .73),
        tear=material("Arpillera bajo el cuero", ("6d4d36", "997759", "b99b6f"), (75, 58, 76), .93),
        glass=material("Reflejo sucio del cristal", ("322d26", "514943", "6b6253"), (10, 4, 21), .51),
    )


def clock(f):
    m = Model("clock", (.64, .40, 2.18), (.64, .37), (.52, .295), wall=True)
    wood, cross, brass = f["walnut"], f["walnut_cross"], f["brass"]
    m.box("Plinto", (0, 0, .055), (.64, .37, .11), cross, .015)
    m.box("Moldura del plinto", (0, 0, .13), (.61, .35, .045), wood)
    m.box("Caja inferior", (0, .008, .29), (.56, .322, .32), wood, .014)
    m.box("Panel del pedestal", (0, -.160, .297), (.397, .022, .208), cross)
    m.box("Cuerpo del péndulo", (0, .019, 1.01), (.48, .23, 1.18), wood, .014)
    m.box("Cristal ahumado", (0, -.104, 1.035), (.34, .018, .89), f["dark"])
    m.box("Reflejo lateral", (.13, -.115, 1.11), (.017, .001, .62), f["glass"], 0)
    m.box("Varilla del péndulo", (.015, -.133, 1.19), (.019, .016, .57), brass, .003)
    m.disk("Disco del péndulo", (.015, -.14, .92), .086, .024, brass)
    for x in (-.215, .215):
        m.box("Jamba de la puerta", (x, -.127, 1.005), (.087, .040, 1.10), wood)
        m.box("Filete de la jamba", (x, -.154, 1.005), (.025, .014, .98), cross, .004)
    for z in (.485, 1.52, 1.55, 1.981):
        m.box("Moldura", (0, -.006, z), (.577, .340, .041), cross)
    m.box("Caja del dial", (0, .005, 1.755), (.538, .325, .405), wood, .016)
    profile = [(-.269, 1.975), (.269, 1.975)]
    profile += [(.269 * cos(i * pi / 20), 1.975 + .205 * sin(i * pi / 20)) for i in range(1, 20)]
    vertices = [(x, y, z) for y in (-.153, .15) for x, z in profile]
    n = len(profile)
    faces = [tuple(range(n)), tuple(reversed(range(n, 2 * n)))]
    faces += [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)]
    crown = m.mesh("Frontón arqueado", vertices, faces, wood)
    bevel(crown, .014)
    arch = [(x * .88, -.166, 1.99 + (z - 1.975) * .78) for x, z in profile[1:] + profile[:1]]
    m.tube("Filete del frontón", arch, .013, cross)
    m.disk("Aro de la esfera", (0, -.175, 1.785), .193, .020, brass)
    m.disk("Esfera marfil", (0, -.188, 1.785), .164, .009, f["ivory"])
    for i in range(12):
        angle = i * pi / 6
        tick = m.box("Índice", (.139 * sin(angle), -.195, 1.785 + .139 * cos(angle)),
                     (.017 if i % 3 == 0 else .009, .004, .031), f["ink"], 0)
        tick.rotation_euler.y = angle
    m.tube("Agujas", [(-.081, -.198, 1.845), (0, -.198, 1.785), (.105, -.198, 1.817)], .012, f["ink"])
    m.disk("Eje de las agujas", (0, -.201, 1.785), .018, .008, brass)
    return m


def armchair(f):
    m = Model("armchair", (.94, .94, 1.03), (.89, .89))
    wood, leather, piping = f["walnut"], f["leather"], f["piping"]
    for x in (-.347, .347):
        for y in (-.338, .338):
            m.turned_foot(x, y, .18, .066, wood)
    m.box("Bastidor de madera", (0, 0, .202), (.853, .852, .111), wood, .031)
    m.box("Faldón de cuero", (0, -.035, .289), (.872, .833, .153), leather, .041)
    m.box("Cojín vencido", (0, -.085, .423), (.674, .661, .132), leather, .061)
    m.tube("Vivo del cojín", [(-.29, -.412, .423), (-.21, -.422, .423), (.21, -.422, .419),
                             (.30, -.396, .423)], .010, piping)
    m.box("Respaldo exterior", (0, .34, .682), (.863, .247, .696), leather, .112)
    # La tapicería abombada vuelve hacia el armazón por el borde.
    buttons = [(x, z) for z, xs in ((.644, (-.21, 0, .21)), (.778, (-.112, .112)), (.89, (-.21, 0, .21))) for x in xs]

    def upholstered_y(x, z):
        bulge = .070 * max(0, 1 - (x / .42) ** 2) * max(0, 1 - ((z - .74) / .32) ** 2)
        tufts = sum(.033 * exp(-((x - bx) ** 2 + (z - bz) ** 2) / .0011) for bx, bz in buttons)
        return .238 + .095 * (z - .67) - bulge + tufts

    steps = 30
    vertices = []
    for j in range(steps + 1):
        for i in range(steps + 1):
            x = .40 * (2 * i / steps - 1)
            top = .968 + .050 * (1 - (x / .4) ** 2)
            z = .44 + (top - .44) * j / steps
            vertices.append((x, upholstered_y(x, z), z))
    faces = [(j * (steps + 1) + i, j * (steps + 1) + i + 1,
              (j + 1) * (steps + 1) + i + 1, (j + 1) * (steps + 1) + i)
             for j in range(steps) for i in range(steps)]
    m.mesh("Tapizado capitoné", vertices, faces, leather, True)
    for x, z in buttons:
        m.disk("Botón forrado", (x, upholstered_y(x, z) - .009, z), .018, .016, piping)
    for x in (-.365, .365):
        m.box("Flanco tapizado", (x, -.033, .389), (.207, .758, .268), leather, .063)
        m.box("Brazo enrollado", (x, -.054, .571), (.21, .784, .192), leather, .086)
        m.disk("Espiral frontal del brazo", (x, -.444, .567), .075, .032, piping)
        m.disk("Florón de madera", (x, -.464, .57), .037, .010, wood)
        for z in (.21, .255, .30, .345, .39):
            m.disk("Tachuela", (x, -.428, z), .010, .007, f["brass"])
    m.tube("Rotura del cojín", [(-.183, -.33, .489), (-.121, -.307, .490),
                               (-.054, -.322, .490), (.028, -.294, .490)], .011, f["tear"])
    m.tube("Costura abierta", [(.168, -.371, .473), (.211, -.350, .483), (.277, -.349, .479)],
           .006, piping)
    return m


def pull(m, x, z, y, brass):
    for end in (-.064, .064):
        m.disk("Roseta", (x + end, y, z), .022, .013, brass)
    bow = [(x + .064 * cos(i * pi / 10), y - .013, z - .039 * sin(i * pi / 10)) for i in range(11)]
    m.tube("Tirador de caída", bow, .009, brass)


def dresser(f):
    m = Model("dresser", (1.24, .63, .94), (1.15, .535))
    wood, cross, brass = f["oak"], f["oak_cross"], f["brass"]
    for x in (-.518, .518):
        for y in (-.218, .218):
            m.turned_foot(x, y, .145, .050, wood)
    m.box("Armazón", (0, .015, .507), (1.146, .50, .744), f["dark"])
    m.box("Zócalo moldeado", (0, 0, .162), (1.160, .539, .083), cross, .016)
    for x in (-.553, .553):
        m.box("Lateral de roble", (x, .009, .520), (.061, .524, .711), wood)
        m.box("Panel lateral sobrepuesto", (x * 1.063, .011, .521), (.015, .360, .512), cross, .010)
        m.box("Montante frontal", (x, -.244, .521), (.073, .058, .721), wood)
    for z, entries in ((.303, [(0, 1.00)]), (.521, [(0, 1.00)]), (.741, [(-.253, .485), (.253, .485)])):
        for x, width in entries:
            y = -.249 if x != -.253 else -.241
            m.box("Frente de cajón", (x, y, z), (width, .065, .197), cross, .014)
            m.box("Rebaje oscuro del cajón", (x, y - .034, z), (width - .044, .014, .158), f["dark"], .009)
            m.box("Panel del cajón", (x, y - .043, z), (width - .075, .012, .129), wood, .009)
            for dx in ((-.300, .300) if width > .5 else (0,)):
                pull(m, x + dx, z + .018, y - .052, brass)
            if width > .5:
                m.disk("Bocallave", (0, y - .055, z + .029), .016, .009, brass)
                m.box("Ranura", (0, y - .061, z + .028), (.009, .003, .021), f["ink"], 0)
    m.box("Borde bajo la tapa", (0, .010, .869), (1.199, .563, .045), wood)
    m.box("Tablero", (0, .017, .913), (1.24, .590, .054), cross, .017)
    for y, start, end in [(-.178, -.48, .02), (-.133, -.18, .35), (.06, .20, .52), (.121, -.51, -.18)]:
        m.tube("Marca en el barniz", [(start, y, .941), ((start + end) / 2, y + .009, .941),
                                     (end, y + .012, .941)], .005, f["worn"])
    return m


def bookcase(f):
    m = Model("bookcase", (1.63, .47, 2.12), (1.63, .45), (1.49, .385), wall=True)
    wood, cross, brass = f["walnut"], f["walnut_cross"], f["brass"]
    m.box("Trasera de pino oscuro", (0, .177, 1.045), (1.481, .060, 1.983), f["dark"])
    m.box("Plinto", (0, 0, .065), (1.63, .45, .130), cross, .012)
    m.box("Cornisa moldurada", (0, 0, 2.075), (1.63, .45, .09), cross, .012)
    m.box("Filete de cornisa", (0, -.006, 2.01), (1.576, .424, .047), wood)
    for x in (-.748, .748):
        m.box("Costado", (x, -.002, 1.075), (.105, .420, 1.94), wood, .012)
        m.box("Pilastra", (x, -.209, 1.072), (.062, .026, 1.92), cross, .005)
    for z in (.137, .766, 1.103, 1.50, 1.83):
        m.box("Baldas de ebanistería", (0, -.001, z), (1.413, .406, .049), cross, .007)
    m.box("Divisoria del armario", (0, .003, .45), (.048, .36, .62), wood)
    for x in (-.357, .357):
        m.box("Puerta inferior", (x, -.165, .450), (.681, .065, .577), wood, .015)
        m.box("Cuarterón", (x, -.200, .449), (.528, .019, .443), cross, .014)
        m.disk("Pomo", (x * .33, -.222, .473), .025, .025, brass)

    rng = Random(107)
    leather_colors = [
        ("392927", "75473e", "99604c"), ("363226", "696044", "8b805b"),
        ("292d2a", "4c6057", "748275"), ("3c2c24", "79634d", "a08660"),
        ("282b35", "485367", "78818a"), ("574534", "9d8569", "c6a686"),
    ]
    covers = [material("Encuadernación %d" % i, colors, (41, 32, 39), .83)
              for i, colors in enumerate(leather_colors)]
    for shelf, left, right, ceiling in [
        (.791, -.67, -.09, .305), (.791, .17, .67, .30),
        (1.128, -.68, -.42, .33), (1.128, -.28, .28, .31),
        (1.525, -.50, .11, .26), (1.525, .35, .67, .25),
        (1.855, .04, .68, .128)
    ]:
        x = left
        while x + .036 < right:
            width = min(rng.uniform(.032, .077), right - x)
            height = rng.uniform(.68, 1) * ceiling
            front = rng.uniform(-.169, -.095)
            cover = rng.choice(covers)
            center = x + width / 2
            m.box("Libro encuadernado", (center, front + .106, shelf + height / 2),
                  (width, .212, height), cover, .004)
            for stripe in (.21, .80):
                m.box("Nervio dorado", (center, front - .002, shelf + height * stripe),
                      (width * .82, .006, .011), f["worn"], 0)
            if width > .062 and height > .22:
                m.box("Tejuelo", (center, front - .003, shelf + height * .60),
                      (width * .71, .006, .031), f["ivory"], .002)
            x += width + rng.uniform(.003, .012)
    for i in range(3):
        volume = m.box("Pila de libros", (.431 - .022 * i, -.052, 1.145 + .044 * i),
                       (.315 - .033 * i, .239 - .019 * i, .036), covers[(i + 1) * 2 % len(covers)], .004)
        volume.rotation_euler.z = (.15, -.11, .08)[i]
    return m


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    bpy.ops.wm.read_factory_settings(use_empty=True)
    palette = finishes()
    for i, make in enumerate((clock, armchair, dresser, bookcase)):
        model = make(palette)
        model.root.location.x = i * 2.1 - 3.15
    bpy.context.scene.unit_settings.system = "METRIC"
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                area.spaces.active.region_3d.view_distance = 8.7
                area.spaces.active.region_3d.view_location.z = 1.0
                area.spaces.active.shading.color_type = "MATERIAL"
    bpy.ops.wm.save_as_mainfile(filepath=str(args.output.resolve()), compress=True)


if __name__ == "__main__":
    main()
