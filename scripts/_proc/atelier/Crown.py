"""Swept hair around a side part. A continuous crown under wide tapered locks replaces stacked rods."""
from Portrait import point, SECTIONS, spline, barrel, HAIR,TWIST,AUBURN,tone
from Loom import *
from math import exp
import random

def cradle(g):
    # Natural perimeter: widow's peak, temples, a break above the ear and short nape.
    rows=[]
    for j in range(23):
        row=[]
        t=j/22.
        for i in range(124):
            a=2*pi*i/124
            side=sin(a)
            front=max(0,cos(a))
            back=max(0,-cos(a))
            base=164+53*front**.66-83*back-6*sin(a*3)+2.4*sin(9*a)+1.37*cos(15*a)
            # The strand roots slide over the irregular hairline and converge just below the knot.
            b=a+.277*sin(pi*t)+.739*t*t
            y=base+(301.-base)*t
            width,depth,o=spline(SECTIONS,min(y,221))
            lo=ease((y-217)/84)
            w=width+5.7+11.*back+8*ease((y-base)/25)
            d=depth+6.1+23.*back+6*ease((y-base)/25.)+13*exp(-((y-260)/22.)**2)
            over=max(0,1.-max(0,(y-220)/82.)**2)**.539
            h=(1+2.3*cos(17*a-.74*sin(21*a)+t*3)+1.47*sin(a*29+t*3))
            h*=min(1,.29+7*t)
            press=9.34*ease(1.-(y-base)/7.)
            f=sin(b)
            x=f*((w+h-press)*over+4*lo)
            z=barrel(f,1.) if cos(b)>0 else cos(b)
            z=o-61*lo+z*((d+h-press)*over+7*lo)
            k=.36+.27*sin(26*a+sin(a*7)*1.7)+.13*sin(44*a)
            c=mmul(tone(HAIR,TWIST,k),.77+.21*front+.09*cos(a*8))
            row.append(g.vert(point(x,y,z),c))
        rows.append(row)
    g.surface('Lock',rows,repeat=(4.,2.))
    g.oval("Lock",(0,1.691,-.043),.093,.113,.087,HAIR,n=24)

def sweep(g,keys,color,n=16,luster=1.13,rule=None,step=4):
    """A loft on a cubic spine. The exposed face has scalloped ridges, the tips taper to a point."""
    data=[(i,*key) for i,key in enumerate(keys)]
    count=(len(data)-1)*step
    samples=[spline(data,i/step) for i in range(count+1)]
    pts=[point(*sample[:3]) for sample in samples]
    rows=[]
    last=None
    for j,p in enumerate(pts):
        t=j/count
        width=max(.09,samples[j][3])
        deep=max(.12,samples[j][4])
        tangent=(pts[min(count,j+1)]-pts[max(0,j-1)]).normalized()
        normal=(p-v((0,1.688,0))).normalized() if not rule else v(rule)
        axis=tangent.cross(normal)
        if last is not None:
            q=(last-tangent*last.dot(tangent)).normalized()
            axis=axis.normalized()
            if axis.dot(q)<0: axis=-axis
            axis=q.lerp(axis,.24)
        axis.normalize()
        face=axis.cross(tangent).normalized()
        last=axis
        row=[]
        for i in range(n):
            a=2*pi*i/n
            l=.5+.5*cos(6*a+sin(2*a+t*pi))
            d=a+sin(t*pi)*.073
            col=mmul(color,(.711+l*.39+.18*cos(d))*(.89+.17*sin(t*2*pi))*luster)
            row.append(g.vert(p+axis*(width*.001*sin(d))+face*(deep*.001*cos(d)*(.91+l*.14)),col))
        rows.append(row)
    g.surface("Lock",rows,caps=True,repeat=(max(.35,n*.061),1.59))

def comb(g):
    g.bind('Head')
    cradle(g)
    # Hair combed across the brow, then tucked behind the outer hairpin. Smaller strays silhouette it.
    sweep(g,[(-42,221,84,7,3),(-39,245,99,15,12),(4,257,103,26,17),
       (48,249,95,31,18),(78,231,64,27,18),(96,217,18,22,15),(102,205,-18,9,9),
       (84,187,-55,1,1)],TWIST,24)
    sweep(g,[(-47,212,89,5,4),(-31,234,119,14,11),(5,239,129,19,11),
       (39,229,121,21,12),(72,206,99,18,11),(88,184,71,11,8),(94,156,40,4,3),
       (98,140,27,.3,.34)],TWIST,22,.91)
    sweep(g,[(-42,219,98,4,3),(-20,227,120,8,6),(15,218,126,11,7),
       (51,207,111,9,6),(75,188,87,8,5),(84,165,68,1,.57)],HAIR,19,1.28)
    sweep(g,[(-41,222,101,7,6),(-65,225,97,14,10),(-87,214,70,21,13),
       (-103,202,26,17,14),(-103,197,-24,10,8),(-86,203,-75,2,1)],HAIR,20)
    sweep(g,[(-43,217,102,4,3),(-65,213,101,9,7),(-85,184,83,10,8),
       (-94,147,60,8,5),(-89,110,46,5,3),(-78,93,54,.43,.25)],TWIST,18)
    sweep(g,[(-41,230,110,1,1),(-22,214,124,1.5,1.2),(22,201,127,1.63,.97),
       (60,199,109,1.82,1.1),(75,183,86,.27,.22)],TWIST,9,1.18)
    rng=random.Random(297)
    for s in (-1,1):
        # The long cheek strands travel with the head. The two long articulated plaits are separate.
        # Sweep the left lock back to the ear. In three-quarter view the
        # ferrules remain off the bridge of the nose as she turns her head.
        if s<0:
            path=[(-81,188,67,8,7),(-89,157,58,10,7),(-89,120,38,9,7),
                  (-83,87,25,6,5),(-80,57,15,4,3),(-72,40,18,.29,.38)]
        else:
            path=[(81,188,67,8,7),(85,157,71,10,7),(82,119,69,9,7),
                  (81,87,61,6,5),(86,57,63,4,3),(82,42,71,.29,.38)]
        sweep(g,path,HAIR,17,1.21)
        for j in range(4):
            k=rng.uniform(-4,5)
            strand=[(63*s,216+k,92,1,.86),((79+k)*s,188,95+k,1.6,.83),
                    ((86+k)*s,153,84+k,.92,.76),((77+k)*s,112,88+k,.72,.54),
                    ((75+k)*s,84+4*k,91,.12,.11)]
            if s<0:
                strand=[(x,y,z-d,w,h) for (x,y,z,w,h),d in zip(strand,(0,3,14,31,47))]
            sweep(g,strand,TWIST if j!=2 else AUBURN,6,.93)
        for j in range(2):
            p=(-.083-.0017*j,1.586+j*.009,.025+.0035*j) if s<0 else (.081,1.586+j*.009,.062)
            g.loop('Inlay',p,(-.18,1.,.37) if s<0 else Y,.007,.00168,GILT,n=12)
    # Chignon, offset folded sections over a darker core, bound with a cord of hammered metal.
    g.oval('Lock',(0,1.785,-.093),.078,.072,.074,HAIR,n=24)
    for j in range(10):
        b=j*pi*.2
        path=[]
        for y,r,w,d in [(246,34,11,7),(267,72,25,13),(298,78,31,17),(335,62,24,13),(351,30,18,11),(343,5,3,2)]:
            a=b+(y-241)*.011
            path.append((sin(a)*r,y+5*cos(b*3),cos(a)*r-94,w,d))
        sweep(g,path,TWIST if j%3==2 else HAIR,13,1.04,step=3)
    for j in range(2):
        g.loop('Inlay',(0,1.767+j*.009,-.094),(.07,1.,-.14),.087,.00331,GILT,n=36)
