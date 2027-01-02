"""Pictures of the free camp's buildings for its buttons (PG-REQ-359). blender -b --factory-startup --python hallicons.py -- <models dir> <out dir>"""
import bpy,math,sys,os
from mathutils import Vector
A=sys.argv[sys.argv.index('--')+1:]
C={'stone':(.36,.34,.31),'wood':(.24,.13,.065),'roof':(.09,.13,.22),'iron':(.14,.14,.15),'cloth':(.03,.10,.34),'burlap':(.60,.51,.39),'rope':(.42,.32,.18),'ember':(1,.35,.05),'clay':(.36,.16,.09)}
for n in ['hall_keep_iron','hall_keep_wolf','hall_castle_iron','hall_castle_wolf','hall_house_iron','hall_house_wolf','hall_range','hall_stable','hall_college','mark_tower','mark_market','mark_foundry','mark_drill']+[f'hall_{a}_{b}' for b in('jiang','ember') for a in('keep','castle','house')]+['hall_wall']+[f'hall_pride_{a}_{b}' for a in('iron','wolf','jiang','ember') for b in('war','folk')]:
    if not any(x in n for x in os.environ.get('ONLY','').split(',')): continue
    bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; bpy.ops.import_scene.gltf(filepath=f'{A[0]}/{n}.glb'); ob=[o for o in sc.objects if o.type=='MESH']
    for o in ob:
        k=o.name.split('.')[0].split('_')[-1]; m=bpy.data.materials.new(k); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*C.get(k,(.5,.5,.5)),1); b.inputs['Roughness'].default_value=.8
        if k=='ember': b.inputs['Emission Color'].default_value=(1,.35,.05,1); b.inputs['Emission Strength'].default_value=3
        o.data.materials.clear(); o.data.materials.append(m)
    co=bpy.data.objects.new('c',bpy.data.cameras.new('c')); co.data.type='ORTHO'; a=math.radians(60); co.rotation_euler=(a,0,math.radians(28)); sc.collection.objects.link(co); sc.camera=co; bpy.context.view_layer.update()
    R=co.matrix_world.to_3x3(); P=[R.transposed()@(o.matrix_world@v.co) for o in ob for v in o.data.vertices]; lo=[min(p[i] for p in P) for i in range(3)]; hi=[max(p[i] for p in P) for i in range(3)]
    co.data.ortho_scale=max(hi[0]-lo[0],hi[1]-lo[1])*1.06; co.location=R@Vector(((lo[0]+hi[0])/2,(lo[1]+hi[1])/2,hi[2]+10))
    s=bpy.data.lights.new('s','SUN'); s.energy=4; s.angle=.1; s.color=(1,.88,.72); so=bpy.data.objects.new('s',s); so.rotation_euler=(.75,.1,-.7); sc.collection.objects.link(so)
    w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.55,.66,.9,1); w.node_tree.nodes['Background'].inputs[1].default_value=.7
    sc.render.engine='CYCLES'; sc.cycles.samples=40; sc.cycles.use_denoising=False; sc.render.film_transparent=True; sc.render.resolution_x=sc.render.resolution_y=192; sc.view_settings.view_transform='Standard'; sc.render.image_settings.color_mode='RGBA'; sc.render.filepath=f'{A[1]}/{n.replace("mark_","hall_")}.png'; bpy.ops.render.render(write_still=True)
