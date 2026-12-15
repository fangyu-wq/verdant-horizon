"""Blender 5.2 authoring pass for the supplied Tripo H3.5 model.

Bind.py has prepared joint centres and up to four normalized influences on
the original indexed surface. Blender owns the armature, Mikk tangents,
split normals, per-material primitives and inverse bind matrices.
"""
from pathlib import Path
import sys
import bpy
import numpy as np
sys.dont_write_bytecode=True
project=Path(__file__).resolve().parents[3]
folder=project/'.cache/verdant/atelier'

def zup(p):
    return np.asarray(p)[...,[0,2,1]]*np.array([1.,-1.,1.],dtype='f4')

def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    data=np.load(folder/'bind.npz',allow_pickle=False)
    p=data['positions']
    faces=data['faces']
    assert len(p)==30260 and len(faces)==49672
    mesh=bpy.data.meshes.new('Tripo_H35')
    mesh.from_pydata(zup(p).tolist(),[],faces.tolist())
    obj=bpy.data.objects.new('Neris',mesh)
    bpy.context.collection.objects.link(obj)
    base=bpy.data.images.load(str(project/'assets/Textures/Neris/BaseColor.png'))
    for surface in data['materials']:
        mat=bpy.data.materials.new(str(surface))
        mat.use_nodes=True
        nodes=mat.node_tree.nodes
        bsdf=next(n for n in nodes if n.type=='BSDF_PRINCIPLED')
        image=nodes.new('ShaderNodeTexImage')
        image.image=base
        mat.node_tree.links.new(image.outputs['Color'],bsdf.inputs['Base Color'])
        mesh.materials.append(mat)
    mesh.polygons.foreach_set('material_index',data['slots'])
    mesh.polygons.foreach_set('use_smooth',np.ones(len(faces),dtype=bool))
    uv=mesh.uv_layers.new(name='Tripo')
    loops=data['uv'][faces.ravel()].copy()
    loops[:,1]=1.-loops[:,1]
    uv.data.foreach_set('uv',loops.ravel())
    mesh.update()
    mesh.normals_split_custom_set_from_vertices(zup(data['normals']).tolist())
    mesh.calc_tangents(uvmap='Tripo')
    arm=bpy.data.armatures.new('NerisRig')
    root=bpy.data.objects.new('Expedition',arm)
    bpy.context.collection.objects.link(root)
    root.select_set(True)
    bpy.context.view_layer.objects.active=root
    bpy.ops.object.mode_set(mode='EDIT')
    names=[str(n) for n in data['bones']]
    for key,parent,point in zip(names,data['parents'],zup(data['origins'])):
        bone=arm.edit_bones.new(key)
        bone.head=point
        bone.tail=point+[0,.036,0]
        if parent: bone.parent=arm.edit_bones[str(parent)]
    bpy.ops.object.mode_set(mode='OBJECT')
    obj.parent=root
    deform=obj.modifiers.new('Neris H3.5','ARMATURE')
    deform.object=root
    groups=[obj.vertex_groups.new(name=k) for k in names]
    for i,(indices,weights) in enumerate(zip(data['ids'],data['weights'])):
        for k,w in zip(indices,weights):
            if w>0.:groups[k].add([i],float(w),'REPLACE')
    obj.select_set(True)
    output=folder/'Neris.glb'
    result=bpy.ops.export_scene.gltf(filepath=str(output),check_existing=False,export_format='GLB',
        use_selection=True,export_yup=True,export_tangents=True,export_skins=True,
        export_animations=False,export_leaf_bone=False,export_influence_nb=4,export_apply=False,
        export_image_format='AUTO',export_morph=False)
    assert 'FINISHED' in result
    print('VH/TAILOR Tripo H3.5',len(arm.bones),'bones',len(mesh.vertices),'vertices',
          len(mesh.polygons),'faces',len(mesh.materials),'slots',output)

if __name__=='__main__':build()
