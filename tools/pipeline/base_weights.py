"""Blender: automatic (heat) weights of the un-subdivided bodies for the project skeleton -> derived/{male,female}_rig.npz"""
import bpy, numpy as np
D='/Volumes/Ext/GameProjects/StreetKings/source-assets/derived/'
J={'male':dict(hips=(0,.93,.03),spine=(0,1.04,.03),chest=(0,1.21,.01),neck=(0,1.45,.0),head=(0,1.53,.02),top=(0,1.79,.02),clav=(.03,1.42,.0),uarm=(.185,1.385,-.02),farm=(.322,1.155,-.035),hand=(.395,.905,.0),tip=(.405,.72,.02),
     thigh=(.085,.915,.02),shin=(.088,.49,.012),foot=(.095,.095,-.01),toe=(.118,.03,.095),toetip=(.13,.02,.17)),
   'female':dict(hips=(0,.85,.035),spine=(0,.95,.04),chest=(0,1.08,.03),neck=(0,1.285,.005),head=(0,1.36,.015),top=(0,1.61,.02),clav=(.02,1.255,.01),uarm=(.135,1.235,-.01),farm=(.243,1.03,-.022),hand=(.322,.862,.015),tip=(.345,.71,.03),
     thigh=(.075,.835,.03),shin=(.08,.455,.028),foot=(.068,.088,-.005),toe=(.082,.028,.085),toetip=(.09,.02,.15))}
CH=[('hips','hips','spine',None),('spine','spine','chest','hips'),('chest','chest','neck','spine'),('neck','neck','head','chest'),('head','head','top','neck')]
LM=[('clav','clav','uarm','chest'),('uarm','uarm','farm','clav'),('farm','farm','hand','uarm'),('hand','hand','tip','farm'),('thigh','thigh','shin','hips'),('shin','shin','foot','thigh'),('foot','foot','toe','shin'),('toe','toe','toetip','foot')]
for sex in J:
    bpy.ops.wm.read_factory_settings(use_empty=True); z=np.load(D+sex+'_1.npz'); v=z['v']; f=z['f']
    b=lambda p:(p[0],-p[2],p[1])
    me=bpy.data.meshes.new('m'); me.from_pydata([b(p) for p in v],[],[list(dict.fromkeys(q)) for q in f.tolist()]); o=bpy.data.objects.new('m',me); bpy.context.collection.objects.link(o)
    ar=bpy.data.armatures.new('a'); ao=bpy.data.objects.new('a',ar); bpy.context.collection.objects.link(ao); bpy.context.view_layer.objects.active=ao; bpy.ops.object.mode_set(mode='EDIT')
    names=[]
    def mk(n,h,t,p):
        e=ar.edit_bones.new(n); e.head=b(h); e.tail=b(t); names.append(n)
        if p: e.parent=ar.edit_bones[p]
    j=J[sex]
    for n,h,t,p in CH: mk(n,j[h],j[t],p)
    for s,sg in(('L',1),('R',-1)):
        m=lambda q:(q[0]*sg,q[1],q[2])
        for n,h,t,p in LM: mk(n+s,m(j[h]),m(j[t]),p if p in('chest','hips') else p+s)
    bpy.ops.object.mode_set(mode='OBJECT'); o.select_set(True); ao.select_set(True); bpy.ops.object.parent_set(type='ARMATURE_AUTO')
    W=np.zeros((len(v),len(names))); gi={g.index:g.name for g in o.vertex_groups}
    for i,x in enumerate(me.vertices):
        for g in x.groups: W[i,names.index(gi[g.group])]=g.weight
    un=(W.sum(1)<1e-4).sum(); np.savez(D+sex+'_rig.npz',v=v,f=f,w=W,names=names,joints=np.array([list(k) for k in j.values()]),jn=list(j.keys())); print('OK',sex,names,'unweighted',un)
