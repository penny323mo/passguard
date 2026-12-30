"""Explosion and dust, simulated as real fluid (Mantaflow) and rendered in depth.
blender -b --factory-startup --python fluidart.py -- <boom|dust> (dust: the same burst, unlit from within, of pale earth) <work dir> [grid] [pixels] [samples]"""
import bpy,sys,math,os
from mathutils import Vector
A=sys.argv[sys.argv.index('--')+1:]; kind,out=A[0],os.path.abspath(A[1]); grid=int(A[2]) if len(A)>2 else 96; px=int(A[3]) if len(A)>3 else 256; spp=int(A[4]) if len(A)>4 else 32
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; boom=True; dusty=kind=='dust'; F=64 if boom else 48; sc.frame_start=1; sc.frame_end=F; sc.render.fps=30; sc.use_gravity=True
bpy.ops.mesh.primitive_cube_add(size=4,location=(0,0,1.7)); D=bpy.context.object; D.scale=(1,1,1.0); m=D.modifiers.new('f','FLUID'); m.fluid_type='DOMAIN'; d=m.domain_settings
d.domain_type='GAS'; d.resolution_max=grid; d.cache_directory=f'{out}/cache_{kind}'; d.cache_type='ALL'; d.cache_frame_start=1; d.cache_frame_end=F; d.use_adaptive_domain=False; d.vorticity=1.1 if boom else .9; d.alpha=.35 if boom else .0; d.beta=1.9 if boom else .0; d.use_dissolve_smoke=True; d.dissolve_speed=52 if boom else 44; d.use_dissolve_smoke_log=True
d.burning_rate=.33; d.flame_smoke=.75; d.flame_vorticity=1.8; d.flame_max_temp=2.6; d.flame_ignition=1.3; d.use_noise=True; d.noise_scale=2; d.noise_strength=.9; d.time_scale=1.0; d.cfl_condition=3
for s in('use_collision_border_bottom',): setattr(d,s,True)
for s in('front','back','left','right','top'): setattr(d,'use_collision_border_'+s,False)
import random; random.seed(4)
def jet(at,r,v,on,off,fuel):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3,radius=r,location=at); o=bpy.context.object; q=o.modifiers.new('f','FLUID'); q.fluid_type='FLOW'; f=q.flow_settings; f.flow_type='BOTH' if boom else 'SMOKE'; f.flow_behavior='INFLOW'; f.use_initial_velocity=True; f.velocity_coord=v; f.velocity_normal=1.2; f.fuel_amount=fuel; f.density=1.; f.temperature=2. if boom else .1; f.surface_distance=.6; f.subframes=4
    f.use_inflow=True; f.keyframe_insert('use_inflow',frame=on); f.use_inflow=False; f.keyframe_insert('use_inflow',frame=off); o.hide_render=True
if boom:
    jet((0,0,.32),.30,(0,0,4.5),1,5,1.7)
    for i in range(13): a=i*math.tau/13+random.random()*.6; k=random.uniform(2.5,7.5); jet((math.cos(a)*.22,math.sin(a)*.22,.28),random.uniform(.09,.15),(math.cos(a)*k,math.sin(a)*k,random.uniform(1.5,7.5)),1,random.choice((4,5,6)),1.6)
else:
    for i in range(26): # a puff thrown out on every side
        y_=1-2*(i+.5)/26; q_=i*2.39996; d_=Vector((math.cos(q_)*math.sqrt(1-y_*y_),math.sin(q_)*math.sqrt(1-y_*y_),y_)); k=random.uniform(1.5,2.5); jet(Vector((0,0,1.5))+d_*.26,random.uniform(.11,.16),d_*k,1,random.choice((4,5,6)),1.)
mt=bpy.data.materials.new('v'); D.data.materials.clear(); D.data.materials.append(mt); mt.use_nodes=True; t=mt.node_tree; t.nodes.clear(); L=t.links.new; o=t.nodes.new('ShaderNodeOutputMaterial'); p=t.nodes.new('ShaderNodeVolumePrincipled'); L(p.outputs[0],o.inputs['Volume'])
den=t.nodes.new('ShaderNodeAttribute'); den.attribute_name='density'; fl=t.nodes.new('ShaderNodeAttribute'); fl.attribute_name='flame'
def M(op,a,b): n=t.nodes.new('ShaderNodeMath'); n.operation=op; [L(v,n.inputs[i]) if hasattr(v,'links') else setattr(n.inputs[i],'default_value',v) for i,v in enumerate((a,b))]; return n.outputs[0]
p.inputs['Color'].default_value=(.70,.70,.70,1) if dusty else (.13,.105,.09,1) if boom else (.74,.74,.74,1); L(M('MULTIPLY',den.outputs['Fac'],(15. if dusty else 26.) if boom else 17.),p.inputs['Density']); p.inputs['Density Attribute'].default_value=''
if not dusty:
    r=t.nodes.new('ShaderNodeValToRGB'); L(fl.outputs['Fac'],r.inputs[0]); e=r.color_ramp.elements; e[0].position=.02; e[0].color=(.22,.006,.0,1); e[1].position=.98; e[1].color=(1,.62,.24,1); [setattr(e.new(q),'color',(*c,1)) for q,c in((.30,(.55,.022,.001)),(.62,(1,.13,.008)),(.84,(1,.33,.05)))]; L(r.outputs[0],p.inputs['Emission Color']); L(M('MULTIPLY',M('POWER',fl.outputs['Fac'],3.0),190.),p.inputs['Emission Strength'])
def sun(rot,e,c): l=bpy.data.objects.new('s',bpy.data.lights.new('s','SUN')); l.data.energy=e; l.data.color=c; l.data.angle=.2; l.rotation_euler=rot; sc.collection.objects.link(l)
sun((.75,-.75,0),7.5 if dusty else 4.2,(1,.93,.84)); w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.55,.65,.85,1); w.node_tree.nodes['Background'].inputs[1].default_value=.28 if dusty else .6
c=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(c); sc.camera=c; to=Vector((0,0,1.0 if boom else 1.5)); eye=to+Vector((0,-math.cos(.75),math.sin(.75)))*9; c.location=eye; c.rotation_euler=(eye-to).to_track_quat('Z','Y').to_euler(); c.data.type='ORTHO'; c.data.ortho_scale=2.7 if boom else 2.7
D.select_set(True); bpy.context.view_layer.objects.active=D; print('BAKE'); bpy.ops.fluid.bake_all(); print('BAKED')
sc.render.engine='CYCLES'; q=bpy.context.preferences.addons['cycles'].preferences; q.compute_device_type='METAL'; q.get_devices(); [setattr(x,'use',True) for x in q.devices]; sc.cycles.device='GPU'; sc.cycles.samples=spp; sc.cycles.use_denoising=True; sc.cycles.volume_bounces=3; sc.cycles.volume_step_rate=.6; sc.render.film_transparent=True; sc.render.image_settings.file_format='PNG'; sc.render.image_settings.color_mode='RGBA'; sc.view_settings.view_transform='AgX' if not dusty else 'Standard'; sc.render.resolution_x=sc.render.resolution_y=px; sc.render.resolution_percentage=100
for f in (list(range(1,25))+[26,29,32,36,40,45,50,56] if not dusty else [4,6,8,10,12,14,16,18,20,22,24,27,30,33,36,40]): sc.frame_set(f); sc.render.filepath=f'{out}/{kind}_{f:03d}.png'; bpy.ops.render.render(write_still=True)
