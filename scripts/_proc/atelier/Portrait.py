"""Neris. Continuous facial relief, free of intersection seams at the nose and mouth.
Work in millimetres above a 1.5 m datum. Coordinates are converted only once, at the mesh boundary.
"""
from Loom import *
from math import exp,hypot
import random

SKIN=(.397,.158,.086)
WARM=(.44,.119,.078)
RIM=(.246,.062,.039)
HAIR=(.019,.012,.018)
TWIST=(.043,.021,.024)
AUBURN=(.125,.049,.03)
CHALK=(.875,.801,.608)
LASH=(.012,.006,.012)
INKBROWN=(.033,.011,.008)

def tone(a,b,k):
    k=sat(k)
    return tuple(x+(y-x)*k for x,y in zip(a,b))

def point(x,y,z): return v((x*.001,1.5+y*.001,z*.001))

def spline(data,u):
    """Centred cubic interpolation of a section table, including unequal spans."""
    i=0
    while i+2<len(data) and u>data[i+1][0]: i+=1
    lo,b,c,hi=data[max(0,i-1)],data[i],data[i+1],data[min(i+2,len(data)-1)]
    h=c[0]-b[0]
    t=sat((u-b[0])/h)
    left=h*t*(1-t)**2/(c[0]-lo[0])
    right=h*t*t*(t-1)/(hi[0]-b[0])
    f=ease(t)
    return tuple((1-f)*b[j]+f*c[j]+left*(c[j]-lo[j])+right*(hi[j]-b[j]) for j in range(1,len(c)))

# Jaw, chin, malar arch, planes of the temple and frontal bone.
SECTIONS=[
    (32,9,19,72),(34,22,31,68),(39,32,41,64),(46,42,60,49),
    (55,51,78,33),(69,61,86,28),(86,70,92,25),(105,78,96,22),
    (122,83,100,20),(138,87,102,18),(152,89,103,17),(163,88,103,17),
    (174,88,104,17),(191,91,105,17),(202,92,106,15),(223,91,104,13),
    (237,87,98,11),(254,77,85,10),(269,59,62,9),(280,18,27,8)]

def bump(x,y,u,v,wx,wy): return exp(-((x-u)/wx)**2-((y-v)/wy)**2)

def relief(x,y,f):
    """Z relief, albedo. Upper and lower lip share a curved, pigmented commissure."""
    x=abs(x)
    def b(u,v,wx,wy): return bump(x,y,u,v,wx,wy)
    z=(9.1*b(46,134,31,25)+4*b(51,157,30,29)-5.71*b(35,164,24,14)
       -.94*b(36,152,21,6)+6.4*b(34,182,36,13)+2.1*b(12,190,17,27)
       -3.9*b(57,99,19,24)+6.8*b(10,53,21,11)-1.3*b(2,65,17,5))
    z+=4.4*b(0,89,33,22)-0.84*b(0,94,3,9)+.98*b(4.1,93,2.9,8)
    # Rounded bridge, columella, nasal sill and alar crease. Darker on the underside.
    pit=b(10.6,107.1+.151*(x-10.6),4.33,1.9)
    z+=(13.2*b(0,150,13,40)+6.4*b(0,134,10,24)+18.5*b(0,116,12.4,10)
        +10.2*b(0,107,4.3,6.6)+10.2*b(14,111,6.2,6.3)-1.8*b(19,108,4,5)-1.8*pit)
    # Smiling corners, gentle Cupid's bow and bottom lip turn-in.
    line=82.35+.67*sin(x*.25+.48)+2.68*(x/28.)**3
    dy=y-line
    edge=ease(1-(x/28.)**3)
    radius=3.18+1.7*b(8,88,5.3,8)
    upper=exp(-((dy-radius*.88)/radius)**2)
    lower=exp(-((dy+4.05)/4.92)**2)
    crack=exp(-(dy/1.27)**2)
    z+=edge*(4.91*upper+5.35*lower-.87*crack)-2.65*b(26,85.4,5.1,4.3)
    z-=1.1*b(24+(105-y)*.29,101,4,11)
    c=tone(SKIN,WARM,.67*b(48,132,29,19)+.47*b(0,117,17,13))
    c=tone(c,(.349,.108,.073),.57*b(34,203,70,30))
    c=mmul(c,.934+.077*f+.06*sin(y*.041)-.32*b(36,165,31,15)-.158*b(4,103,22,8)
        -.164*b(47,100,16,19)-.207*b(23,84,7,6)-.121*b(2,66,24,5)-.26*b(43,50,36,21))
    c=tone(c,(.038,.01,.009),1.73*pit+.22*b(17,108,6,4))
    c=tone(c,(.281,.045,.038),ease(upper*1.7*edge))
    c=tone(c,(.429,.086,.081),ease(lower*1.67*edge))
    c=tone(c,(.042,.007,.011),ease(crack*ease(1.-(x/29.)**6)*1.63))
    return z*f,c

def barrel(x,w):
    return sqrt(max(0.,1-abs(x/w)**2.21))

def front(x,y):
    w,d,o=spline(SECTIONS,y)
    t=barrel(x,w)
    return o+d*t+relief(x,y,t)[0]

def on(x,y,lift=.67):
    return point(x,y,front(x,y)+lift)

def expression(x,y):
    """Brow constraint shared between the brow strip, eyelid root and skin.
    Keep weights continuous across the nose and lip seams."""
    a=abs(x)
    side='R' if x>=0 else 'L'
    if y>155:
        amount=bump(a,y,23.,179.,25.,12.)*ease(a/12.)
        return weights("Head","Brow"+side,amount)
    amount=bump(a,y,24.,84.,15.,14.)*ease(a/10.)
    return weights("Head","Corner"+side,amount)

def skull(g):
    g.bind("Head")
    # Concentrate the tessellation where the lips and alar creases change direction.
    bands=[(32,46,5),(46,69,7),(69,94,25),(94,102,4),(102,121,17),(121,147,11),
           (147,184,16),(184,204,6),(204,244,7),(244,280,7)]
    heights=[a+i*(b-a)/n for a,b,n in bands for i in range(n)]+[280]
    rings=[]
    for y in heights:
        row=[]
        w,d,o=spline(SECTIONS,y)
        for i in range(132):
            t=2*pi*i/132-pi
            a=t-.611*sin(t)
            x=w*sin(a)
            z=o+d*cos(a)
            c=mmul(SKIN,.69+.17*cos(a))
            if cos(a)>0:
                f=barrel(x,w)
                h,c=relief(x,y,f)
                z=o+d*f+h
            row.append(g.vert(point(x,y,z),c,expression(x,y) if cos(a)>0 else 'Head'))
        rings.append(row)
    g.surface('Pigment',rings,caps=True,repeat=(1.71,1.))
    # Pointillist mineral pigment. Each fleck follows the curvature of the cheek.
    rng=random.Random(1932)
    for s in (-1,1):
        top=(.093*s,1.628,.001)
        g.oval('Pigment',top,.014,.037,.019,SKIN,spin(4,0,-11*s),n=16)
        g.oval('Pigment',(.103*s,1.631,.004),.005,.021,.014,RIM,spin(4,0,-11*s),n=16)
        for j in range(2):
            g.loop('Inlay',(.099*s,1.6-j*.018,.003),Z,.012-j*.003,.0028,GILT,n=19)
        g.oval('Inlay',(.1*s,1.57,.002),.005,.019,.006,CYAN,spin(0,0,-7*s),n=12)
        for j in range(23):
            x=s*rng.uniform(16,58)
            y=rng.uniform(129,146)+abs(x)*.062
            r=rng.uniform(.43,1.02)
            g.oval('Pigment',on(x,y,.32),r*.001,r*.00087,.00038,
                   tone(RIM,SKIN,rng.random()*.48),spin(0,s*19,0),n=5)
        for i in range(3):
            x=49+6.8*i
            y=144+1.52*i
            stroke(g,[(s*(x+4.4*q),y-q*(7-i*.75),1.19*(1-q**2*.55)) for q in (0,.21,.55,.83,1)],CHALK)
    stroke(g,[(.37*sin(q*4),63-13*q,2.24*(1-q**2*.73)) for q in (0,.17,.35,.54,.7,.86,1)],CHALK)

def stroke(g,points,color,lift=.82):
    rows=[]
    for j,(x,y,r) in enumerate(points):
        start=points[max(0,j-1)]
        end=points[min(j+1,len(points)-1)]
        dx=end[0]-start[0]
        dy=end[1]-start[1]
        ln=max(.001,hypot(dx,dy))
        rows.append([g.vert(on(x+dy*t*r/ln,y-dx*t*r/ln,lift+.26*(1-t*t)),color) for t in (-1,0,1)])
    g.surface("Pigment",rows,loop=False)

def eyes(g):
    """The cornea and both shell rims evaluate the same boundary curve, including the canthi."""
    g.bind('Head')
    for side,s in (('L',-1),('R',1)):
        joint="Lid"+side
        gaze="Eye"+side
        def eye(a,t):
            taper=max(0,1-a*a)**.771
            x=35+18.89*a
            y=161.47+1.81*a+taper*((6.45-.66*a)*t if t>=0 else (4.99+.63*a)*t)
            z=123.86-7.14*a-11.02*a*a-.03*(y-162.)**2
            z=max(front(x,y)+.61,z)
            return x,y,z
        def pupil(x,y,t,a):
            dx=x-34.54
            dy=y-162.38
            r=hypot(dx,dy*.938)
            c=tone((.735,.70,.597),(.22,.057,.038),abs(a)**3)
            if r<7.57:
                k=atan2(dy,dx)
                ray=.71+.129*sin(33*k+r*.74)+.15*cos(24*k)+.25*cos(9*k+r)
                hue=mmul((.225,.227,.069),max(.21,ray*(1.-dy*.105)))
                hue=tone(hue,(.36,.157,.035),ease((5.4-r)*.59))
                hue=tone(hue,(.017,.032,.022),ease((r-5.33)*1.36))
                hue=tone(hue,(.004,.007,.013),ease((3.76-r)*1.48))
                c=tone(c,hue,ease((6.61-r)*1.7))
            return mmul(c,.938-.33*ease((t-.03)*1.21)-.21*abs(t)**4-.12*abs(a))
        rows=[]
        for j in range(21):
            row=[]
            t=(j-10)/10
            for i in range(63):
                a=(i-31)/31*.999
                x,y,z=eye(a,t)
                # Preserve the canthi and lash contacts while the iris darts.
                w=ease((.851-abs(a))*2.16)*ease((1.-abs(t))*2.9)
                row.append(g.vert(point(s*x,y,z),pupil(x,y,t,a),weights("Head",gaze,w)))
            rows.append(row)
        g.surface('Pigment',rows,loop=False,flip=s<0)
        for dx,dy,r,c in ((1.84,2.32,1.16,(.691,.916,1.)),(-2.73,-2.09,.47,(.247,.59,.59))):
            x,y=34.54+dx*s,162.38+dy
            a=(x-35)/18.89
            z=123.86-7.14*a-11.02*a*a-.03*(y-162.)**2
            g.oval('Pulse',point(s*x,y,z+.37),r*.001,r*.00092,.00044,c,spin(0,s*21,0),gaze,n=7)
        for upper in (1,-1):
            rows=[]
            for j in range(9):
                row=[]
                t=j/8
                for i in range(33):
                    a=(i-16)/16
                    x,y,z=eye(a,upper)
                    span=1-a*a
                    rim=.71+(.74 if upper==1 else .53)*span
                    blend=ease(t*.93+.07)
                    y+=t*upper*((13 if upper==1 else 10)*(.61+.39*span))
                    x+=a*t*4.
                    z=(z+rim)*(1-blend)+(front(x,y)-.85)*blend
                    z+=sin(pi*t)*(.93 if upper==1 else .57)
                    c=tone(RIM,SKIN,.34+.46*blend)
                    if upper==1:
                        c=mmul(c,.803-.23*exp(-((t-.49)/.12)**2)+.23*t)
                        lid=ease((span*1.66)**.59)*(1-ease(t*.903+.025))
                        w=both(expression(s*x,y),joint,lid)
                    else:
                        c=tone(RIM,SKIN,.64+.31*t)
                        w="Head"
                    row.append(g.vert(point(s*x,y,z),c,w))
                rows.append(row)
            g.surface('Pigment',rows,loop=False,flip=s*upper<0)
            # A fine line along the wet edge; hinged upper lashes fan out at the lateral corner.
            line=[];radii=[];bones=[]
            for i in range(29):
                a=(i-14)/14
                x,y,z=eye(a,upper)
                span=1-a*a
                h=(1.03+.31*a)*span**.4+.29 if upper==1 else .44+.27*a+.15*span
                line.append(point(s*x,y+upper*h*.19,z+(.91+.79*span if upper==1 else 1.04+.43*span)))
                radii.append(h*.001)
                bones.append(weights('Head',joint,ease((span*1.66)**.59)) if upper==1 else 'Head')
            if upper==1:
                for q in (.25,.5,.75,1):
                    line.append(on(s*(53.89+8.22*q),163.28+3.85*q**2,1.69))
                    radii.append(.00123*(1.-q*.97))
                    bones.append('Head')
            g.cord("Pigment",line,radii,LASH if upper==1 else (.096,.028,.02),bones,n=7,axis=Y)
            if upper==1:
                for i in range(13):
                    j=15+i
                    p=line[j]
                    g.cord("Pigment",[p,p+v((s*.0012,.00046,.00091)),p+v((s*.00188+s*i*.000086,.00143,.00151))],
                           [.00046,.00031,.000052],LASH,bones[j],n=4)
        # Swept brow. Each cross-section is flush at both banks and softly rounded at centre.
        rows=[]
        for j in range(6):
            row=[]
            t=j/5
            for i in range(33):
                q=i/32.
                x=14.7+50.6*q
                y=178.4+6.25*sin(q*pi*.988)+2.75*q-.73*ease((.49-q)*7)
                r=2.84*ease(q*6.+.38)*(1-q**3*.957)
                y+=r*(2*t-1)
                c=tone(HAIR,INKBROWN,.34+.31*sin(i*4.6-j*1.22))
                row.append(g.vert(on(s*x,y,.74+.95*sin(t*pi)),c,expression(s*x,y)))
            rows.append(row)
        g.surface('Pigment',rows,loop=False,flip=s<0)
