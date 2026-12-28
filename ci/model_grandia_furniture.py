"""Build Grandia's original furnishings with Blender's background Python."""

from math import cos, pi, sin, tau
from pathlib import Path
from random import Random
from sys import path as module_path

import bpy

module_path.insert(0, str(Path(__file__).resolve().parent))
from model_royal_props import box, lathe, materials, mesh, oval, part, prism, tube

for name, color in {
    "walnut": (.26, .14, .079), "linen": (.68, .58, .45),
    "indigo": (.083, .15, .25), "cloth_red": (.37, .082, .098),
    "book_green": (.17, .24, .17), "book_umber": (.28, .16, .105),
    "paper": (.72, .60, .40), "limestone": (.55, .49, .43),
    "quilt_blue": (.083, .15, .25), "quilt_red": (.37, .082, .098),
    "wet_stone": (.25, .34, .31),
}.items():
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    materials[name] = mat


def cushioned(at, size, material, steps=8):
    """A tailored cushion with a flattened middle and rounded, raised seams."""
    x0, y0, z0 = at
    width, depth, height = size
    vertices = []
    for side in (1, -1):
        for row in range(steps + 1):
            v = row / steps
            for column in range(steps + 1):
                u = column / steps
                fullness = max(0.0, sin(pi*u) * sin(pi*v)) ** .53
                x = x0 + (u-.5)*width*(.94+.06*sin(pi*v))
                z = z0 + (v-.5)*depth*(.91+.09*sin(pi*u))
                y = y0 + side*height*(.14+.36*fullness)
                vertices.append((x,y,z))
    section = (steps+1)**2
    top = []
    bottom = []
    outline = []
    for row in range(steps):
        for col in range(steps):
            i = row*(steps+1)+col
            top.append((i,i+steps+1,i+steps+2,i+1))
            bottom.append(tuple(section+j for j in top[-1][::-1]))
    by_row = steps+1
    boundary = (
        [col for col in range(steps)] +
        [r*by_row+steps for r in range(steps)] +
        [steps*by_row+col for col in range(steps,0,-1)] +
        [r*by_row for r in range(steps,0,-1)]
    )
    for i,a in enumerate(boundary):
        b = boundary[(i+1)%len(boundary)]
        outline.append((a,b,b+section,a+section))
    return mesh(vertices, top+bottom+outline, material, True)


def chair():
    for x in (-.178,.178):
        lathe([(.008,.033),(.029,.034),(.147,.023),(.226,.031),(.299,.033),(.350,.042)],
              "walnut",(x,0,.173),10)
        tube([(x*1.08,.01,-.216),(x,.322,-.177),(x*1.05,.66,-.221),(x*1.09,.86,-.248)],
             .031,"walnut",8)
        box((x,.106,-.01),(.029,.028,.323),"walnut",.008)
    box((0,.336,0),(.445,.086,.463),"oak",.026)
    cushioned((0,.387,.013),(.414,.417,.095),"velvet")
    tube([(-.171,.389,.204),(-.115,.403,.218),(0,.407,.226),(.115,.403,.218),(.171,.389,.204)],.008,"brass",6)
    back=[(-.168,.625),(-.167,.803),(-.136,.861),(0,.903),(.136,.861),(.167,.803),(.168,.625),(0,.593)]
    prism(back,-.27,-.201,"walnut",.018)
    prism([(x*.78,(y-.749)*.75+.748) for x,y in back],-.207,-.189,"velvet",.015)
    for x in (-.184,.184):
        oval((x,.874,-.243),(.041,.047,.034),"oak",12,7)
    for x in (-.15,-.10,-.05,0,.05,.10,.15):
        oval((x,.351,.235),(.009,.009,.004),"brass",8,4)


def linen_runner(width, depth, color):
    nx = 10
    nz = 24 if depth > 2.0 else 10
    vertices = []
    faces = []
    for j in range(nz+1):
        z=(j/nz-.5)*(depth+.25)
        fall=max(0.0,(abs(z)-depth/2.0)/.125)
        for i in range(nx+1):
            x=(i/nx-.5)*width
            reach=min(abs(z),depth*.5+.043+fall*.022)
            dip=(.11+.027*cos(i*1.8))*fall**.72
            vertices.append((x,.638+.005*sin(i*1.33+z)-dip,(-1 if z<0 else 1)*reach))
    for j in range(nz):
        for i in range(nx):
            a=j*(nx+1)+i
            faces.append((a,a+nx+1,a+nx+2,a+1))
    surface = mesh(vertices,faces,color,True)
    solid = surface.modifiers.new("Woven cloth thickness","SOLIDIFY")
    solid.thickness = .009
    for side in (-1,1):
        points=[vertices[j*(nx+1)+(0 if side<0 else nx)] for j in range(nz+1)]
        tube(points,.008,"brass",5)


def table(width, depth, with_linen):
    box((0,.567,0),(width*.997,.095,depth*.997),"walnut",.034)
    for i in range(4):
        x=(i-1.5)*width/4.0
        box((x,.604,0),(width*.247,.023,depth*.983),"oak",.007)
    for side in (-1,1):
        x=side*(width/2-.095)
        box((x,.492,0),(.086,.124,depth-.18),"walnut",.021)
        z=side*(depth/2-.093)
        box((0,.494,z),(width-.18,.132,.086),"walnut",.021)
    supports=(-depth/2+.16,depth/2-.16)
    if depth>3.0:
        supports=(-depth/2+.23,-depth*.19,depth*.19,depth/2-.23)
    for z in supports:
        for sign in (-1,1):
            x=sign*(width/2-.127)
            lathe([(.004,.066),(.034,.072),(.075,.06),(.128,.054),(.284,.036),
                   (.343,.047),(.407,.066),(.462,.049),(.548,.058)],"walnut",(x,0,z),12)
        box((0,.18,z),(width-.223,.048,.064),"walnut",.012)
    box((0,.168,0),(.068,.047,depth-.3),"walnut",.012)
    if with_linen:
        linen_runner(width*.50 if depth>3.0 else width*.55,depth,"linen")


def goblet(at):
    lathe([(0,.046),(.012,.055),(.021,.046),(.037,.016),(.085,.017),(.1,.035),
           (.138,.045),(.183,.049),(.191,.048),(.190,.041),(.14,.035),(.122,.022),(.119,.006)],
          "brass",at,16)


def place_setting():
    lathe([(0,.104),(.015,.114),(.026,.144),(.036,.150),(.043,.142),(.032,.111),(.019,.086),(.02,.004)],
          "limestone",(0,.006,0),24)
    tube([(.119*cos(tau*i/28),.036,.119*sin(tau*i/28)) for i in range(29)],.004,"indigo",5)
    goblet((.14,0,-.16))
    box((-.155,.01,-.016),(.076,.024,.181),"linen",.009)
    tube([(.159,.021,.089),(.176,.019,.017),(.18,.016,-.076)],.009,"steel",6)


def bookcase(seed):
    rng=Random(seed)
    box((0,.956,-.218),(1.823,1.776,.063),"walnut",.009)
    for side in (-1,1):
        x=side*.91
        box((x,.926,0),(.11,1.80,.498),"walnut",.017)
        tube([(x,.177,.226),(x,.91,.226),(x,1.692,.226)],.025,"oak",6)
        prism([(x-.058,.17),(x+.058,.17),(x+.045,.347),(x-.044,.374)],.249,.270,"brass",.004)
    for y in (.10,1.777,1.813):
        box((0,y,.015),(1.99,.076,.55),"oak",.013)
    for row,y in enumerate((.21,.726,1.25)):
        box((0,y,0),(1.798,.069,.46),"oak",.011)
        box((0,y+.004,.234),(1.82,.037,.036),"walnut",.009)
        x=-.805+(0.09 if row==2 else 0)
        while x < .75:
            width=rng.uniform(.081,.155)
            tall=rng.uniform(.23,.46)
            d=rng.uniform(.19,.31)
            if rng.random() < .23:
                x+=width*.91
                continue
            x+=width/2
            z=.194-d/2+rng.uniform(-.047,.015)
            cover=rng.choice(["cloth_red","indigo","book_green","book_umber"])
            box((x,y+.035+tall/2,z),(width*.835,tall*.93,d*.91),"paper",0)
            box((x,y+.037+tall/2,z+d*.473),(width,tall,.024),cover,.007)
            for sign in (-1,1):
                box((x+sign*width*.47,y+.037+tall/2,z-.002),(width*.085,tall,d),cover,.003)
            for ratio in (.21,.35,.77,.85):
                if rng.random() > .29:
                    box((x,y+.04+tall*ratio,z+d*.50),(width*.83,.011,.008),"brass",0)
            x+=width/2+rng.uniform(.014,.033)
        if row == 1:
            for i in range(3):
                box((-.76+.015*i,y+.07+.051*i,.08),(.26-i*.032,.047,.23), "book_green" if i==2 else "book_umber",.008)


def quilt(width, depth, y0, fabric):
    columns, rows = 24, 22
    vertices = []
    for j in range(rows+1):
        v=j/rows
        z=(v-.5)*depth+.311
        for i in range(columns+1):
            u=i/columns
            x=(u-.5)*width
            side_drop=max(0.0,(abs(x)-.976)/max(.01,width*.5-.976))
            foot_drop=max(0.0,(z-1.246)/max(.01,depth*.5+.311-1.246))
            ripple=sin(x*23+z*2)*(.011+.026*side_drop)+cos(11*z+x*3)*.016
            y=y0-max(side_drop,foot_drop)*.24+ripple
            vertices.append((x,y,z))
    faces=[]
    for j in range(rows):
        for i in range(columns):
            a=j*(columns+1)+i
            faces.append((a,a+columns+1,a+columns+2,a+1))
    body=mesh(vertices,faces,fabric,True)
    solid=body.modifiers.new("Quilt backing","SOLIDIFY")
    solid.thickness=.019
    for col in (0,columns):
        tube([vertices[j*(columns+1)+col] for j in range(rows+1)],.008,"brass",6)
    tube(vertices[-(columns+1):],.010,"brass",6)


def bed(royal, cover):
    box((0,.33,0),(1.91,.17,2.46),"walnut",.054)
    box((0,.417,0),(1.82,.14,2.37),"linen",.077)
    quilt(2.16,2.035,.538,"quilt_blue" if cover=="indigo" else "quilt_red")
    for x in (-.44,.44):
        cushioned((x,.516,-.872),(.74,.508,.225),"linen",8)
    headboard=[(-.91,.39),(-.91,1.03),(-.61,1.15),(0,1.24),(.61,1.15),(.91,1.03),(.91,.39)]
    prism(headboard,-1.24,-1.10,"walnut",.045)
    prism([(x*.88,(y-.78)*.78+.79) for x,y in headboard],-1.109,-1.079,cover,.033)
    rim=[(x*.963,y*.986,-1.065) for x,y in headboard]
    tube(rim+[rim[0]],.014,"brass",6)
    box((0,.39,1.18),(1.77,.24,.095),"oak",.038)
    for x in (-.91,.91):
        for z in (-1.16,1.155):
            cap=2.24 if royal else (.65 if z>0 else 1.21)
            lathe([(.008,.062),(.05,.083),(.114,.067),(.28,.072),(.47,.057),
                   (cap-.14,.035),(cap-.072,.061),(cap-.04,.047),(cap+.026,.016)],
                  "walnut",(x,0,z),12)
            oval((x,cap-.035,z),(.077,.072,.078),"brass",12,7)
    if not royal:
        return
    for x in (-.918,.918):
        box((x,2.168,0),(.115,.089,2.42),"walnut",.015)
    for z in (-1.16,1.16):
        box((0,2.168,z),(1.92,.093,.136),"walnut",.015)
    box((0,2.225,0),(1.97,.050,2.46),cover,.020)
    for side in (-1,1):
        profile=[(-1.22,2.221),(-.79,2.224),(-.37,2.202),(0,2.197),(.39,2.201),(.78,2.219),(1.21,2.227),
                 (1.21,2.064),(.82,2.055),(.43,2.008),(0,1.992),(-.44,2.009),(-.79,2.049),(-1.22,2.054)]
        verts=[(side*x,y,z) for x in (1.003,1.020) for z,y in profile]
        size=len(profile)
        faces=[tuple(range(size))[::-1],tuple(range(size,2*size))]
        faces.extend((i,(i+1)%size,(i+1)%size+size,i+size) for i in range(size))
        mesh(verts,faces,cover)
        tube([(side*1.027,y,z) for z,y in profile[7:]],.012,"brass",6)


def lantern_pedestal():
    for y,w,d,fin in [(.09,.78,.78,"limestone"),(.22,.62,.62,"limestone"),(.70,.49,.49,"walnut"),
                       (1.19,.62,.62,"limestone"),(1.31,.68,.68,"limestone")]:
        box((0,y,0),(w,.17 if y!=.70 else .87,d),fin,.027)
    lathe([(1.31,.18),(1.39,.20),(1.45,.14),(1.49,.16),(1.53,.152)],"iron",segments=20)
    for k in range(8):
        a=tau*k/8
        tube([(r*cos(a),h,r*sin(a)) for r,h in [( .145,1.49),(.201,1.56),(.20,1.86),(.192,1.94),(.057,2.035)]],
             .014,"iron",7)
    for y,r in [(1.55,.211),(1.87,.209),(1.943,.214)]:
        lathe([(y-.010,r),(y+.014,r),(y+.018,r-.022)],"brass",segments=24,cap=False)
    lathe([(1.926,.228),(1.958,.232),(2.009,.149),(2.054,.085),(2.071,.053),(2.10,.028)],"iron",segments=24)
    oval((0,2.105,0),(.039,.045,.039),"brass",12,6)
    lathe([(1.52,.079),(1.65,.077),(1.68,.063)],"wax",segments=12)
    oval((0,1.746,0),(.043,.068,.042),"fire",12,7)


def fountain():
    lathe([(0,3.78),(.065,3.83),(.16,3.80),(.188,3.71),(.29,3.63),(.48,3.63),
           (.57,3.69),(.65,3.70),(.713,3.64),(.751,3.57),(.754,3.47),
           (.71,3.44),(.56,3.41),(.28,3.35),(.23,3.18),(.23,.04)],
          "limestone",segments=78)
    lathe([(.24,.91),(.33,1.03),(.44,1.02),(.53,.91),(.93,.80),(1.25,.84),
           (1.39,.95),(1.49,1.15),(1.57,1.39),(1.64,1.55),(1.72,1.64),
           (1.81,1.65),(1.861,1.61),(1.875,1.56),(1.827,1.50),
           (1.74,1.47),(1.65,1.36),(1.59,.66),(1.59,.03)],
          "limestone",segments=58)
    lathe([(1.58,.56),(1.67,.63),(1.74,.545),(1.83,.41),(2.09,.34),(2.45,.29),
           (2.55,.34),(2.63,.43),(2.72,.49),(2.81,.50),(2.846,.466),(2.853,.42),
           (2.81,.384),(2.75,.32),(2.745,.043)],"limestone",segments=44)
    for y,r in ((.218,3.673),(.59,3.71),(1.46,1.09),(1.77,1.667),(2.82,.505)):
        lathe([(y-.018,r-.023),(y-.011,r),(y+.015,r),(y+.022,r-.023)],
              "wet_stone",segments=62,cap=False)
    for i in range(16):
        a=tau*i/16
        ca, sa=cos(a),sin(a)
        tube([(ca*r,y,sa*r) for r,y in [(1.027,.38),(.949,.46),(.887,.57),(.842,.73),(.807,.88),(.844,1.09),(.972,1.31)]],
              .029,"wet_stone",6)
    for i in range(8):
        a=tau*i/8
        tube([(cos(a)*r,y,sin(a)*r) for r,y in [(.27,1.71),(.36,1.79),(.45,1.96),(.37,2.18),(.333,2.38),(.42,2.54)]],.043,"limestone",8)
    lathe([(2.741,.10),(2.80,.127),(2.88,.09),(2.946,.058),(2.99,.059)],"brass",segments=18)


for label, builder in [
    ("DiningChair",chair),("DiningTable",lambda:table(1.6,1.05,False)),
    ("DressedTable",lambda:table(1.6,1.05,True)),("BanquetTable",lambda:table(2.2,9.0,True)),
    ("PlaceSetting",place_setting),("Goblet",lambda:goblet((0,0,0))),
    ("Bookcase",lambda:bookcase(492)),("BookcaseAlt",lambda:bookcase(3814)),
    ("StateBedRed",lambda:bed(True,"cloth_red")),("StateBedBlue",lambda:bed(True,"indigo")),
    ("GuestBedRed",lambda:bed(False,"cloth_red")),("GuestBedBlue",lambda:bed(False,"indigo")),
    ("TerraceLantern",lantern_pedestal),("GrandiaFountain",fountain),
]:
    part(label,builder)

destination = Path(__file__).resolve().parents[1] / "assets/town/grandia_furniture.glb"
bpy.ops.export_scene.gltf(filepath=str(destination), export_format='GLB', export_apply=True)
