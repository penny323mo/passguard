"""Middle level of detail (lod3) made from the finished lod1 mesh files, so no texture has to be baked again. blender -b --python midlod.py -- <units dir> [triangles]"""
import bpy,sys,struct,os,numpy as np
from mathutils.kdtree import KDTree
D,*r=sys.argv[sys.argv.index('--')+1:]; T=int(r[0]) if r else 2900
for f in [f'{D}/{n}_lod1.mesh.bin' for n in('archer','guard','light','axe')]:
    b=open(f,'rb').read(); nv,ni=struct.unpack('<II',b[:8]); o=8; R=np.frombuffer(b,'<f4',nv*12,o).reshape(nv,12); o+=nv*48; BI=np.frombuffer(b,'<f4',nv*4,o).reshape(nv,4).astype(int); o+=nv*16; BW=np.frombuffer(b,'<f4',nv*4,o).reshape(nv,4); o+=nv*16; I=np.frombuffer(b,'<i4',ni,o).reshape(-1,3)
    P,inv=np.unique(np.round(R[:,:3],6),axis=0,return_inverse=True); inv=inv.ravel(); F=inv[I]; ok=(F[:,0]!=F[:,1])&(F[:,1]!=F[:,2])&(F[:,0]!=F[:,2]); I=I[ok]; F=F[ok]
    me=bpy.data.meshes.new('m'); me.from_pydata(P.tolist(),[],F.tolist()); c=I.ravel(); assert len(me.loops)==len(c)
    uv=me.uv_layers.new(name='u'); uv.data.foreach_set('uv',R[c][:,10:12].astype(float).ravel()); me.shade_smooth(); me.normals_split_custom_set(R[c][:,3:6].tolist()); ob=bpy.data.objects.new('m',me); bpy.context.scene.collection.objects.link(ob)
    VN=np.zeros((len(P),3)); np.add.at(VN,inv,R[:,3:6]); VN/=np.linalg.norm(VN,axis=1,keepdims=True)+1e-9; kt=KDTree(len(P)); [kt.insert(p,i) for i,p in enumerate(P)]; kt.balance(); H=np.ptp(P[:,2])
    thin=[any(np.dot(VN[i],VN[j])<-.5 for _,j,_ in kt.find_range(P[i],H*.016)) for i in range(len(P))]
    q=ob.copy(); q.data=me.copy(); bpy.context.scene.collection.objects.link(q); t=T*len(F)/4200; m=q.modifiers.new('d','DECIMATE'); m.ratio=t/len(F); g=q.vertex_groups.new(name='thin'); [g.add([i],1. if z else .0,'REPLACE') for i,z in enumerate(thin)]; m.vertex_group='thin'; m.invert_vertex_group=True; m.vertex_group_factor=1.5; x=q.modifiers.new('n','DATA_TRANSFER'); x.object=ob; x.use_loop_data=True; x.data_types_loops={'CUSTOM_NORMAL'}; x.loop_mapping='POLYINTERP_NEAREST'
    d=q.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); d.calc_tangents(); U=d.uv_layers.active.data
    W=np.zeros((len(P),64)); [np.add.at(W,(inv,BI[:,k]),BW[:,k]) for k in range(4)]; W/=W.sum(1,keepdims=True); kd=KDTree(len(P)); [kd.insert(p,i) for i,p in enumerate(P)]; kd.balance()
    key={}; rec=[]; idx=[]; vw=[]
    for v in d.vertices: h=kd.find_n(v.co,2); a=np.array([1/(x[2]+1e-5) for x in h]); vw.append(sum(W[x[1]]*k for x,k in zip(h,a/a.sum())))
    for p in d.polygons:
        assert p.loop_total==3
        for li in p.loop_indices:
            l=d.loops[li]; k=(l.vertex_index,*np.round(l.normal,2),*np.round(U[li].uv,4),round(l.bitangent_sign))
            if k not in key: key[k]=len(rec); rec.append((*d.vertices[l.vertex_index].co,*l.normal,*l.tangent,l.bitangent_sign,*U[li].uv,l.vertex_index))
            idx.append(key[k])
    rec=np.array(rec); w=np.array(vw)[rec[:,12].astype(int)]; top=np.argsort(-w,1)[:,:4]; tw=np.take_along_axis(w,top,1); tw/=tw.sum(1,keepdims=True)
    with open(f.replace('lod1','lod3'),'wb') as h: h.write(struct.pack('<II',len(rec),len(idx))+rec[:,:12].astype('<f4').tobytes()+top.astype('<f4').tobytes()+tw.astype('<f4').tobytes()+np.array(idx,'<i4').tobytes())
    print('MID',f'{sum(thin)/len(P):.2f} thin',os.path.basename(f),len(rec),'verts',len(idx)//3,'tris')
