"""Timber and gold for the strategy mode's store. blender -b --factory-startup --python resart.py -- <units dir> <out dir>"""
import sys,os; D=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,D)
s_=open(D+'/ways.py').read(); exec(s_[s_.index('src_='):s_.index('def arrow')])
import random; R_=random.Random(4)
wipe(); bark,cut_,cord,iron=mats()
def log(x,z,r,y=.0,tilt=0.): # a felled log, its sawn end towards us
    a=(x,-.52+y,z); b=(x+tilt,.62+y,z+.02); v,f=pole(a,b,r,28,.02,.012); mesh('l',v,f,bark)
    n=28; V=[(x,-.528+y,z)]+[(x+math.cos(i*math.tau/n)*r*.90,-.527+y,z+math.sin(i*math.tau/n)*r*.90) for i in range(n)]; mesh('c',V,[(0,1+(i+1)%n,1+i) for i in range(n)],cut_,False)
    for q in (.72,.48,.26):
        c=bpy.data.curves.new('g','CURVE'); c.dimensions='3D'; c.bevel_depth=.0045; s=c.splines.new('POLY'); s.points.add(27); s.use_cyclic_u=True
        for i in range(28): w=r*q*(1+.05*math.sin(i*.9+x*9)); s.points[i].co=(x+math.cos(i*math.tau/28)*w,-.531+y,z+math.sin(i*math.tau/28)*w,1)
        o=bpy.data.objects.new('g',c); c.materials.append(bark); col.objects.link(o)
for x,z,r,y,t in((-.42,-.36,.205,.02,.03),(.01,-.355,.215,-.04,-.02),(.44,-.365,.200,.03,.02),(-.21,.0,.200,-.02,.04),(.23,.0,.210,.03,-.03),(.01,.345,.190,.0,.02)): log(x,z,r,y,t)
stage((-1.5,-4.2,1.25),(.0,0,-.02),21,1.15,1.2); shoot(f'{OUT}/res_wood.png',512,512,100,96,1.,True)
wipe(); g=gold(); bn=g.node_tree.nodes['Principled BSDF']; bn.inputs['Base Color'].default_value=(.90,.56,.14,1); bn.inputs['Roughness'].default_value=.24
def bar(x,y,z,yaw,tip=0.): # a cast ingot: narrower on top, edges rounded, a stamped hollow
    import bmesh; bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1)
    for v in bm.verts: k=.72 if v.co.z>0 else 1.; v.co=Vector((v.co.x*.62*(.86 if v.co.z>0 else 1.),v.co.y*.30*k,v.co.z*.20))
    top=max(bm.faces,key=lambda f:f.calc_center_median().z); q=bmesh.ops.inset_individual(bm,faces=[top],thickness=.045); [setattr(v.co,'z',v.co.z-.022) for v in top.verts]
    bmesh.ops.bevel(bm,geom=bm.edges[:],offset=.016,segments=3,affect='EDGES'); me=bpy.data.meshes.new('b'); bm.to_mesh(me); bm.free(); o=bpy.data.objects.new('b',me); col.objects.link(o); me.materials.append(g); [setattr(p,'use_smooth',True) for p in me.polygons]; o.location=(x,y,z); o.rotation_euler=(tip,0,yaw)
for x,y,z,a in((-.33,-.12,-.36,.10),(.33,-.08,-.36,-.08),(-.30,.30,-.36,.05),(.32,.32,-.36,.0),(.0,-.02,-.155,.35),(.02,.34,-.155,-.12),(.02,.12,.05,-.20)): bar(x,y,z,a)
for i in range(46): # nuggets about its foot
    a=R_.random()*math.tau; d=.62+.20*R_.random(); r=.035+.05*R_.random(); x,y=math.cos(a)*d,-.05+math.sin(a)*d*.75
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3,radius=r,location=(x,y,-.46+r*.7)); o=bpy.context.object; o.data.materials.append(g)
    from mathutils import noise as N_
    for v in o.data.vertices: v.co*=1+.55*N_.noise(v.co/r*.9+Vector((i*3.,0,0)))
    [setattr(p,'use_smooth',True) for p in o.data.polygons]
stage((-1.2,-4.2,1.9),(.0,0,-.14),22,1.15,1.2); shoot(f'{OUT}/res_gold.png',512,512,100,96,1.,True); print('DONE')
