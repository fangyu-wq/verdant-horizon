"""Seamless, advected cumulus noise for Tempest.shader. Two half-float channels.

Red holds wind-eroded crown detail. Green holds larger rising plumes.
Both fields live on a periodic 3D torus, with no border duplication.
"""
from pathlib import Path
import struct
import numpy as np
from scipy.ndimage import map_coordinates
from scipy.spatial import cKDTree

DEST=Path(__file__).resolve().parents[2]/'assets/Textures/Sky/Westerly.dds'
N=128

def normalized(x):
    return (x-x.mean())/max(1.e-7,x.std())

def fields():
    rng=np.random.default_rng(271290)
    points=(np.indices((N,N,N),dtype='f')+.5)/N
    def gust(w):
        return normalized(map_coordinates(rng.standard_normal((w,)*3).astype('f'),
                                          points*w,order=3,mode='grid-wrap'))

    def billow(w):
        # Round each cell, retaining a sharper crease on its lee side.
        sites=np.indices((w,w,w)).reshape(3,-1).T
        centers=(sites+rng.uniform(.065,.935,sites.shape))/w
        tree=cKDTree(centers,boxsize=1.)
        p=points.reshape(3,-1).T
        r=np.empty(len(p),dtype='f')
        for k in range(0,len(p),65536):
            d=tree.query(p[k:k+65536],k=2,workers=2)[0]*w
            r[k:k+len(d)]=np.exp(-1.95*d[:,0]**2)+np.minimum(d[:,1]-d[:,0],.29)*.41
        return normalized(r.reshape(N,N,N))

    large,small=billow(6),billow(15)
    body=normalized(.735*large+.38*small+.354*gust(5)+.192*gust(12)+.097*gust(30)+.049*gust(63))
    edge=normalized(.585*billow(10)+.38*billow(21)+.31*gust(13)+.195*gust(34)+.098*gust(54))
    return np.clip(np.stack((.539+.158*edge,.459+.183*body),axis=-1),0.,1.)

def main():
    data=fields().astype('<f2')
    assert data.shape==(N,N,N,2) and np.isfinite(data).all()
    assert min(len(np.unique(data[...,i])) for i in range(2))>2000
    # DDSD_DEPTH, 3D texture, DXGI_FORMAT_R16G16_FLOAT, single level, linear.
    hdr=[124,0x80100f,N,N,N*4,N,1]+[0]*11
    hdr += [32,4,0x30315844,0,0,0,0,0,0x1008,0x200000,0,0,0,34,4,0,1,0]
    payload=struct.pack('<4s36I',b'DDS ',*hdr)+data.tobytes()
    DEST.parent.mkdir(exist_ok=True,parents=True)
    DEST.write_bytes(payload)
    assert DEST.read_bytes()==payload
    print('Westerly 128^3, RG16F',len(payload))

if __name__=='__main__':
    main()
