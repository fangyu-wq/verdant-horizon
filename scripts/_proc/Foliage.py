"""Analytical plant cutouts. Each vein, leaflet and twig is grown from Bezier branches with one stable seed."""
from pathlib import Path
from PIL import Image, ImageDraw
from math import sin,cos,pi
import numpy as np
from scipy.ndimage import distance_transform_edt,gaussian_filter,map_coordinates

folder=Path(__file__).resolve().parents[2]/'assets/Textures/Foliage'
folder.mkdir(exist_ok=True,parents=True)
rng=np.random.default_rng(120918)
u=rng.uniform
S=1536

def setup():
    global canvas,pen,folds,normals
    canvas=Image.new('RGBA',(S,S),(0,0,0,0))
    pen=ImageDraw.Draw(canvas)
    folds=Image.new('RGB',(S,S),(128,128,0))
    normals=ImageDraw.Draw(folds)

def xy(z): return (round(z.real*S),round(z.imag*S))
def pigment(c,k=1):
    return tuple(int(min(255,max(0,v*k))) for v in c)+(255,)
def line(a,b,c,w):
    pen.line([xy(a),xy(b)],fill=c,width=max(1,round(w*S)))

def blade(a,offset,w,curve,c,vein=True):
    d=offset/max(abs(offset),.0001)
    b=d*1j
    centers=[a+offset*t/12+curve*(t*(12-t)/36) for t in range(13)]
    roll=u(-.42,.42)
    lean=u(-.36,.36)
    thickness=u(.32,.79)
    for s in (-1,1):
        k=.94+s*roll*.19
        rim=[xy(o+s*b*(.00002+w*(sin(pi*t/12)**.78)*(1.17-.39*t/12))*u(.95,1.07)) for t,o in enumerate(centers)]
        for t in range(12):
            face=[xy(centers[t]),xy(centers[t+1]),rim[t+1],rim[t]]
            pen.polygon(face,fill=pigment(c,k*(.73+.026*t)))
            tilt=d*(lean+.39*(t/12-.46))+b*(roll+.24*s)
            normals.polygon(face,fill=(int(128+112*tilt.real),int(128+112*tilt.imag),int(255*thickness)))
        if vein:
            for t in [2,4,6,8]:
                o=centers[t]
                line(o,o+offset*.12+b*s*w*.72,pigment(c,k*1.13),w*.035)
    if vein:
        pen.line([xy(o) for o in centers],fill=pigment(c,1.23),width=max(1,round(w*S*.064)))

def export(name):
    # Dilate colour behind alpha for trilinear mips.
    r=np.array(canvas.resize((1024,1024),Image.Resampling.LANCZOS))
    valid=r[:,:,3]>127
    idx=distance_transform_edt(~valid,return_distances=False,return_indices=True)
    # Low-frequency shade between overlapping leaves, vein relief and salt flecks.
    r[:,:,:3]=r[idx[0],idx[1],:3]
    detail=np.asarray(folds.resize((1024,1024),Image.Resampling.LANCZOS))[idx[0],idx[1]].copy()
    flecks=rng.standard_normal(valid.shape).astype('f4')
    grain=gaussian_filter(flecks,2.4)*.081+gaussian_filter(flecks,12.)*.91+.021*flecks
    light=1.09-.178*gaussian_filter(r[:,:,3].astype('f4')/255.,23.)+grain
    r[:,:,:3]=np.clip(r[:,:,:3]*light[:,:,None],0,255).astype('u1')
    if name!='Kentia':
        dy,dx=np.gradient(gaussian_filter(r[:,:,1].astype('f4'),1.14))
        detail[:,:,:2]=np.clip(detail[:,:,:2]-np.stack([dx,dy],axis=2)*1.28,0,255)
        Image.fromarray(detail).save(folder/(name+'Folds.png'))
        (folder/(name+'Folds.xml')).write_bytes((folder.parent/'Habitat/Cuticle.xml').read_bytes())
    Image.fromarray(r).save(folder/(name+'.png'),compress_level=6)
    (folder/(name+'.xml')).write_text('<texture>\n  <srgb enable="true"/>\n  <mipmap enable="true"/>\n'
        '  <filter mode="trilinear"/>\n  <address coord="u" mode="clamp"/>\n  <address coord="v" mode="clamp"/>\n</texture>\n',encoding='utf8')
    print(name,'leaf area',round(valid.mean(),3))

def ficus():
    # A single forked spray, not a circular crown. The branch root is at (.5,0).
    setup()
    wood=(104,89,58)
    def shoot(start,end):
        axis=(end-start)/abs(end-start)
        tint=np.array([u(86,132),u(124,153),u(74,97)])
        tip=start
        for j in range(10):
            p=start+(end-start)*((j+1)/10)+axis*1j*.014*sin(j*.79)
            line(tip,p,pigment(wood),.006-.00046*j)
            if j>0:
                vec=axis*complex(u(.47,.98),(-1)**j*u(.44,1.11))*u(.043,.093)
                blade(p,vec,u(.009,.022),vec*1j*u(-.23,.26),tint*u(.84,1.16))
            tip=p
        blade(tip,axis*.086,.018,axis*.01j,tint*1.09)
    def spine(y):return complex(.5+.033*sin(y*9.),y)
    for j in range(19):
        line(spine(j*.046),spine((j+1)*.046),pigment(wood),.017-.00074*j)
    for j in range(11):
        side=(-1)**j
        t=.069+j*.064
        a=spine(t)
        branch=complex(side*(.35-.18*t)*u(.71,1.14),u(.083,.28)*(1.-.56*t))
        elbow=a+branch*.58-.026j
        line(a,elbow,pigment(wood),.009-.00034*j)
        shoot(elbow,a+branch)
        shoot(elbow,elbow+complex(.052*side,.17*(1.-t*.28)))
        if j%3!=0:shoot((a+elbow)*.5,elbow+complex(.112*side,-.076))
    shoot(spine(.72),spine(.885))
    export("Laurel")

def frond():
    setup()
    for k in range(52):
        y=.034+k*.0168
        r=.409*(sin(pi*y)**.595)
        for side in (-1,1):
            if u()<.09: continue
            w=r*u(.67,1.12)
            tip=complex(side*w,min(u(.16,.31),.953-y))
            color=np.array([u(96,146),u(142,191),u(56,79)])*(.7+y*.28)
            blade(.5+y*1j,tip,u(.011,.023),complex(side*r*.143,-.035),color)
    blade(.5+.78j,.16j,.043,0j,(127,184,66))
    for k in range(96):
        line(.5+k*.01j,.5+(k+1)*.01j,pigment((179,174,74)),.029*(1-k/99))
    export("Kentia")

def flax():
    # A folded blade with feather veins and a few long wind tears along those veins.
    setup()
    y,x=np.mgrid[0:S,0:S].astype('f4')/S
    x=x*2.-1.+.037*np.sin(11*y)
    r=np.abs(x)
    vein=y-r*(.057+.09*y)+.019*x*x
    rib=np.exp(-np.square(x*36.))
    linework=np.cos(vein*317.+.7*np.sin(vein*107.)+x*3.+1.21*np.sin(vein*37.))
    width=(.06+.875*np.maximum(0.,np.sin(y**1.18*pi))**.42)*(.95+.026*np.sin(37.*y+8.*x))
    live=r<width
    for side in (-1,1):
        for t in u(.16,.82,8):
            cut=u(.16,.75)
            live&=~((x*side>cut)&(np.abs(vein-t)<(r-cut)*u(.004,.025)))
    worn=np.clip((r-width+.047+.023*linework)*13.,0.,1.)
    scale=.82+.17*y+.036*linework+.052*np.sin(vein*84.)+.062*x
    rgb=np.stack([75*scale+72*rib+98*worn,127*scale+61*rib,82*scale+21*rib-28*worn],2)
    canvas.paste(Image.fromarray(np.dstack([rgb,live*255]).astype('u1')))
    folds.paste(Image.fromarray(np.stack([128+37*x,128+12*linework,123+65*r-86*rib],2).astype('u1')))
    export("Zamia")

def bark():
    # Signed relief slopes, exposed cork and lichen share a periodic domain.
    noise=np.random.default_rng(29237)
    v,x=np.mgrid[0:1024,0:1024].astype('f4')/1024
    def field(w,h):
        return map_coordinates(noise.standard_normal((h,w),dtype='f4'),[v*h,x*w],mode='grid-wrap')
    x+=.024*field(6,4)+.006*field(16,11)+.002*field(43,32)
    v+=.037*field(6,5)
    bark=field(41,7)+.61*field(86,14)+.28*field(192,28)
    cracks=np.exp(-np.square(bark*2.7))
    chip=field(104,63)+.5*field(272,184)
    relief=.63*np.abs(bark)-.47*cracks+.16*chip+.43*field(18,6)
    dy,dx=[np.roll(relief,1,a)-np.roll(relief,-1,a) for a in (0,1)]
    light=.447+.113*relief+.08*chip+.094*field(8,7)-.16*cracks
    moss=.47+.18*field(7,8)+.091*field(28,32)+.07*chip
    packed=np.stack((.5+.27*dx,.5+.27*dy,light,moss),axis=2)
    Image.fromarray(np.rint(255*np.clip(packed,0,1)).astype('u1')).save(folder/'Bast.png')
    (folder/'Bast.xml').write_text('<texture>\n  <srgb enable="false"/>\n  <mipmap enable="true"/>\n'
        '  <filter mode="trilinear"/>\n  <address coord="u" mode="wrap"/>\n  <address coord="v" mode="wrap"/>\n</texture>\n',encoding='utf8')

ficus()
frond()
flax()
bark()
