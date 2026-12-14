"""Spatial coordinates of the delivered H3.5 scan. Metres, Y up, +Z forward in UrhoX.

Only convert units and handedness. No fitting of the face, no remeshing. The
original GLB has separate vertices at UV seams. Work on its welded topology
for influences, then scatter to the untouched 30,260 input points.
"""
from pathlib import Path
import hashlib
import io
import numpy as np
from PIL import Image
from scipy.sparse import coo_matrix, diags
from scipy.sparse.csgraph import connected_components
from Transfer import GLB, folder

project=Path(__file__).resolve().parents[3]
source=project/'.cache/tripo/Neris_Tripo_H35.glb'
textures=project/'assets/Textures/Neris'
signature='f7ed4179bf6a21f6567e0544a9b85f42e598aff5b5e410143f724f780688cd10'
surfaces=['NerisSkin','NerisHair','NerisWeave','NerisGlaze','NerisHide','NerisFocus']

def unit(v):
    return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-8)

def ease(a,b,v):
    t=np.clip((v-a)/(b-a),0.,1.)
    return t*t*(3.-2.*t)

class Scan:
    def __init__(self):
        doc=GLB(source)
        assert hashlib.sha256(doc.binary).hexdigest()==signature, 'Unexpected Neris source revision'
        part=doc.data['meshes'][0]['primitives'][0]
        v=doc.data['bufferViews'][doc.data['images'][0]['bufferView']]
        start=doc.start+v.get('byteOffset',0)
        self.jpeg=doc.binary[start:start+v['byteLength']]
        self.rgb=np.asarray(Image.open(io.BytesIO(self.jpeg)).convert('RGB'))
        assert self.rgb.shape==(4096,4096,3)
        vectors=part['attributes']
        mirror=np.array([-1,1,1],np.float32)
        self.pos=doc.array(vectors['POSITION'])*mirror*1.710
        self.normal=doc.array(vectors['NORMAL'])*mirror
        self.uv=doc.array(vectors['TEXCOORD_0'])
        self.tri=doc.array(part['indices']).reshape(-1,3)[:,[0,2,1]].astype(np.int32)
        assert len(self.tri)==49672 and len(self.pos)==30260
        assert abs(self.pos[:,1].min())<1e-6 and abs(self.pos[:,1].max()-1.71)<1e-6
        self.p,self.orig,self.mapping=np.unique(self.pos,axis=0,return_index=True,return_inverse=True)
        self.mapping=self.mapping.reshape(-1)
        self.faces=self.mapping[self.tri]
        edges=np.column_stack((self.faces.ravel(),self.faces[:,[1,2,0]].ravel()))
        self.edges=np.unique(np.sort(edges,axis=1),axis=0)
        assert len(self.p)==24708 and len(self.edges)==74508
        u,v=(self.uv*4096).astype(int).clip(0,4095).T
        self.color=np.zeros_like(self.p)
        np.add.at(self.color,self.mapping,self.rgb[v,u])
        self.color/=np.bincount(self.mapping)[:,None]

    def island(self,region,seed):
        # Use the surface graph rather than spatial nearness across the gap
        # between cape and trousers or between fingers and thumb.
        edges=self.edges[region[self.edges].all(axis=1)]
        size=len(region)
        graph=coo_matrix((np.ones(len(edges)),edges.T),shape=(size,size))
        labels=connected_components(graph,directed=False)[1]
        closest=np.argmin(np.linalg.norm(self.p-seed,axis=1)+(~region)*50.)
        return labels==labels[closest]

    def neighbours(self):
        a,b=self.edges.T
        d=np.linalg.norm(self.p[a]-self.p[b],axis=1)
        adjacency=coo_matrix((1./np.maximum(.004,d),(a,b)),shape=(len(self.p),)*2)
        matrix=adjacency+adjacency.T
        return diags(1./np.maximum(np.asarray(matrix.sum(axis=1)).ravel(),.001))@matrix

    def anatomy(self):
        x,y,z=self.p.T
        aw=np.abs(x)
        self.cape=self.island(y<1.245,[0,.47,-.15])
        self.arms=(self.island(y<1.220,[.4,.96,.06]) | self.island(y<1.220,[-.4,.96,.06]))
        self.apron=self.island(y<.874,[0,.75,.15])
        self.back=self.island(y<.853,[0,.79,-.085])
        self.separate=self.island(y<.8,[.105,.32,0]) | self.island(y<.8,[-.105,.32,0])
        assert self.cape.sum()==1890 and self.apron.sum()==272 and self.back.sum()==135
        assert not np.any(self.arms & self.cape) and self.arms.sum()>4100
        self.braid_ends=np.zeros_like(self.cape)
        for s in (-1,1):
            for x0 in (.076,.098):
                self.braid_ends|=self.island((y<1.195)&(z>.136)&(aw>.059),[x0*s,1.17,.157])
