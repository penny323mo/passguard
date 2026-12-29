"""Pictures of the four landmarks for their cards, path traced from the models the game stands on the field. blender -b --factory-startup --python markart.py -- <units dir> <out dir>"""
import sys,os; D=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,D); ENV=os.path.abspath(D+'/../../game/assets/env')
s_=open(D+'/ways.py').read(); exec(s_[s_.index('src_='):s_.index('def arrow')])
for name_,z_,tall_ in(('tower',.0,1.0),('market',.05,.62),('foundry',.05,.86),('drill',.0,.80)):
    wipe(); bark,cut_,cord,iron=mats(); stone_=plain('st',(.36,.35,.32),.85); KIT_=dict(stone=stone_,wood=bark,iron=iron,rope=cord,burlap=plain('bu',(.42,.31,.18),.9),cloth=plain('cl',(.05,.12,.34),.8),roof=plain('ro',(.07,.15,.36),.6),ember=plain('em',(1.,.3,.04),.5))
    b_=KIT_['ember'].node_tree.nodes['Principled BSDF']; b_.inputs['Emission Color'].default_value=(1.,.28,.04,1); b_.inputs['Emission Strength'].default_value=2.
    had_=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{ENV}/mark_{name_}.glb'); new_=[o for o in bpy.data.objects if o not in had_ and o.type=='MESH']; hub_=bpy.data.objects.new('hub',None); col.objects.link(hub_)
    for o in new_:
        if o.name not in col.objects: col.objects.link(o)
        o.parent=hub_; o.data.materials.clear(); o.data.materials.append(KIT_[o.name.split('.')[0].split('_')[1]])
    k_=.62/tall_ if name_=='tower' else .68; hub_.scale=(k_,)*3; hub_.location=(0,0,-.60 if name_=='tower' else -.40); hub_.rotation_euler=(0,0,math.radians(24))
    stage((-1.0,-4.2,2.3),(0,0,.0),16,1.15,1.2); shoot(f'{OUT}/mark_{name_}.png',512,512,100,72,-.1,True)
print('DONE')
