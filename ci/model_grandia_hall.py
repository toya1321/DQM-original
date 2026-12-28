"""Build the original stone fittings and ceremonial vase for the Grandia keep."""
from math import cos, sin, tau
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))

import bpy
from model_royal_props import lathe, materials, part, tube


def spindle():
    lathe([
        (0, .118), (.031, .125), (.055, .119), (.081, .090), (.109, .091),
        (.132, .071), (.174, .063), (.218, .083), (.279, .102), (.326, .101),
        (.374, .075), (.412, .051), (.463, .053), (.496, .074), (.535, .069),
        (.578, .060), (.613, .082), (.654, .105), (.687, .108),
    ], "limestone", segments=18)


def finial():
    lathe([
        (0, .095), (.021, .122), (.053, .12), (.084, .093), (.119, .083),
        (.166, .095), (.201, .101), (.242, .086), (.27, .059), (.30, .036),
        (.331, .01), (.335, 0),
    ], "limestone", segments=22)
    for k in range(6):
        angle = k * tau / 6
        points = [(cos(angle + curl) * r, y, sin(angle + curl) * r)
                  for y, r, curl in [(.105, .081, -.12), (.146, .094, .18), (.19, .107, .27),
                                     (.237, .094, .14), (.279, .063, -.02), (.319, .027, -.15)]]
        tube(points, .013, "limestone", 5)


def vase():
    lathe([
        (0, .224), (.034, .252), (.082, .259), (.119, .218), (.161, .224),
        (.228, .306), (.346, .395), (.5, .439), (.627, .418), (.746, .34),
        (.807, .235), (.857, .214), (.918, .231), (.950, .273), (.983, .275),
        (1.005, .249), (1.006, .204), (.977, .199), (.947, .212), (.905, .181),
        (.851, .171), (.816, .145), (.813, .001),
    ], "royal_ceramic", segments=40, cap=False)
    lathe([(.811, .184), (.822, .186), (.823, 0)], "soil", segments=24)
    for y, r in [(.040, .254), (.104, .244), (.970, .277), (.989, .265)]:
        lathe([(y - .009, r - .003), (y, r + .004), (y + .009, r - .003)], "brass", segments=40, cap=False)


if __name__ == "__main__":
    for name, rgb in {
        "limestone": (.75, .64, .53),
        "royal_ceramic": (.13, .37, .35),
        "soil": (.16, .09, .045),
    }.items():
        material = bpy.data.materials.new(name)
        material.diffuse_color = (*rgb, 1)
        materials[name] = material
    for name, model in [("HallBaluster", spindle), ("HallFinial", finial), ("GrandiaFlowerVase", vase)]:
        part(name, model)
    output = Path(__file__).resolve().parents[1] / "assets/town/grandia_hall.glb"
    bpy.ops.export_scene.gltf(filepath=str(output), export_format="GLB", export_apply=True)
