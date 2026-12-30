# uiart.py : the logo, button and panel frames and icons, modelled and rendered as metal, enamel and leather.
# blender -b --factory-startup --python uiart.py -- <out dir> <serif ttf> [only names...]
import bpy, sys, math
from mathutils import Vector
OUT, FONT, *ONLY = sys.argv[sys.argv.index('--') + 1:]
S = bpy.context.scene
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True); global S; S = bpy.context.scene; S.render.engine = 'CYCLES'; S.cycles.samples = 96; S.cycles.use_denoising = True; S.cycles.device = 'CPU'
    S.render.film_transparent = True; S.render.image_settings.file_format = 'PNG'; S.render.image_settings.color_mode = 'RGBA'; S.view_settings.view_transform = 'AgX'; S.view_settings.look = 'AgX - Medium High Contrast'; S.view_settings.exposure = 0.35
    w = bpy.data.worlds.new('w'); S.world = w; w.use_nodes = True; n = w.node_tree.nodes; l = w.node_tree.links
    tc = n.new('ShaderNodeTexCoord'); g = n.new('ShaderNodeSeparateXYZ'); r = n.new('ShaderNodeValToRGB'); m = n.new('ShaderNodeMapRange'); m.inputs[1].default_value = -1
    l.new(tc.outputs['Generated'], g.inputs[0]); l.new(g.outputs['Y'], m.inputs[0]); l.new(m.outputs[0], r.inputs[0]); e = r.color_ramp; e.elements[0].color = (.03, .02, .02, 1); e.elements[1].color = (1.0, .93, .82, 1)
    for p, c in ((.42, (.05, .045, .05, 1)), (.55, (.42, .40, .42, 1)), (.68, (.12, .13, .17, 1))): e.elements.new(p).color = c
    l.new(r.outputs[0], n['Background'].inputs[0]); n['Background'].inputs[1].default_value = .9
    for loc, en, sz, c in (((-4, 6, 7), 700, 3, (1, .86, .66)), ((6, -2, 5), 160, 4, (.6, .75, 1))):
        d = bpy.data.lights.new('a', 'AREA'); d.energy = en; d.size = sz; d.color = c; o = bpy.data.objects.new('a', d); S.collection.objects.link(o); o.location = loc; o.rotation_euler = (-Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
MATS = {}
def mat(name, col, metal, rough, dirt=(.05, .03, .02), bump=.12, scale=9, worn=.35):
    m = bpy.data.materials.new(name); m.use_nodes = True; n = m.node_tree.nodes; l = m.node_tree.links; b = n['Principled BSDF']; b.inputs['Metallic'].default_value = metal
    tc = n.new('ShaderNodeTexCoord'); no = n.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value = scale; no.inputs['Detail'].default_value = 9; l.new(tc.outputs['Object'], no.inputs['Vector'])
    ao = n.new('ShaderNodeAmbientOcclusion'); ao.inputs['Distance'].default_value = .16; mr = n.new('ShaderNodeMapRange'); mr.inputs[1].default_value = .35; mr.inputs[2].default_value = .95; l.new(ao.outputs['AO'], mr.inputs[0])
    va = n.new('ShaderNodeMix'); va.data_type = 'RGBA'; va.inputs[6].default_value = (*[x * (1 - worn) for x in col], 1); va.inputs[7].default_value = (*[min(1, x * (1 + worn * .5)) for x in col], 1); l.new(no.outputs[0], va.inputs[0])
    mx = n.new('ShaderNodeMix'); mx.data_type = 'RGBA'; mx.inputs[6].default_value = (*dirt, 1); l.new(mr.outputs[0], mx.inputs[0]); l.new(va.outputs[2], mx.inputs[7]); l.new(mx.outputs[2], b.inputs['Base Color'])
    rr = n.new('ShaderNodeMapRange'); rr.inputs[1].default_value = .3; rr.inputs[2].default_value = .7; rr.inputs[3].default_value = max(.05, rough - .12); rr.inputs[4].default_value = min(1, rough + .16); l.new(no.outputs[0], rr.inputs[0]); l.new(rr.outputs[0], b.inputs['Roughness'])
    bp = n.new('ShaderNodeBump'); bp.inputs['Strength'].default_value = bump; bp.inputs['Distance'].default_value = .03; n2 = n.new('ShaderNodeTexNoise'); n2.inputs['Scale'].default_value = scale * 4; n2.inputs['Detail'].default_value = 6; l.new(tc.outputs['Object'], n2.inputs['Vector']); l.new(n2.outputs[0], bp.inputs['Height']); l.new(bp.outputs[0], b.inputs['Normal']); return m
def mats():
    MATS.update(gold=mat('gold', (.72, .45, .17), 1, .27, bump=.035, worn=.5), iron=mat('iron', (.20, .21, .24), 1, .42), steel=mat('steel', (.50, .52, .56), 1, .28, bump=.03, worn=.5), red=mat('red', (.17, .012, .012), 0, .40, (.02, .002, .002), .12, 4, .55), navy=mat('navy', (.018, .028, .055), 0, .5, (.006, .008, .014), .16, 5), blue=mat('blue', (.012, .038, .115), 0, .36, (.002, .005, .014), .1, 4, .55), wood=mat('wood', (.22, .11, .05), 0, .6, bump=.3), hide=mat('hide', (.055, .045, .042), 0, .62, (.012, .01, .01), .35, 7), paper=mat('paper', (.66, .52, .32), 0, .8, (.2, .12, .05)), stone=mat('stone', (.34, .32, .30), 0, .8, bump=.4), green=mat('green', (.03, .17, .10), 0, .4, (.004, .02, .012), .1, 5))
def link(o, m, loc=(0, 0, 0), rot=0, sc=1):
    S.collection.objects.link(o); o.location = loc; o.rotation_euler[2] = rot; o.scale = (sc,) * 3 if not isinstance(sc, tuple) else sc; o.data.materials.append(MATS[m]); return o
def shape(pts, m, ext=.08, bev=.03, z=0, hole=None, **k): # a flat outline with thickness and a rounded edge
    c = bpy.data.curves.new('s', 'CURVE'); c.dimensions = '2D'; c.fill_mode = 'BOTH'; c.extrude = ext; c.bevel_depth = bev; c.bevel_resolution = 4; c.offset = -bev
    for q in [pts] + ([hole] if hole else []):
        s = c.splines.new('POLY'); s.points.add(len(q) - 1); s.use_cyclic_u = True
        for p, v in zip(s.points, q): p.co = (v[0], v[1], 0, 1)
    loc = k.pop('loc', (0, 0)); return link(bpy.data.objects.new('s', c), m, (loc[0], loc[1], z), **k)
def text(t, m, size, ext, bev, loc, track=1.0):
    c = bpy.data.curves.new('t', 'FONT'); c.body = t; c.font = bpy.data.fonts.load(FONT, check_existing=True); c.size = size; c.extrude = ext; c.bevel_depth = bev; c.bevel_resolution = 4; c.align_x = 'CENTER'; c.align_y = 'CENTER'; c.space_character = track; return link(bpy.data.objects.new('t', c), m, loc)
def cast(t, m, size, ext, fat, loc, track=1.0, soft=6): # letters poured as one solid: this font's strokes overlap, which an outline bevel cannot take
    o = text(t, m, size, ext, 0, loc, track); o.data.offset = fat; o.data.resolution_u = 8; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.object.convert(target='MESH')
    r = o.modifiers.new('r', 'REMESH'); r.mode = 'VOXEL'; r.voxel_size = .014; r.use_smooth_shade = True; k = o.modifiers.new('s', 'SMOOTH'); k.factor = .5; k.iterations = soft; return o
def ball(r, m, loc, flat=.6): bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=loc, segments=32, ring_count=16); o = bpy.context.object; o.scale[2] = flat; o.data.materials.append(MATS[m]); bpy.ops.object.shade_smooth(); return o
def rod(r, h, m, loc, rot=(0, 0, 0), r2=None):
    bpy.ops.mesh.primitive_cone_add(radius1=r, radius2=r if r2 is None else r2, depth=h, location=loc, rotation=rot, vertices=48); o = bpy.context.object; o.data.materials.append(MATS[m]); bpy.ops.object.shade_smooth_by_angle(angle=.6); b = o.modifiers.new('b', 'BEVEL'); b.width = .02; b.segments = 3; return o
def rect(w, h, c): x, y = w / 2, h / 2; return [(-x + c, -y), (x - c, -y), (x, -y + c), (x, y - c), (x - c, y), (-x + c, y), (-x, y - c), (-x, -y + c)]
def ring(r, n=64, a0=0): return [(r * math.cos(a0 + i * math.tau / n), r * math.sin(a0 + i * math.tau / n)) for i in range(n)]
def shield(w, h):
    r = [(0, -h)]
    for i in range(1, 15): t = i / 14; r.append((w * math.sin(t * math.pi / 2) ** .8, -h + h * 1.25 * t ** 1.55))
    r += [(w, h * .72), (w * .55, h * .80), (0, h * .92)]; return r + [(-x, y) for x, y in r[-2:0:-1]]
def sword(rot, loc, z, sc=1.0):
    ca, sa = math.cos(rot), math.sin(rot); at = lambda x, y: (loc[0] + (x * ca - y * sa) * sc, loc[1] + (x * sa + y * ca) * sc)
    shape([(-.13, -.9), (.13, -.9), (.11, 1.75), (0, 2.15), (-.11, 1.75)], 'steel', .012, .055, z, loc=loc, rot=rot, sc=sc); shape([(-.025, -.8), (.025, -.8), (.02, 1.3), (-.02, 1.3)], 'iron', .06, .01, z + .03 * sc, loc=loc, rot=rot, sc=sc)
    shape([(-.55, -1.02), (-.60, -.86), (-.2, -.90), (.2, -.90), (.60, -.86), (.55, -1.02), (.2, -1.06), (-.2, -1.06)], 'gold', .06, .04, z + .02, loc=loc, rot=rot, sc=sc); shape([(-.085, -1.6), (.085, -1.6), (.075, -1.0), (-.075, -1.0)], 'wood', .05, .05, z, loc=loc, rot=rot, sc=sc); x, y = at(0, -1.7); ball(.15 * sc, 'gold', (x, y, z), .8)
def tower(m='stone', z=0):
    shape([(-.62, -1.2), (.62, -1.2), (.5, -.9), (.5, .45), (.72, .6), (.72, 1.15), (.44, 1.15), (.44, .92), (.15, .92), (.15, 1.15), (-.15, 1.15), (-.15, .92), (-.44, .92), (-.44, 1.15), (-.72, 1.15), (-.72, .6), (-.5, .45), (-.5, -.9)], m, .2, .05, z)
    shape([(-.2, -1.12), (.2, -1.12), (.2, -.6), (.1, -.42), (0, -.36), (-.1, -.42), (-.2, -.6)], 'iron', .22, .02, z + .05); shape([(-.055, -.05), (.055, -.05), (.055, .3), (-.055, .3)], 'iron', .22, .01, z + .05); shape([(-.66, .50), (.66, .50), (.66, .60), (-.66, .60)], 'gold', .22, .03, z + .04)
def shot(name, w, h, span, tilt=0.0):
    c = bpy.data.cameras.new('c'); o = bpy.data.objects.new('c', c); S.collection.objects.link(o); c.type = 'ORTHO'; c.ortho_scale = span; o.location = (0, -math.sin(tilt) * 10, math.cos(tilt) * 10); o.rotation_euler[0] = tilt; S.camera = o; S.render.resolution_x = w; S.render.resolution_y = h; S.render.filepath = f'{OUT}/{name}.png'; bpy.ops.render.render(write_still=True); print('ART', name)

def logo():
    sword(math.radians(52), (.55, .42), -.45, 1.45); sword(math.radians(-52), (-.55, .42), -.45, 1.45)
    shape(shield(1.95, 2.0), 'gold', .16, .09, -.2, loc=(0, .05)); shape(shield(1.72, 1.76), 'blue', .12, .03, .0, loc=(0, .06)); shape(shield(1.60, 1.64), 'gold', .02, .02, .12, hole=shield(1.54, 1.58), loc=(0, .06))
    for i in range(5): x = (i - 2) * .52; shape([(-.19, 0), (.19, 0), (.19, .42 + .12 * (2 - abs(i - 2))), (-.19, .42 + .12 * (2 - abs(i - 2)))], 'gold', .16, .05, -.12, loc=(x, 1.62 - .05 * abs(i - 2)))
    shape([(-1.42, 1.50), (1.42, 1.50), (1.36, 1.74), (-1.36, 1.74)], 'gold', .18, .05, -.08)
    for x in (-1.1, -.55, 0, .55, 1.1): ball(.075, 'red', (x, 1.62, .16), .7)
    cast('守隘', 'iron', 4.2, .24, .075, (0, .10, .36), 1.04, 4); cast('守隘', 'gold', 4.2, .13, .0, (0, .10, .66), 1.04)
    shape([(-2.55, -1.62), (-2.15, -1.86), (-2.5, -2.12), (2.5, -2.12), (2.15, -1.86), (2.55, -1.62)], 'red', .05, .04, .30); shape([(-1.95, -1.52), (1.95, -1.52), (1.95, -2.05), (-1.95, -2.05)], 'red', .06, .04, .46); shape([(-1.95, -1.52), (1.95, -1.52), (1.95, -2.05), (-1.95, -2.05)], 'gold', .06, .02, .50, hole=[(-1.89, -1.58), (1.89, -1.58), (1.89, -1.99), (-1.89, -1.99)]); text('PASSGUARD', 'gold', .60, .03, .008, (0, -1.79, .60), 1.2); shot('logo', 1400, 1100, 6.6, .10)
def app(): # the picture on the phone's home screen: the same shield, filling an opaque square, without the small words
    shape(rect(9, 9, .01), 'navy', .05, .01, -1.6)
    sword(math.radians(45), (.42, .30), -.75, 1.42); sword(math.radians(-45), (-.42, .30), -.75, 1.42)
    shape(shield(1.95, 2.0), 'gold', .16, .09, -.2); shape(shield(1.72, 1.76), 'blue', .12, .03, .0); shape(shield(1.62, 1.66), 'gold', .02, .02, .12, hole=shield(1.55, 1.59))
    for i in range(5): x = (i - 2) * .52; shape([(-.19, 0), (.19, 0), (.19, .42 + .12 * (2 - abs(i - 2))), (-.19, .42 + .12 * (2 - abs(i - 2)))], 'gold', .16, .05, -.12, loc=(x, 1.57 - .05 * abs(i - 2)))
    shape([(-1.42, 1.45), (1.42, 1.45), (1.36, 1.69), (-1.36, 1.69)], 'gold', .18, .05, -.08)
    for x in (-1.1, -.55, 0, .55, 1.1): ball(.075, 'red', (x, 1.57, .16), .7)
    MATS['bright'] = mat('bright', (.95, .70, .34), 1, .34, bump=.02, worn=.2); cast('守隘', 'iron', 4.35, .24, .05, (0, .02, .36), 1.03, 4); cast('守隘', 'bright', 4.35, .13, -.006, (0, .02, .66), 1.03)
    bpy.context.view_layer.update(); S.render.film_transparent = False; S.render.image_settings.color_mode = 'RGB'; shot('app', 1024, 1024, 4.85)

def frame(name, w, h, fill, edge='gold', studs=True): # drawn as nine pieces in the game: corners keep their shape
    W, H = w / 100, h / 100; c = .24; shape(rect(W - .10, H - .12, c), 'iron', .10, .05, -.1, loc=(0, -.02)); shape(rect(W - .22, H - .24, c - .03), fill, .06, .06, .02)
    shape(rect(W - .12, H - .14, c), edge, .07, .035, .10, hole=rect(W - .32, H - .34, c - .07)); shape(rect(W - .42, H - .44, c - .10), edge, .01, .010, .10, hole=rect(W - .46, H - .48, c - .11))
    if studs:
        for sx in (-1, 1):
            for sy in (-1, 1): shape([(0, 0), (.42, 0), (.30, .10), (.10, .12), (.12, .30), (0, .42)], edge, .06, .03, .17, loc=(sx * (W / 2 - .10), sy * (H / 2 - .11)), sc=(-sx, -sy, 1)); ball(.055, 'red' if fill != 'red' else 'steel', (sx * (W / 2 - .24), sy * (H / 2 - .25), .27), .8)
    shot(name, w, h, max(W, H))
def icon(name, fn): shape(ring(1.42), 'iron', .10, .06, -.55); shape(ring(1.36), 'navy' if name != 'ic_run' else 'red', .05, .03, -.42); shape(ring(1.44), 'gold', .10, .05, -.38, hole=ring(1.24)); fn(); shot(name, 320, 320, 3.05, .12)
def swords(): sword(.75, (.18, -.05), 0, .62); sword(-.75, (-.18, -.05), .12, .62)
def keep(): tower().scale if False else tower()
def flag():
    rod(.055, 2.1, 'gold', (-.55, 0, .1), (math.pi / 2, 0, 0)); ball(.12, 'gold', (-.55, 1.08, .1), 1); shape([(-.5, .95), (.1, .82), (.85, .98), (.62, .52), (.88, .02), (.1, -.10), (-.5, .02)], 'gold', .03, .05, .12); shape([(-.45, .88), (.1, .75), (.72, .88), (.52, .50), (.74, .09), (.1, -.02), (-.45, .09)], 'blue', .05, .03, .16); shape([(0, .22), (.11, .40), (.30, .43), (.16, .56), (.2, .74)][:0] or ring(.17, 4, 0), 'gold', .08, .02, .2, loc=(.12, .42))
def hammer():
    shape([(-.75, -.95), (.75, -.95), (.55, -.72), (.28, -.60), (.28, -.35), (.62, -.12), (1.0, .02), (1.0, .12), (-.72, .12), (-.72, -.12), (-.28, -.35), (-.28, -.60), (-.55, -.72)], 'iron', .22, .05, 0); o = shape([(-.05, -.5), (.05, -.5), (.05, .55), (-.05, .55)], 'wood', .05, .05, .3, loc=(.1, .55), rot=-.7); shape([(-.36, -.19), (.36, -.19), (.36, .19), (-.36, .19)], 'steel', .16, .05, .3, loc=(.46, .96), rot=-.7)
def scroll(): shape([(-.62, -.75), (.62, -.75), (.62, .75), (-.62, .75)], 'paper', .04, .03, .05); [rod(.13, 1.55, 'paper', (0, y, .12), (0, math.pi / 2, 0)) for y in (-.78, .78)]; [ball(.15, 'gold', (x, y, .12), 1) for x in (-.82, .82) for y in (-.78, .78)]; [shape([(-.42, y), (w, y), (w, y + .07), (-.42, y + .07)], 'wood', .03, .005, .09) for y, w in ((.38, .42), (.14, .30), (-.10, .40))]; ball(.17, 'red', (.28, -.42, .12), .4)
def gear():
    p = []
    for i in range(10):
        for a, r in ((-.27, .74), (-.17, 1.0), (.17, 1.0), (.27, .74)): t = (i + a) * math.tau / 10; p.append((r * math.cos(t), r * math.sin(t)))
    shape(p, 'steel', .12, .05, .05, hole=ring(.34)); shape(ring(.58), 'gold', .16, .03, .08, hole=ring(.36))
def helmet(): shape([(-.62, -.85), (-.2, -.98), (-.14, -.2), (.14, -.2), (.2, -.98), (.62, -.85), (.72, .0), (.6, .55), (.3, .85), (0, .95), (-.3, .85), (-.6, .55), (-.72, 0)], 'steel', .2, .08, 0); shape([(-.5, .10), (-.12, .0), (-.12, .14), (-.5, .26)], 'iron', .3, .01, .02); shape([(.5, .10), (.12, .0), (.12, .14), (.5, .26)], 'iron', .3, .01, .02); shape([(-.09, -.2), (.09, -.2), (.09, 1.0), (-.09, 1.0)], 'gold', .3, .04, .03); shape([(-.12, .9), (.12, .9), (.34, 1.28), (0, 1.2), (-.34, 1.28)], 'red', .1, .05, .1)
def chest(): shape([(-.9, -.75), (.9, -.75), (.9, .1), (-.9, .1)], 'wood', .2, .05, 0); shape([(-.9, .14), (.9, .14), (.86, .5), (.6, .78), (-.6, .78), (-.86, .5)], 'wood', .22, .06, .04); [shape([(x - .1, -.8), (x + .1, -.8), (x + .1, .82), (x - .1, .82)], 'gold', .26, .03, .05) for x in (-.62, .62)]; shape([(-.95, .02), (.95, .02), (.95, .2), (-.95, .2)], 'gold', .27, .03, .05); shape([(-.17, -.25), (.17, -.25), (.17, .18), (-.17, .18)], 'gold', .3, .04, .1); ball(.06, 'iron', (0, -.02, .46), 1)
def fire(): shape([(-.75, -.85), (.75, -.72), (.72, -.55), (-.78, -.68)], 'wood', .1, .05, 0); shape([(-.75, -.60), (.75, -.86), (.78, -.70), (-.72, -.44)], 'wood', .1, .05, .1); shape([(-.45, -.55), (.42, -.55), (.62, -.1), (.42, .3), (.36, .05), (.16, .45), (.06, 1.05), (-.22, .6), (-.32, .15), (-.46, .32), (-.62, -.1)], 'gold', .06, .08, .18); shape([(-.2, -.5), (.2, -.5), (.28, -.2), (.05, .4), (-.12, .05), (-.26, -.15)], 'red', .06, .05, .3)
def skull(): shape([(-.3, -.9), (.3, -.9), (.36, -.45), (.7, -.2), (.78, .35), (.5, .82), (0, .98), (-.5, .82), (-.78, .35), (-.7, -.2), (-.36, -.45)], 'paper', .15, .12, 0); [ball(.2, 'iron', (x, .1, .26), .4) for x in (-.33, .33)]; shape([(-.08, -.3), (.08, -.3), (0, -.08)], 'iron', .28, .01, .02); [shape([(x - .02, -.9), (x + .02, -.9), (x + .02, -.55), (x - .02, -.55)], 'iron', .28, .004, .02) for x in (-.14, 0, .14)]
def question(): shape([(.62 * math.cos(a) , .35 + .62 * math.sin(a)) for a in [math.radians(170 - i * 14) for i in range(18)]] + [(.12, -.32), (.12, -.55), (-.14, -.55), (-.14, -.16)] + [(.34 * math.cos(a), .35 + .34 * math.sin(a)) for a in [math.radians(-50 + i * 15) for i in range(15)]], 'gold', .10, .05, .05); ball(.17, 'gold', (0, -.88, .1), .8)
def crown(): shape([(-.78, -.55), (.78, -.55), (.98, .55), (.50, .10), (.0, .86), (-.50, .10), (-.98, .55)], 'gold', .16, .06, .06); shape([(-.82, -.80), (.82, -.80), (.80, -.52), (-.80, -.52)], 'gold', .22, .05, .08); [ball(.13, 'steel', (x, y, .10), 1) for x, y in ((-.98, .62), (0, .95), (.98, .62))]; [ball(.13, c, (x, -.66, .30), .8) for x, c in ((-.48, 'blue'), (0, 'red'), (.48, 'blue'))]
def thing(name, fn): fn(); shot(name, 512, 512, 2.75, .22) # what a commander carries: no ring behind it, the game draws its own
def g_blade(): sword(-.72, (.02, .02), 0, .68); shape([(-.10, 0), (.10, 0), (.16, -.55), (.02, -.44), (-.12, -.58)], 'red', .03, .03, .1, loc=(-.86, -.86), rot=-.25)
def g_mail():
    shape([(-.52, -1.02), (.52, -1.02), (.62, -.35), (.70, .30), (.62, .78), (.34, .96), (.20, .70), (-.20, .70), (-.34, .96), (-.62, .78), (-.70, .30), (-.62, -.35)], 'iron', .16, .09, 0)
    for r in range(6):
        for c in range(5 + r % 2): shape([(-.13, .12), (.13, .12), (.13, -.06), (0, -.16), (-.13, -.06)], 'steel', .025, .03, .27 + .012 * r, loc=((c - (4 + r % 2) / 2) * .235, -.86 + r * .235))
    for x in (-1, 1): shape([(-.34, -.30), (.30, -.36), (.36, .10), (.12, .34), (-.24, .26)], 'steel', .12, .09, .24, loc=(x * .80, .56), sc=(x, 1, 1)); shape([(-.32, -.34), (.32, -.40), (.32, -.30), (-.32, -.24)], 'gold', .15, .03, .27, loc=(x * .80, .56), sc=(x, 1, 1))
    shape([(-.60, -.62), (.60, -.62), (.61, -.46), (-.61, -.46)], 'hide', .20, .04, .20); shape(ring(.17), 'gold', .10, .05, .42, loc=(0, -.54))
def g_boots():
    for x, z in ((-.46, 0), (.34, .30)):
        shape([(-.28, .95), (.26, .95), (.22, .10), (.30, -.32), (.86, -.56), (.92, -.80), (-.34, -.80), (-.36, -.40), (-.26, .05)], 'hide', .15, .10, z, loc=(x - .14, .02)); shape([(-.42, -.94), (.96, -.94), (.96, -.80), (-.42, -.80)], 'wood', .18, .04, z, loc=(x - .14, .02))
        shape([(-.34, .78), (.32, .78), (.32, .98), (-.34, .98)], 'gold', .19, .05, z + .02, loc=(x - .14, .02)); shape([(-.32, -.12), (.30, -.22), (.32, -.10), (-.30, .0)], 'gold', .19, .03, z + .02, loc=(x - .14, .02))
def g_jade():
    MATS['jade'] = mat('jade', (.16, .50, .33), 0, .18, bump=.02, worn=.3); shape(ring(.86), 'jade', .10, .08, 0, hole=ring(.30), loc=(0, -.16)); shape(ring(.80), 'gold', .13, .015, .03, hole=ring(.765), loc=(0, -.16)); shape(ring(.40), 'gold', .13, .02, .03, hole=ring(.32), loc=(0, -.16))
    for i in range(8): a = i * math.tau / 8; ball(.07, 'jade', (.585 * math.cos(a), -.16 + .585 * math.sin(a), .17), .7)
    shape([(-.06, .55), (.06, .55), (.10, 1.10), (-.10, 1.10)], 'red', .06, .04, .12); ball(.15, 'gold', (0, .80, .20), .9)
def g_cup():
    rod(.62, .16, 'gold', (0, -.98, 0), (-math.pi / 2, 0, 0), .52); rod(.14, .62, 'gold', (0, -.62, 0), (-math.pi / 2, 0, 0), .12); ball(.21, 'gold', (0, -.58, 0), 1); rod(.26, .34, 'gold', (0, -.18, 0), (-math.pi / 2, 0, 0), .60); rod(.60, .78, 'gold', (0, .36, 0), (-math.pi / 2, 0, 0), .72); rod(.76, .12, 'steel', (0, .76, 0), (-math.pi / 2, 0, 0), .76)
    for i in range(-2, 3): a = i * .56; ball(.13, 'red', (.67 * math.sin(a), .34, .67 * math.cos(a)), 1)
    for x in (-1, 1): shape([(.62, .62), (1.02, .55), (1.06, .16), (.60, -.06), (.60, .06), (.94, .22), (.92, .44), (.62, .50)], 'gold', .05, .04, 0, sc=(x, 1, 1))
JOBS = {'logo': logo, 'app': app, 'fr_main': lambda: frame('fr_main', 360, 180, 'red'), 'fr_plain': lambda: frame('fr_plain', 360, 180, 'navy'), 'fr_gold': lambda: frame('fr_gold', 240, 160, 'wood', studs=False), 'fr_panel': lambda: frame('fr_panel', 420, 420, 'hide'), 'fr_foe': lambda: frame('fr_foe', 360, 240, 'red', 'iron', False), 'fr_small': lambda: frame('fr_small', 240, 160, 'navy', studs=False)}
for k, f in dict(ic_war=swords, ic_stand=keep, ic_run=flag, ic_camp=hammer, ic_log=scroll, ic_set=gear, ic_elite=helmet, ic_chest=chest, ic_rest=fire, ic_boss=skull, ic_event=question, ic_realm=crown).items(): JOBS[k] = (lambda k=k, f=f: icon(k, f))
for k, f in dict(g_blade=g_blade, g_mail=g_mail, g_boots=g_boots, g_jade=g_jade, g_cup=g_cup, g_flag=flag).items(): JOBS[k] = (lambda k=k, f=f: thing(k, f))
for k, f in JOBS.items():
    if ONLY and k not in ONLY: continue
    reset(); mats(); f()
