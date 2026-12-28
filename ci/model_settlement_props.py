"""Build reusable, original settlement scenery for Kirieda."""

from math import cos, pi, sin, tau
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))

import bpy
from model_royal_props import bevel, box, lathe, materials, mesh, oval, part, prism, tube


for name, color in {
    "mortar": (.39, .36, .30),
    "limestone": (.66, .57, .45),
    "sandstone": (.48, .41, .32),
    "wet_stone": (.18, .29, .29),
    "well_water": (.15, .29, .25),
    "soil": (.23, .14, .079),
    "walnut": (.32, .18, .11),
    "wicker": (.56, .37, .19),
    "straw": (.68, .53, .24),
    "fruit_red": (.63, .22, .16),
    "fruit_gold": (.74, .47, .17),
    "fruit_green": (.23, .33, .12),
    "inlay": (.57, .43, .22),
    "jewel": (.15, .36, .52),
}.items():
    material = bpy.data.materials.new(name)
    material.diffuse_color = (*color, 1)
    materials[name] = material


def seam_box(a, b, thickness, depth, finish, z=0):
    normal = (b[1] - a[1], a[0] - b[0])
    span = (normal[0] ** 2 + normal[1] ** 2) ** .5
    offset = tuple(thickness * value / (2 * span) for value in normal)
    profile = [(a[0] + offset[0], a[1] + offset[1]),
               (b[0] + offset[0], b[1] + offset[1]),
               (b[0] - offset[0], b[1] - offset[1]),
               (a[0] - offset[0], a[1] - offset[1])]
    prism(profile, z - depth / 2, z + depth / 2, finish, .006)


def window_box():
    for side in (-1, 1):
        for j in range(2):
            box((0, j * .073 + .046, .159 * side), (.86, .071, .037), "oak")
        box((side * .416, .088, 0), (.045, .17, .327), "endgrain")
        box((side * .29, -.028, -.213), (.066, .24, .057), "iron")
        tube([(side*.29,-.15,-.21),(side*.29,-.070,-.10),(side*.29,.023,.107)], .028, "iron", 6)
    box((0, .043, 0), (.83, .044, .323), "endgrain")
    box((0, .127, 0), (.785, .029, .291), "soil", .019)
    for x in (-.29, .29):
        box((x, .088, .181), (.052, .17, .028), "iron")
        for y in (.044, .132):
            oval((x, y, .198), (.014, .014, .007), "brass", 8, 5)


def courtyard_planter():
    lathe([(0,.53),(.035,.58),(.11,.58),(.17,.53),(.20,.39),(.26,.34),(.42,.39),
           (.59,.47),(.70,.60),(.76,.62),(.80,.63),(.86,.62),(.883,.53),(.83,.50),(.73,.47),
           (.68,.37),(.66,.10),(.661,0)], "limestone", segments=24)
    for k in range(12):
        angle = k * tau / 12
        x, z = cos(angle), sin(angle)
        tube([(r*x,y,r*z) for y,r in [(0.28,.350),(.42,.396),(.54,.446),(.65,.542),(.71,.596)]],
             .026, "sandstone", 6)
    lathe([(.752,.575),(.77,.629),(.799,.636),(.813,.626)], "sandstone", segments=24)
    lathe([(.760,.483),(.781,.479),(.791,.413)], "soil", segments=20)


def voussoir(y, height, inner, outer, start, end, finish):
    samples = [start + k*(end-start)/3 for k in range(4)]
    footprint = [(outer*cos(a), outer*sin(a)) for a in samples]
    footprint += [(inner*cos(a), inner*sin(a)) for a in reversed(samples)]
    length = len(footprint)
    points = [(x, level, z) for level in (y,y+height) for x,z in footprint]
    faces = [tuple(range(length)),tuple(range(length,length*2))]
    faces += [(k,(k+1)%length,(k+1)%length+length,k+length) for k in range(length)]
    bevel(mesh(points, faces, finish), .019)


def village_well():
    lathe([(-.09,.87),(-.06,.944),(.04,.955),(.09,.925),(.68,.894),(.68,.672),
           (.18,.65),(.14,.64)], "mortar", segments=30, cap=False)
    for course in range(3):
        for i in range(11):
            a = tau*(i + course*.47)/11
            face = ("sandstone", "limestone", "mortar")[(i*5+course*7)%3]
            voussoir(.069+course*.194,.176,.647,.918 + (.006 if i%3==0 else 0),
                      a+.011,a+tau/11-.011,face)
    lathe([(.606,.92),(.644,1.011),(.69,1.019),(.737,.989),(.756,.955),
           (.757,.672),(.729,.643),(.653,.644)],"limestone",segments=36,cap=False)
    lathe([(.19,.646),(.202,.644),(.203,0)],"well_water",segments=28)
    for side in (-1,1):
        box((side*.85,.98,-.065),(.165,1.95,.188),"walnut",.018)
        box((side*.85,.76,-.065),(.215,.12,.224),"iron")
        box((side*.85,1.83,-.065),(.215,.10,.224),"iron")
        seam_box((side*.80,1.55),(side*.46,1.96),.094,.11,"oak",-.065)
    box((0,1.97,-.065),(2.05,.177,.23),"oak",.028)
    for side in (-1,1):
        box((side*.9,1.99,-.065),(.10,.195,.245),"iron")
    tube([(-.97,1.55,-.065),(1.05,1.55,-.065)],.061,"iron",12)
    tube([(-.68,1.55,-.065),(.68,1.55,-.065)],.101,"endgrain",16)
    for j in range(8):
        x = (j-3.5)*.028
        tube([(x, 1.55+.109*cos(i*tau/18), -.065+.109*sin(i*tau/18)) for i in range(19)],
             .014,"wicker",5)
    tube([(1.04,1.55,-.065),(1.04,1.42,.117),(1.21,1.42,.117)],.034,"iron",8)
    tube([(1.15,1.42,.117),(1.32,1.42,.117)],.052,"oak",10)
    tube([(.09,1.55,.056),(.098,1.23,.059),(.107,1.11,.070)],.015,"wicker",7)
    lathe([(.79,.11),(.81,.126),(.98,.155),(1.02,.151),(1.025,.126),(.817,.103),(.814,0)],
          "oak",at=(.107,0,.070),segments=16)
    for y, r in [(.83,.13),(.95,.153)]:
        lathe([(y,r),(y+.028,r+.004),(y+.031,r-.003)],"iron",at=(.107,0,.070),segments=16,cap=False)
    tube([(.107 + .151*cos(i*pi/12), .987+.134*sin(i*pi/12), .070) for i in range(13)],
         .014,"iron",6)


def slatted_seat(pew=False):
    width = 2.0 if pew else 1.6
    for j in range(3):
        box((0,.420,(j-1)*.146),(width,.086,.139),"oak",.012)
    for side in (-1,1):
        for z in (-.146,.176):
            x = side*(width*.5-.13)
            box((x,.207,z),(.092,.413,.103),"walnut",.014)
            box((x,.046,z),(.128,.062,.132),"walnut",.018)
        box((side*(width*.5-.14),.312,.012),(.091,.078,.404),"walnut",.009)
        box((side*(width*.5-.083),.569,.178),(.102,.523,.136),"walnut",.012)
    for y in (.592,.766):
        box((0,y,.195),(width,.115,.075),"oak",.013)
    box((0,.183,.10),(width-.20,.071,.089),"walnut")
    if pew:
        box((0,.693,.199),(width-.17,.162,.052),"walnut")
        box((0,.796,.223),(width,.044,.088),"oak")
        for side in (-1,1):
            x = side*(width*.5-.058)
            box((x,.558,.019),(.123,.062,.404),"walnut")
            box((x,.501,-.170),(.092,.162,.085),"walnut")
            oval((x,.855,.179),(.052,.067,.052),"oak",10,6)


def cargo_crate():
    for x in (-.46,.46):
        for z in (-.46,.46):
            box((x,.48,z),(.095,.96,.095),"endgrain")
    for z in (-.462,.462):
        for course in range(4):
            box((0,.139+course*.238,z),(1,.225,.068),"oak",.009)
        for j in (-1,1):
            box((j*.425,.485,z*1.092),(.091,.95,.050),"walnut")
            for y in (.116,.341,.585,.829):
                oval((j*.426,y,z*1.154),(.015,.015,.009),"iron",8,4)
        seam_box((-.42,.147),(.42,.832),.097,.045,"walnut",z*1.102)
    for x in (-.465,.465):
        for j in range(4):
            box((x,.139+j*.238,0),(.065,.225,.861),"oak",.008)
    for j in range(5):
        box(((j-2)*.198,.963,0),(.191,.061,.984),"oak",.009)


def harvest_bale():
    lathe([(0,.33),(.035,.395),(.15,.413),(.28,.408),(.39,.382),(.43,.34)],"straw",
          segments=24,ratio=.83)
    for sign in (-1,1):
        tube([(sign*.168, y, z) for y,z in [(.02,-.18),(.107,-.298),(.305,-.315),(.433,-.231),
                                            (.444,.19),(.351,.293),(.130,.293),(.028,.19)]],
             .02,"wicker",6)
    for i in range(27):
        a=i*2.39996
        x,z=cos(a),sin(a)
        y=.14+(i%6)*.044
        tube([(x*.405,y,z*.336),(x*.436,y+.06,z*.355)],.007,"straw",4)


def produce_basket(variety):
    lathe([(0,.158),(.022,.181),(.10,.217),(.19,.263),(.216,.266),(.226,.232),
           (.21,.216),(.09,.168),(.044,.129),(.043,0)],"wicker",segments=24,ratio=.81)
    for y,r in [(.041,.188),(.202,.267),(.224,.260)]:
        lathe([(y-.012,r-.008),(y,r+.008),(y+.012,r-.004)],
              "straw",segments=24,ratio=.81,cap=False)
    for row in range(2):
        for i in range(7 if row == 0 else 3):
            a=i*2.39996 + variety
            x=cos(a)*(.154 if row==0 else .08)
            z=sin(a)*(.129 if row==0 else .066)
            y=.185+row*.077
            finish=("fruit_red","fruit_gold","fruit_green")[variety]
            oval((x,y,z),(.065,.068,.060),finish,10,6)
            tube([(x,y+.06,z),(x+.013,y+.092,z+.005)],.006,"endgrain",4)


def training_pell():
    lathe([(0,.38),(.051,.444),(.12,.426),(.23,.31),(.27,.18)],"limestone",segments=12)
    box((0,.763,0),(.18,1.23,.17),"walnut",.014)
    box((0,1.222,0),(.84,.117,.145),"oak",.018)
    for side in (-1,1):
        box((side*.32,1.221,0),(.067,.142,.174),"iron")
    oval((0,1.56,.024),(.153,.174,.131),"straw",14,8)
    chest=[(-.22,.91),(.22,.91),(.30,1.23),(.33,1.35),(.21,1.42),
           (0,1.347),(-.21,1.42),(-.33,1.35),(-.30,1.23)]
    prism(chest,-.021,.202,"leather",.049)
    panel=[(x*.85,1.15+(y-1.15)*.87) for x,y in chest]
    prism(panel,.179,.241,"velvet",.049)
    for height in (1.01,1.07,1.18,1.26):
        tube([(-.190,height-.012,.238),(0,height,.25),(.190,height-.012,.238)],
             .008,"wicker",5)
    crest(0,1.219,.251,.46)


def wall_sconce():
    poly=[(0,-.20),(.102,-.125),(.104,.128),(.072,.205),(0,.255),
          (-.072,.205),(-.104,.128),(-.102,-.125)]
    prism(poly,-.04,.022,"iron",.010)
    for y in (-.102,.131):
        oval((0,y,.028),(.028,.028,.011),"brass",9,5)
    for flip in (-1,1):
        tube([(0,-.095,.018),(flip*.056,-.077,.088),(flip*.064,-.049,.18),
              (flip*.042,.024,.244),(0,.104,.252)],.020,"iron",7)
    lathe([(.086,.043),(.11,.086),(.136,.096),(.149,.075),(.154,.063)],"brass",at=(0,0,.252),segments=16)
    lathe([(.146,.052),(.183,.055),(.254,.049),(.268,.036)],"wax",at=(0,0,.252),segments=14)
    oval((.008,.302,.251),(.022,.044,.018),"fire",10,7)


def crest(x, y, z, scale=1):
    outline=[(0,-.16),(.13,-.032),(.15,.105),(.08,.145),(-.08,.145),(-.15,.105),(-.13,-.032)]
    prism([(x+a*scale,y+b*scale) for a,b in outline],z-.012,z+.016,"brass",.008)
    outline=[(0,-.118),(.096,-.025),(.117,.094),(-.117,.094),(-.096,-.025)]
    prism([(x+a*scale,y+b*scale) for a,b in outline],z+.014,z+.024,"velvet",.004)
    vertices=[(x+cos(i*pi/4)*(.064 if i%2==0 else .024)*scale,
               y+sin(i*pi/4)*(.064 if i%2==0 else .024)*scale+.009*scale) for i in range(8)]
    prism(vertices,z+.023,z+.034,"inlay",.002)


def state_throne():
    panel=[(-.49,.43),(.49,.43),(.50,1.83),(.43,1.97),(.27,2.09),(0,2.18),
           (-.27,2.09),(-.43,1.97),(-.50,1.83)]
    prism(panel,-.427,-.27,"walnut",.036)
    prism([(x*.84,.49+(y-.43)*.91) for x,y in panel],-.281,-.205,"brass",.022)
    prism([(x*.75,.53+(y-.43)*.85) for x,y in panel],-.219,-.143,"velvet",.048)
    crest(0,1.78,-.136,1.18)
    box((0,.36,-.004),(.98,.21,.887),"walnut",.036)
    box((0,.503,.005),(.891,.172,.765),"velvet",.062)
    for side in (-1,1):
        for z in (-.356,.312):
            lathe([(0,.09),(.072,.102),(.11,.071),(.18,.073),(.346,.064)],"walnut",
                  at=(side*.403,0,z),segments=14)
        tube([(side*.464,.53,.37),(side*.464,.74,.35),(side*.464,.83,.30)],.047,"brass")
        box((side*.464,.843,.057),(.172,.107,.649),"walnut",.031)
        oval((side*.464,.856,.367),(.079,.064,.083),"brass",12,7)
        for j in range(8):
            oval((side*.392,.65+j*.130,-.132),(.017,.017,.010),"brass",8,5)


def throne_canopy():
    def hem(x):
        return 2.71 - .095 * cos(x * pi / 4.12) + .035 * cos(x * tau / .69)

    edges = [-2.115 + 4.23*i/48 for i in range(49)]
    for z, height in [(-.92,3.02),(.74,2.89)]:
        box((0,height,z),(4.27,.12,.125),"walnut",.027)
        box((0,height+.009,z+.066),(4.24,.032,.023),"brass",.008)
    for i in range(48):
        a,b = edges[i:i+2]
        ripple = lambda x,z: .027 * sin(x*13.7 + z)
        vertices=[(x,y+ripple(x,z),z) for x in (a,b) for y,z in [(3.01,-.94),(2.97,-.30),(2.92,.37),(2.885,.78)]]
        mesh(vertices + [(x,y-.020,z) for x,y,z in vertices],
             [(0,1,5,4),(1,2,6,5),(2,3,7,6),(12,13,9,8),(13,14,10,9),(14,15,11,10)], "velvet", True)
    outline=[(x,2.884 + .012*sin(x*13.7)) for x in edges]
    outline.extend((x,hem(x)) for x in reversed(edges))
    prism(outline,.744,.794,"velvet",.008)
    tube([(x,hem(x)+.013,.802) for x in edges],.018,"brass",6)
    for x in (-1.72,-1.025,-.345,.345,1.025,1.72):
        y = hem(x)
        tube([(x,y,.803),(x,y-.085,.813)],.013,"brass",5)
        oval((x,y-.092,.814),(.032,.054,.032),"wicker",9,7)
    for side in (-1,1):
        x=2.017*side
        lathe([(.296,.146),(.36,.153),(.51,.108),(.61,.096),(2.74,.088),
               (2.82,.121),(2.89,.128),(3.03,.091)],"walnut",at=(x,0,-.66),segments=16)
        for y,r in ((.36,.155),(.54,.110),(2.72,.092),(2.86,.133)):
            lathe([(y,r),(y+.041,r),(y+.052,r-.007)],"brass",at=(x,0,-.66),segments=16,cap=False)
        tube([(x,2.68,-.66),(x,2.76,-.20),(x,2.88,.70)],.054,"walnut",8)

def heirloom():
    lathe([(0,.63),(.07,.72),(.15,.72),(.19,.58),(.53,.48),(.61,.52),(.67,.58),(.69,.57)],
          "limestone",segments=8)
    lathe([(.67,.39),(.71,.41),(.77,.31),(.84,.18),(.99,.15),(1.04,.28),(1.08,.28)],"brass",segments=20)
    lathe([(1.04,.112),(1.15,.24),(1.38,.309),(1.69,.24),(1.89,.0)],"jewel",segments=8)
    for i in range(4):
        a=i*tau/4
        tube([(cos(a)*r,y,sin(a)*r) for r,y in [(.24,1.048),(.36,1.22),(.37,1.38),(.29,1.55)]],
             .021,"brass",7)
    crest(0,.403,.495,.79)


if __name__ == "__main__":
    for name, builder in [
        ("WindowTrough", window_box), ("CourtyardPlanter", courtyard_planter),
        ("VillageWell", village_well), ("GardenBench", slatted_seat),
        ("ChapelPew", lambda: slatted_seat(True)), ("CargoCrate", cargo_crate),
        ("HarvestBale", harvest_bale), ("AppleBasket", lambda: produce_basket(0)),
        ("PearBasket", lambda: produce_basket(1)), ("HerbBasket", lambda: produce_basket(2)),
        ("TrainingPell", training_pell), ("WallSconce", wall_sconce), ("StateThrone", state_throne), ("RoyalHeirloom", heirloom), ("ThroneCanopy", throne_canopy),
    ]:
        part(name, builder)
    path = Path(__file__).resolve().parents[1] / "assets/town/settlement_props.glb"
    bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", export_apply=True)
