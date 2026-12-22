"""Blender: dump CMU FBX clips to npz (global bone rotations and heads, Godot axes, metres, 30 fps).
blender -b --factory-startup -P fbx_to_npz.py -- OUT_DIR file.fbx ..."""
import bpy, sys, os
import numpy as np
from mathutils import Matrix
a = sys.argv[sys.argv.index('--') + 1:]; out = a[0]
AX = np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]], float)      # Blender (x,y,z) -> Godot (x,z,-y)
NEED = ['hip','abdomen','chest','neck','head','lCollar','lShldr','lForeArm','lHand','rCollar','rShldr','rForeArm','rHand','lThigh','lShin','lFoot','rThigh','rShin','rFoot']
for f in a[1:]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=f)
    o = next(x for x in bpy.data.objects if x.type == 'ARMATURE')
    act = o.animation_data.action; f0, f1 = int(act.frame_range[0]), int(act.frame_range[1])
    W = np.array(o.matrix_world.to_3x3().normalized())
    rest = np.array([np.array((o.matrix_world @ o.data.bones[n].matrix_local).to_3x3().normalized()) for n in NEED])
    rh = np.array([o.matrix_world @ o.data.bones[n].head_local for n in NEED])
    rt = np.array([o.matrix_world @ o.data.bones[n].tail_local for n in NEED])
    R = np.zeros((f1 - f0 + 1, len(NEED), 3, 3)); H = np.zeros((f1 - f0 + 1, len(NEED), 3))
    for i, fr in enumerate(range(f0, f1 + 1)):
        bpy.context.scene.frame_set(fr)
        for j, n in enumerate(NEED):
            m = o.matrix_world @ o.pose.bones[n].matrix
            R[i, j] = np.array(m.to_3x3().normalized()) @ rest[j].T; H[i, j] = m.translation
    s = 0.01 if rh[4][2] > 20 or rh[4][1] > 20 else 1.0
    np.savez_compressed(os.path.join(out, os.path.basename(f)[:-4] + '.npz'), names=NEED, D=(AX @ R @ AX.T).astype('f4'), H=(H @ AX.T * s).astype('f4'),
        rest_head=rh @ AX.T * s, rest_tail=rt @ AX.T * s, fps=bpy.context.scene.render.fps)
    print('OK', os.path.basename(f), R.shape[0], (rh @ AX.T * s)[[0, 4, 15]].round(2).tolist(), H[0, 0].round(2).tolist())
