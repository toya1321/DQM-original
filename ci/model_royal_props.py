"""Build the original Grandia models. Run with blender -b -t 2 --python this_file."""

from math import cos, hypot, pi, sin, sqrt, tau
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector


bpy.ops.wm.read_factory_settings(use_empty=True)
materials = {}
for name, color in {
    "oak": (.33, .17, .075), "endgrain": (.15, .077, .039),
    "iron": (.16, .20, .23), "steel": (.34, .43, .48),
    "brass": (.51, .29, .10), "velvet": (.29, .028, .044),
    "leather": (.075, .043, .034), "clay": (.49, .25, .14),
    "glaze": (.075, .25, .25), "wax": (.87, .74, .53), "fire": (1, .47, .13),
}.items():
    material = bpy.data.materials.new(name)
    material.diffuse_color = (*color, 1)
    materials[name] = material


def coords(point):
    x, y, z = point
    return x, -z, y


def mesh(vertices, faces, finish, smooth=False):
    data = bpy.data.meshes.new(finish)
    data.from_pydata([coords(p) for p in vertices], [], faces)
    topology = bmesh.new()
    topology.from_mesh(data)
    bmesh.ops.recalc_face_normals(topology, faces=topology.faces)
    topology.to_mesh(data)
    topology.free()
    data.update()
    for polygon in data.polygons:
        polygon.use_smooth = smooth
    obj = bpy.data.objects.new(finish, data)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(materials[finish])
    return obj


def bevel(obj, radius):
    if radius:
        modifier = obj.modifiers.new("Softened edges", 'BEVEL')
        modifier.width = radius
        modifier.segments = 2
        modifier.harden_normals = True
    return obj


def prism(outline, z0, z1, finish, radius=.01):
    size = len(outline)
    front = tuple(range(size))
    back = tuple(index + size for index in front)
    sides = [(index, (index + 1) % size, (index + 1) % size + size, index + size) for index in front]
    return bevel(mesh([(x, y, z) for z in (z0, z1) for x, y in outline],
                      [front[::-1], back, *sides], finish), radius)


def box(p, size, finish, radius=.012):
    x, y, z = p
    dx, dy, dz = [v / 2 for v in size]
    return prism([(x-dx, y-dy), (x+dx, y-dy), (x+dx, y+dy), (x-dx, y+dy)], z-dz, z+dz, finish, radius)


def tube(points, radius, finish, sides=8):
    xyz = [Vector(coords(point)) for point in points]
    vertices = []
    for index, centre in enumerate(xyz):
        tangent = (xyz[min(index+1, len(xyz)-1)] - xyz[max(index-1, 0)]).normalized()
        normal = tangent.cross(Vector((0, 0, 1)))
        if normal.length < .01:
            normal = tangent.cross(Vector((0, 1, 0)))
        normal.normalize()
        binormal = tangent.cross(normal)
        for step in range(sides):
            angle = tau * step / sides
            x, y, z = centre + radius * (normal*cos(angle) + binormal*sin(angle))
            vertices.append((x, z, -y))
    end = (len(points)-1) * sides
    faces = [tuple(range(sides))[::-1], tuple(range(end, end+sides))]
    for row in range(len(points)-1):
        for step in range(sides):
            a = row*sides + step
            b = row*sides + (step+1) % sides
            faces.append((a, b, b+sides, a+sides))
    return mesh(vertices, faces, finish, True)


def lathe(profile, finish, at=(0,0,0), segments=28, ratio=1, cap=True):
    vertices = []
    for y, radius in profile:
        for step in range(segments):
            angle = tau * step / segments
            vertices.append((at[0] + cos(angle)*radius, at[1]+y, at[2]+sin(angle)*radius*ratio))
    end = (len(profile)-1)*segments
    faces = [tuple(range(segments))[::-1], tuple(range(end, end+segments))] if cap else []
    for row in range(len(profile)-1):
        for step in range(segments):
            a = row*segments + step
            b = row*segments + (step+1) % segments
            faces.append((a, b, b+segments, a+segments))
    return mesh(vertices, faces, finish, True)


def oval(at, size, finish, segments=20, rings=10):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, location=coords(at))
    obj = bpy.context.object
    obj.scale = coords((size[0], size[1], -size[2]))
    obj.data.materials.append(materials[finish])
    for face in obj.data.polygons:
        face.use_smooth = True
    return obj


def nail(x, y, z, finish="brass", radius=.028):
    oval((x,y,z), (radius, radius, radius*.47), finish, segments=8, rings=5)


def part(name, build):
    previous = set(bpy.context.scene.objects)
    build()
    objects = [obj for obj in bpy.context.scene.objects if obj not in previous]
    bpy.ops.object.select_all(action='DESELECT')
    for obj in objects:
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        for modifier in list(obj.modifiers):
            bpy.ops.object.modifier_apply(modifier=modifier.name)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if len(objects) > 1:
        bpy.ops.object.join()
    bpy.context.scene.cursor.location = (0, 0, 0)
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    bpy.context.object.name = name


def gate():
    radius, spring, rise = 2.8, 4.7, 2.45
    for plank in range(9):
        left = plank*radius/9 + .006
        right = (plank+1)*radius/9 - .006
        xs = [left+(right-left)*step/6 for step in range(7)]
        ceiling = [(x, spring + rise*sqrt(max(0, 1-((x-radius)/radius)**2))-.028) for x in reversed(xs)]
        prism([(left,.06), (right,.06), *ceiling], -.13, .13, "oak", .009)
    for y in (.76, 2.57, 4.18):
        outline = [(0,y-.10),(2.47,y-.10),(2.72,y),(2.47,y+.10),(0,y+.10)]
        for sign in (-1,1):
            prism(outline, min(.12*sign,.18*sign), max(.12*sign,.18*sign), "iron", .019)
            for step in range(8):
                nail(.25+step*.305, y, sign*.193, "brass", .045)
        lathe([(y-.24,.115),(y-.19,.147),(y+.19,.147),(y+.24,.115)], "iron", (0,0,0), 14)
    for sign in (-1,1):
        prism([(2.26,2.73),(2.47,2.61),(2.47,2.24),(2.26,2.12),(2.04,2.24),(2.04,2.61)],
              min(.118*sign,.159*sign), max(.118*sign,.159*sign), "brass")
        tube([(2.26+.125*cos(k*tau/20),2.36+.168*sin(k*tau/20),.205*sign) for k in range(21)], .024, "iron")


def armor():
    for side in (-1,1):
        x = side*.155
        oval((x,.09,.079), (.125,.085,.226), "steel")
        for y in (.09,.132):
            tube([(x-.106+k*.027,y,.275-.026*((k-4)/4)**2) for k in range(9)], .012, "iron", 6)
        lathe([(.14,.078),(.19,.085),(.36,.111),(.46,.111),(.53,.112),(.58,.102)], "steel", (x,0,0), 18, .82)
        oval((x,.52,.064), (.116,.111,.102), "iron")
        nail(x,.53,.167,radius=.041)
        lathe([(.56,.09),(.61,.11),(.77,.129),(.86,.127)], "steel", (x,0,0), 18, .85)
        for k in range(3):
            oval((side*(.19+.025*k),.90-k*.06,.085),(.131,.095,.121),"steel",16,8)
        oval((side*.332,1.305,.0),(.173,.113,.167),"steel")
        for k in range(3):
            oval((side*(.374+k*.022),1.246-k*.055,.014),(.126,.063,.129),"iron",16,8)
        tube([(side*.390,1.26,.0),(side*.438,1.105,.013),(side*.424,.937,.055)],.081,"steel")
        oval((side*.44,1.10,.027),(.101,.092,.098),"steel")
        oval((side*.416,.934,.062),(.076,.087,.076),"iron")
        for y in (1.24,1.1,.93):
            nail(side*.417,y,.13,radius=.02)
    lathe([(.85,.238),(.91,.256),(1.01,.221),(1.13,.234),(1.24,.294),(1.34,.279),(1.43,.128)],"steel",ratio=.68)
    surface = [(-.184,1.27),(-.092,1.31),(0,1.29),(.092,1.31),(.184,1.27),(.139,1.14),(0,1.025),(-.139,1.14)]
    prism(surface,.108,.182,"steel",.023)
    tube([(x,y,.19) for x,y in surface+[surface[0]]],.012,"brass",6)
    for y in (.936,.978):
        tube([(cos(k*tau/26)*.225,y,sin(k*tau/26)*.158) for k in range(27)],.011,"iron",6)
    lathe([(1.38,.097),(1.45,.131),(1.50,.155),(1.66,.157),(1.748,.126),(1.815,.073),(1.83,.015)],"steel",ratio=.93)
    prism([(-.149,1.682),(0,1.706),(.149,1.682),(.122,1.627),(0,1.641),(-.122,1.627)], .10,.157,"iron",.006)
    prism([(-.139,1.619),(-.112,1.552),(0,1.504),(.112,1.552),(.139,1.619),(0,1.633)], .122,.186,"steel",.012)
    for x in (-.07,-.035,0,.035,.07):
        tube([(x,1.603,.191),(x,1.570,.193)],.006,"iron",6)
    tube([(0,1.78,-.1),(0,1.89,-.04),(0,1.91,.11),(0,1.87,.19)],.032,"velvet")
    x, y = -.49, .94
    shield = [(x+dx,y+dy) for dx,dy in [(-.225,.247),(0,.296),(.225,.247),(.205,-.056),(.122,-.226),(0,-.317),(-.122,-.226),(-.205,-.056)]]
    prism(shield,.225,.306,"iron",.02)
    prism([(x+(sx-x)*.85,y+(sy-y)*.88) for sx,sy in shield],.305,.324,"velvet")
    tube([(sx,sy,.33) for sx,sy in shield+[shield[0]]], .019,"brass",6)
    star = [(x+cos(k*pi/8)*(.14 if k%2==0 else .041), y+sin(k*pi/8)*(.177 if k%2==0 else .046)) for k in range(16)]
    prism(star,.321,.345,"brass",.004)
    nail(x,y,.354,radius=.043)
    for sx,sy in shield:
        nail(x+(sx-x)*.935,y+(sy-y)*.935,.35,radius=.013)
    tube([(.554,.01,.12),(.554,2.11,.12)],.024,"oak",9)
    lathe([(2,.038),(2.091,.04),(2.161,.025)],"brass",(.554,0,.12),12)
    prism([(.526,2.12),(.491,2.19),(.554,2.39),(.617,2.19),(.582,2.12)],.102,.138,"steel",.008)


def candle(at):
    x,y,z = at
    lathe([(0,.041),(.018,.045),(.096,.040),(.111,.029),(.119,.035)],"wax",at,10)
    flame = oval((x+.009,y+.16,z), (.022,.042,.021), "fire", 9, 6)
    flame.rotation_euler.y = -.18


def chandelier():
    for step in range(10):
        angle = tau*step/10
        ca,sa = cos(angle),sin(angle)
        tube([(ca*r,y,sa*r) for r,y in [(.09,.0),(.26,-.12),(.5,-.17),(.67,-.139),(.77,-.043),(.77,.071)]],.024,"iron")
        tube([(ca*(.68+.076*cos(k*tau/17)),.149+.08*sin(k*tau/17),sa*(.68+.076*cos(k*tau/17))) for k in range(18)],.011,"brass",6)
        lathe([(.042,.055),(.062,.083),(.082,.089),(.097,.051)],"brass",(.77*ca,0,.77*sa),14)
        candle((.77*ca,.092,.77*sa))
    for radius, y, width in [(.748,-.045,.021),(.50,-.162,.020)]:
        tube([(radius*cos(k*tau/72),y,radius*sin(k*tau/72)) for k in range(73)],width,"iron")
    lathe([(-.275,.015),(-.237,.052),(-.184,.108),(-.109,.106),(.01,.075),(.28,.049),(.34,.073),(.37,.036)],"brass",segments=20)


def chain():
    tube([(.043*cos(k*tau/22), .063*sin(k*tau/22),0) for k in range(23)], .013,"iron", 7)


def rose():
    lathe([(-.104,.032),(-.091,.067),(-.059,.073),(-.048,.118),(-.024,.129),(-.018,.175),(0,.177)],"brass",segments=24)


def lantern():
    box((0,0,.02),(.22,.48,.05),"iron",.025)
    tube([(0,.19,.04),(0,.29,.18),(0,.21,.37),(0,.095,.40)],.027,"iron")
    for y, radius in [(-.54,.135),(-.485,.164),(-.12,.187),(-.09,.186),(.026,.045)]:
        lathe([(y-.018,radius), (y+.018,radius)],"iron",(0,0,.40),12)
    for k in range(6):
        angle = tau*k/6
        tube([(r*cos(angle),y,.40+r*sin(angle)) for r,y in [(.133,-.51),(.162,-.43),(.185,-.111),(.043,.024)]],.013,"iron")
    candle((0,-.48,.40))


def jar():
    lathe([(.016,.172),(.034,.187),(.081,.201),(.152,.244),(.247,.288),(.337,.303),
           (.423,.28),(.495,.224),(.539,.172),(.582,.146),(.609,.151),(.621,.173),
           (.65,.175),(.673,.16),(.672,.132),(.646,.123),(.567,.115),(.503,.169),
           (.39,.249),(.28,.258),(.185,.2),(.073,.138),(.071,.009)],"clay")
    for y,r in ((.153,.244),(.423,.278),(.466,.25),(.633,.175)):
        lathe([(y-.012,r-.016),(y-.007,r+.004),(y+.006,r+.005),(y+.012,r-.014)],"glaze",cap=False)
    for i in range(10):
        a=tau*i/10
        tube([(.285*cos(a+(k-4)*.026), .408-.071*sin(k*pi/8), .285*sin(a+(k-4)*.026)) for k in range(9)],.0048,"glaze",6)


def barrel():
    profile = [(.016,.27),(.052,.29),(.15,.314),(.33,.348),(.47,.35),(.63,.325),(.744,.294),(.783,.279)]
    for i in range(15):
        a,b = tau*(i+.013)/15,tau*(i+.987)/15
        vertices = [(r*cos(t),y,r*sin(t)) for y,r in profile for t in (a,(a+b)/2,b)]
        faces = [(r*3+s,(r+1)*3+s,(r+1)*3+s+1,r*3+s+1) for r in range(len(profile)-1) for s in range(2)]
       # The normal points radially outward.
        mesh(vertices, faces, "oak", True)
    lathe([(.760,.26),(.777,.279),(.788,.27)],"endgrain")
    for y,r in ((.085,.303),(.254,.342),(.547,.343),(.709,.307)):
        lathe([(y-.023,r-.013),(y-.023,r),(y+.023,r),(y+.023,r-.013)],"iron",segments=32,cap=False)
        for i in range(9):
            a=tau*i/9
            oval((r*cos(a),y,r*sin(a)), (.013,.013,.013), "brass",8,5)


def chest_body():
    box((0,.066,0),(1.08,.13,.678),"endgrain",.035)
    box((0,.116,0),(.901,.034,.531),"oak")
    for z in (-.305,.305):
        for row in range(3):
            box((0,.178+row*.087,z),(1.008,.082,.063),"oak",.009)
    for x in (-.477,.477):
        for row in range(3):
            box((x,.178+row*.087,0),(.064,.082,.592),"oak",.009)
    for y in (.111,.395):
        for z in (-.312,.312):
            box((0,y,z),(1.064,.044,.066),"iron")
        for x in (-.519,.519):
            box((x,y,0),(.042,.044,.618),"iron")
    for x in (-.395,.395):
        for z in (-.345,.345):
            box((x,.244,z),(.108,.315,.026),"iron")
            for y in (.138,.244,.35):
                nail(x,y,z*1.05,radius=.025)
        oval((x,.409,-.332),(.084,.035,.037),"brass",14,7)
    for side in (-1,1):
        tube([(side*.52,.251+.06*sin(k*tau/22), .10*cos(k*tau/22)) for k in range(23)],.019,"brass")
    plate=[(-.104,.375),(0,.408),(.104,.375),(.095,.278),(0,.242),(-.095,.278)]
    prism(plate,.346,.372,"brass",.013)
    oval((0,.328,.376),(.029,.029,.008),"iron",12,8)
    box((0,.304,.382),(.022,.039,.014),"iron",.003)


def chest_lid():
    def crown(z):
        return .047+.227*max(0,1-((z-.32)/.35)**2)**.65

    for row in range(9):
        a,b = -.03+.70*row/9+.003,-.03+.70*(row+1)/9-.003
        curve=[(crown(a+(b-a)*k/4), a+(b-a)*k/4) for k in range(5)]
        perimeter=curve+[(y-.058,z) for y,z in reversed(curve)]
        vertices=[(x,y,z) for x in (-.527,.527) for y,z in perimeter]
        n=len(perimeter)
        faces=[tuple(range(n))[::-1], tuple(range(n,2*n))]
        faces += [(k,(k+1)%n,(k+1)%n+n,k+n) for k in range(n)]
        bevel(mesh(vertices,faces,"oak"),.009)
    edge = [(crown(-.018+.674*k/24)-.039, -.018+.674*k/24) for k in range(25)]
    edge.extend([(0.01,.656),(0.01,-.018)])
    for side in (-1,1):
        a,b = sorted((side*.485,side*.521))
        loop = [(x,y,z) for x in (a,b) for y,z in edge]
        end = len(edge)
        faces = [tuple(range(end))[::-1],tuple(range(end,2*end))]
        faces += [(k,(k+1)%end,(k+1)%end+end,k+end) for k in range(end)]
        bevel(mesh(loop,faces,"oak"),.012)
    for x in (-.405,.405):
        for offset in (-.046,.046):
            path = [(x+offset,crown(z)+.015,z) for z in [-.026+.693*k/30 for k in range(31)]]
            tube(path,.012,"brass",6)
        for k in range(9):
            z= -.012+.671*k/8
            oval((x,crown(z)+.022,z),(.023,.013,.023),"brass",8,5)
    box((0,.029,.668),(.164,.096,.037),"brass")


if __name__ == "__main__":
    for name, build in [
        ("GateLeaf",gate), ("GateLantern",lantern), ("Armour",armor), ("Chandelier",chandelier),
        ("ChainLink",chain), ("CeilingRose",rose), ("Jar",jar), ("Barrel",barrel),
        ("ChestBody",chest_body), ("ChestLid",chest_lid),
    ]:
        part(name, build)

    path = Path(__file__).resolve().parents[1] / "assets/town/royal_props.glb"
    bpy.ops.export_scene.gltf(filepath=str(path), export_format='GLB', export_apply=True)
