"""A loom of 5 by 6 links supports a double-sided scalloped cape. Coordinates follow actual garment seams."""
from Loom import *

def mantle(g):
    def locate(f,t,dz=0):
        i,j=min(int(f),3),min(int(t),4)
        a,b=f-i,t-j
        names=[f'M{i}_{j}',f'M{i+1}_{j}',f'M{i}_{j+1}',f'M{i+1}_{j+1}']
        influence=both(weights(names[0],names[1],a),weights(names[2],names[3],a),b)
        p=sum((g.loc(k)*w for k,w in influence.items()),v((0,0,0)))
        x=(f-2.)/2.
        u=t/5.
        p.z+=dz+.013*sin(f*6.283+.39)*(.412+u)-.02*cos(x*1.58)
        p.x+=.006*sin(t*2.27+f*.45)*u
        p.y+=.024*u**4*cos(f*4.713)+.033*x*u
        return p,influence
    rows=[]
    for j in range(31):
        row=[]
        for i in range(37):
            p,w=locate(4*i/36,j/6)
            tint=mmul(WHITE,.77+.159*cos(i*pi*.231)+.07*sin(j*.785))
            row.append(g.vert(p,tint,w))
        rows.append(row)
    g.surface("Mantle",rows,loop=False)
    for side in [0,4]:
        coords=[locate(side,j/5,-.002) for j in range(26)]
        g.cord("Vestment",[c[0] for c in coords],.0058,GILT,[c[1] for c in coords],n=8)
    for j in [4.604,4.861]:
        coords=[locate(i/8,j,-.0043) for i in range(33)]
        g.cord("Vestment",[c[0] for c in coords],.0046,GILT,[c[1] for c in coords],n=7)
    for j in range(23):
        p,w=locate(j*4/22,4.971)
        d=.051-.017*sin(j*.674)
        g.cord('Vestment',[p,p-v((0,.018,0)),p-v((0,d,.006))],
               [.0037,.0067,.0083],GILT if j%3==1 else CORAL,w,n=6)
        g.oval("Inlay",p,.004,.0065,.004,GILT,bone=w,n=8)
    for key,s in (("L",-1),("R",1)):
        cols=[];knots=[]
        for i in range(6):
            parent="Sash"+key+str(i)
            cols.append(g.loc(parent))
            knots.append(parent)
        g.cord("Vestment",cols,[.029,.038,.041,.029,.036,.041],RED if s<0 else TURQ,knots,n=8,ratio=.117,k=.5)
        for sign in (-1,1):
            g.cord("Inlay",[p+v((.031*sign,0,-.006)) for p in cols],.0031,GILT,knots,n=6)
        end=cols[-1]
        g.lozenge("Inlay",end,.043,.012,.009,GILT,bone=knots[-1])

def collar(g):
    g.bind("Chest")
    # Broken herringbone scarf. The rim curls inward at both ends and gathers under the left ear.
    # A changing bias between the folds keeps the cloth from reading like stacked rings.
    hem=[(0,.13,-.016),(.016,.48,-.004),(.038,.88,.006),(.067,.78,.009),(.09,.86,.007),
         (.12,.69,.004),(.156,.56,.002),(.197,.38,-.006),(.214,.32,-.007),(.242,.74,.003),
         (.29,.81,.009),(.33,.74,.006),(.405,.47,-.004),(.44,.32,-.007),(.479,.78,.008),
         (.51,.83,.009),(.598,.61,.002),(.634,.42,-.004),(.681,.34,-.009),
         (.719,.69,.004),(.756,.83,.008),(.781,.81,.006),(.84,.63,.0001),(.861,.47,-.004),
         (.883,.56,.002),(.918,.84,.005),(.955,.81,.004),(.993,.68,-.001),(1.,.59,-.006),
         (1.013,.44,-.022),(.972,.32,-.04)]
    rows=[]
    gold=(.94,.42,.06)
    count=80
    def fold(i,a):
        t,val,crease=hem[i]
        c=cos(a)
        l=sin(a)
        f=max(c,0)
        k=ease(t)
        low=1.421-.038*f**3-.008*l+.005*sin(4*a)
        high=1.538-.031*f-.012*l+.003*cos(a*5+.91)
        y=low+(high-low)*t
        y+=(.012*sin(a*2+4*t)+.007*sin(a*3-4*t))*sin(pi*sat(t))**2
        y+=.003*sin(a*7+t*1.61)
        r=.177-.082*t+crease+.006*sin(a*4+6*t)+.002*sin(a*11+6*t)
        d=r*.958+(.018+.017*sin(a)**2)*(1.-k)*f
        p=(r*l,y,.009+d*c+.003*f)
        co=mmul((.554+.124*t,.026+.077*t,.013+.005*t),val*(.82+.18*cos(a*4+t*4)))
        if i in (2,3,5,25,26): co=mmul(gold,1. if i==3 else .76)
        if i==11 and cos(a*43)>.02: co=mmul(gold,.84)
        return v(p),co,weights('Chest','Neck',.537*k)
    samples=[j*2*pi/count-pi for j in range(count)]
    for i in range(len(hem)):
        rows.append([g.vert(*fold(i,a)) for a in samples])
    g.surface('Vestment',rows,repeat=(4.34,1.471))
    for k in (3,25):
        seam=[fold(k,a) for a in samples]
        path=[item[0]+v((.0012*sin(a),0,.0012*cos(a))) for item,a in zip(seam,samples)]
        g.cord('Vestment',path,.00158,PEARL,[item[2] for item in seam],axis=Y,n=5,closed=True)
    # A double row of shell tablets stitched on the deepest fold.
    for j in range(-7,8):
        a=j*.097
        p,_,bone=fold(11,a)
        p+=v((sin(a),.28,cos(a)))*.0021
        g.oval('Inlay',p,.00389,.0069,.00213,GILT if j%2 else PEARL,spin(15,a*57.29,-26),
               n=7,bone=bone,powerXY=.86)
    for s in (-1,1):
        xyz=v((.106*s,1.436,-.133))
        g.oval("Inlay",xyz,.046,.029,.021,INK,spin(9,-17*s,-16*s),n=18,powerXY=.41)
        g.loop("Inlay",xyz-v((0,0,.021)),Z,.021,.0041,GILT,n=19)
        g.oval("Pulse",xyz-v((0,0,.023)),.012,.012,.006,CYAN,n=12)

def additions(g):
    mantle(g)
    collar(g)
