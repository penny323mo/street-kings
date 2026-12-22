"""Blender: CC0 stylized bodies -> npz (Godot axes, facing +Z), plus an un-subdivided version."""
import bpy, glob, bmesh, numpy as np
S='/Volumes/Ext/GameProjects/StreetKings/source-assets/'
b=glob.glob(S+'characters/human-base-meshes/*/human_base_meshes_bundle.blend')[0]
bpy.ops.wm.read_factory_settings(use_empty=True)
with bpy.data.libraries.load(b) as (a,c): c.objects=['GEO-body_male_stylized','GEO-body_female_stylized']
for o,n in zip(c.objects,('male','female')):
    bpy.context.scene.collection.objects.link(o)
    for lvl in (0,1):
        if lvl:
            m=o.modifiers.new('d','DECIMATE'); m.decimate_type='UNSUBDIV'; m.iterations=2
        me=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh() if lvl else o.data
        bpy.context.view_layer.update()
        if lvl: me=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
        v=np.array([x.co for x in me.vertices]); v=np.stack([v[:,0],v[:,2],-v[:,1]],1)
        f=[list(p.vertices) for p in me.polygons]; q=np.array([(p+[p[-1]])[:4] if len(p)<4 else p[:4] for p in f])
        big=sum(len(p)>4 for p in f)
        np.savez(S+f'derived/{n}_{lvl}.npz',v=v,f=q); print('OK',n,lvl,len(v),len(q),'ngons',big,v.min(0).round(3),v.max(0).round(3))
