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
            pen.polygon(face,fill=pigment(c,k*(.68+.031*t+.04*cos(t*2.83+lean))))
            tilt=d*(lean+.39*(t/12-.46))+b*(roll+.24*s)
            normals.polygon(face,fill=(int(128+112*tilt.real),int(128+112*tilt.imag),int(255*thickness)))
        if vein:
            for t in [2,4,6,8,10]:
                o=centers[t]
                line(o,o+offset*.123+b*s*w*.72,pigment(c,k*(.92+.018*t)),w*.028)
    if vein:
        pen.line([xy(o) for o in centers],fill=pigment(c,1.12),width=max(1,round(w*S*.049)))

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
    dy,dx=np.gradient(gaussian_filter(r[:,:,1].astype('f4'),1.14))
    detail[:,:,:2]=np.clip(detail[:,:,:2]-np.stack([dx,dy],axis=2)*1.28,0,255)
    if name!='Zamia':
        # The left page carries the whole spray; the right page unwraps two
        # individual leaves. Keep them in the same two samplers in every LOD.
        rough=np.clip(184.-.29*detail[:,:,2]+grain*89,88,222).astype('u1')
        detail=np.dstack([detail,rough])
        a,b=lamina(name=='Kentia',0),lamina(name=='Kentia',1)
        r=np.hstack((r,a[0],b[0]))
        detail=np.hstack((detail,a[1],b[1]))
    # Keep the full cutout. Start the relief at mip 1, averaging all channels
    # independently: the fourth is wax roughness, not alpha coverage.
    h,w,c=detail.shape
    detail=detail.reshape(h//2,2,w//2,2,c).mean(axis=(1,3)).round().astype('u1')
    # Zamia has no roughness plane, but still needs RGBA for Vulkan mip generation.
    Image.fromarray(detail).convert('RGBA').save(folder/(name+'Folds.png'))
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
        tint=np.array([u(94,139),u(136,162),u(77,103)])
        tip=start
        for j in range(10):
            p=start+(end-start)*((j+1)/10)+axis*1j*.014*sin(j*.79)
            line(tip,p,pigment(wood),.006-.00046*j)
            if j>0:
                vec=axis*complex(u(.44,.95),(-1)**j*u(.62,1.12))*u(.05,.098)
                blade(p,vec,u(.011,.021),vec*1j*u(-.18,.19),tint*u(.82,1.13))
            tip=p
        blade(tip,axis*.086,.018,axis*.01j,tint*1.09)
    def spine(y):return complex(.5+.033*sin(y*9.),y)
    for j in range(19):
        line(spine(j*.046),spine((j+1)*.046),pigment(wood),.017-.00074*j)
    for j in range(11):
        side=(-1)**j
        t=.069+j*.064
        a=spine(t)
        branch=complex(side*(.341-.164*t)*u(.64,1.09),u(.127,.31)*(1.-.6*t))
        elbow=a+branch*(.34+.16*cos(j*2.73))-.017j
        line(a,elbow,pigment(wood),.009-.00034*j)
        shoot(elbow,a+branch)
        shoot(elbow,elbow+complex(.076*side,.19*(1.-t*.31)))
        if j%3!=0:shoot(a,elbow+complex(.145*side,-.068))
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

def lamina(palm,age):
    # Positions follow the tapered mesh, rather than cropping an ellipse out
    # of a second ellipse. Height, transmission and wax follow the same veins.
    noise=np.random.default_rng(29237+age+2*palm)
    v,x=np.mgrid[0:1024,0:512].astype('f4')/1024
    def field(w,h):
        return map_coordinates(noise.standard_normal((h,w),dtype='f4'),[v*h,2*x*w],mode='reflect')
    stipple=field(193,343)
    flecks=field(53,87)
    mottling=.58*field(7,13)+.31*field(16,36)+.16*flecks+.054*stipple
    across=x*4.-1.+.011*np.sin(11*v+age)
    r=np.abs(across)
    ridge=np.exp(-np.square(r*(23+36*v)))
    if palm:
        seam=across+.012*np.sin(4*v+age)+.0017*flecks
        pleats=np.cos(51*seam)+.44*np.cos(169*seam)+.27*np.cos(282*seam)
        veins=.49+.28*pleats
        folds=.085*pleats+.14*np.sin(seam*12)+.05*field(102,6)
        edge=.97-.096*v-.103*v**5
        dry=np.clip((v-1.04+.196*age+.074*mottling+.042*pleats)*8.,0,1)
    else:
        # Secondary veins fan from the midrib and arc towards the drip tip.
        run=v-r*(.106+.092*v)+.051*r**3+.013*np.sin(16*v+age)+.017*across
        phase=run*8.7+.091*np.sin(35*run)+.009*flecks
        web=np.abs(np.sin(pi*phase))
        veins=np.exp(-np.square(web*(8+7*r)))*(1.-r**3)
        fine=np.exp(-np.square(np.sin(pi*(phase*4+.29*np.sin(across*11)))*6))
        folds=.172*np.sin(web*1.4)+.088*veins+.031*fine+.075*np.sin(phase*3.+across*5.)
        edge=.96+.018*np.sin(63*v)+.021*flecks
        dry=np.clip((r-.94+.043*age+.05*mottling)*9,0,1)
    # Salt burn and small bites are sparse, so they do not cut through the midrib.
    for _ in range(4+age*4):
        a=noise.choice([-1,1])
        t=noise.uniform(.091,.943)
        edge-=np.exp(-np.square((v-t)/noise.uniform(.004,.027)))*noise.uniform(.053,.32)*(across*a>0)
    spot=np.clip((flecks+.33*stipple+1.12*mottling-2.47)*.9,0,1)
    scar=np.maximum(dry,.83*spot)
    level=.80+.22*v+.078*mottling+.021*stipple+.14*veins+.17*folds-.25*spot
    if palm:
        level+=.078*np.tanh(across*14)+.039*np.sin(11*across+v*1.8)+.046*field(23,4)
    rgb=np.stack([(121-27*age)*level+82*ridge+62*scar,(163-20*age)*level+36*ridge-29*scar,
                  (79+12*age)*level+9*ridge-38*scar],2)
    pigment=np.dstack((rgb,255.*(r<edge)))
    relief=.41*ridge+folds+.034*flecks+.017*stipple+.08*mottling-.095*scar
    dy,dx=np.gradient(gaussian_filter(relief,1.34))
    trans=.76-.19*age+.073*mottling-.53*ridge-.18*veins-.25*scar
    rough=.456+.109*age+.057*mottling+.145*scar+.087*veins+.19*ridge
    data=np.stack((.5-1.7*dx,.5-2.7*dy,trans,rough),2)
    return np.clip(pigment,0,255).astype('u1'),np.rint(255*np.clip(data,0,1)).astype('u1')

ficus()
frond()
flax()
