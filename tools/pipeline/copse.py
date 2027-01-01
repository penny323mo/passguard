"""Trees and boulders of the free camp (PG-REQ-359), seen once from the game's own angle: the eye there never turns, so a picture is as good as the tree. blender -b --factory-startup --python copse.py -- <source-assets> <out.png> [cell px]
Sheet of 4 x 3 cells. The foot of each thing stands at the middle of its cell, 22 % above the lower edge; a cell is 2.6 high for trees and 1.3 for what lies low."""
import bpy,sys,math,os
from mathutils import Vector
A=sys.argv[sys.argv.index('--')+1:]; S,OUT=A[0],A[1]; PX=int(A[2]) if len(A)>2 else 256; PITCH=math.radians(50)
def col(rgb):
    def f(o):
        for m in {s.material for s in o.material_slots if s.material}:
            b=next((n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED'),None)
            if not b: continue
            b.inputs['Roughness'].default_value=.9; b.inputs['Specular IOR Level'].default_value=.15
            i=b.inputs['Base Color']
            if i.links and rgb:
                q=m.node_tree.nodes.new('ShaderNodeMix'); q.data_type='RGBA'; q.blend_type='MULTIPLY'; q.inputs[0].default_value=1; m.node_tree.links.new(i.links[0].from_socket,q.inputs[6]); q.inputs[7].default_value=(*rgb,1); m.node_tree.links.new(q.outputs[2],i)
    return f
T=[('island_tree_02',2.0,0,(.9,1,.8)),('island_tree_02',1.8,140,(1.05,1,.72)),('tree_small_02',2.3,0,(1.5,1.05,.62)),('tree_small_02',2.1,200,(1.3,1,.6)),
   ('pine_sapling_small',2.3,0,(1,1,.8)),('pine_sapling_small',2.1,120,(1.1,1.05,.75)),('searsia_lucida',1.1,0,(1,1,.85)),('shrub_04',.7,0,(1,1,.85)),
   ('boulder_01',.75,0,(.62,.70,.80)),('boulder_01',.6,130,(.62,.70,.80)),('namaqualand_boulder_02',.75,40,(.66,.76,.90)),('rock_moss_set_01',.55,0,None)]
done=[]
for i,(n,h,rz,c) in enumerate(T):
    bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
    bpy.ops.import_scene.gltf(filepath=f'{S}/environments/{n}/{n}_1k.gltf'); ob=[o for o in bpy.context.scene.objects if o.type=='MESH']
    if len(ob)>1: # a set of several: the largest one stands for it
        big=max(ob,key=lambda o:o.dimensions.z*o.dimensions.x); near=[o for o in ob if (o.matrix_world.translation-big.matrix_world.translation).length<.01] if n.startswith('tree_small') or n.startswith('island') else [big]; [bpy.data.objects.remove(o) for o in ob if o not in near]; ob=near
    P=[o.matrix_world@Vector(v) for o in ob for v in o.bound_box]; lo=Vector(min(p[k] for p in P) for k in range(3)); hi=Vector(max(p[k] for p in P) for k in range(3)); tall=hi.z-lo.z
    size=h/max(tall,.55*max(hi.x-lo.x,hi.y-lo.y)); e=bpy.data.objects.new('e',None); sc.collection.objects.link(e)
    for o in ob: mw=o.matrix_world.copy(); o.parent=None; o.matrix_world=mw; o.parent=e; col(c)(o)
    from mathutils import Matrix
    e.matrix_world=Matrix.Rotation(math.radians(rz),4,'Z')@Matrix.Scale(size,4)@Matrix.Translation((-(lo.x+hi.x)/2,-(lo.y+hi.y)/2,-lo.z))
    s=bpy.data.lights.new('s','SUN'); s.energy=4.2; s.angle=.08; s.color=(1,.90,.76); so=bpy.data.objects.new('s',s); so.rotation_euler=Vector((-.63,.39,-.67)).to_track_quat('-Z','Y').to_euler(); sc.collection.objects.link(so)
    w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.55,.66,.85,1); w.node_tree.nodes['Background'].inputs[1].default_value=.55
    high=2.6 if i<6 else 1.3; cam=bpy.data.cameras.new('c'); cam.type='ORTHO'; cam.ortho_scale=high; co=bpy.data.objects.new('c',cam); up=Vector((0,math.sin(PITCH),math.cos(PITCH))); co.location=up*(high*.28)+Vector((0,-math.cos(PITCH),math.sin(PITCH)))*30; co.rotation_euler=(math.pi/2-PITCH,0,0); sc.collection.objects.link(co); sc.camera=co
    sc.render.engine='CYCLES'; sc.cycles.samples=48; sc.cycles.use_denoising=False; sc.cycles.transparent_max_bounces=24; sc.render.film_transparent=True; sc.render.resolution_x=sc.render.resolution_y=PX; sc.view_settings.view_transform='Standard'; sc.render.image_settings.color_mode='RGBA'; f=f'{OUT}.{i}.png'; sc.render.filepath=f; bpy.ops.render.render(write_still=True); done.append(f); print('CELL',i,n,round(tall,2))
im=bpy.data.images.new('sheet',PX*4,PX*3,alpha=True); import array; px=array.array('f',[0.0])*(PX*4*PX*3*4)
for i,f in enumerate(done):
    q=bpy.data.images.load(f); d=q.pixels[:]; cx=i%4; cy=2-i//4
    for y in range(PX): a=((cy*PX+y)*PX*4+cx*PX)*4; px[a:a+PX*4]=array.array('f',d[y*PX*4:(y+1)*PX*4])
    os.remove(f)
im.pixels=px[:]; im.filepath_raw=OUT; im.file_format='PNG'; im.save()
