"""A field cartographer with a solar compass, coils of dyed black hair and a shell-inlaid temple piece."""
from Loom import *
from Portrait import skull,eyes,HAIR,TWIST,AUBURN
from Crown import comb

def temple(g):
    g.bind("Head")
    for s in (-1,1):
        # Hairpin anchors.
        g.oval("Inlay",(.088*s,1.673,.063),.011,.021,.02,GILT,n=14)
        g.oval("Inlay",(.096*s,1.673,.063),.011,.015,.014,INK,n=12)
        if s==1:
            p=(.112,1.669,.063)
            g.oval("Inlay",(.103,1.67,.048),.014,.027,.042,LEATHER,spin(-11,0,0),n=16,powerXY=.49)
            g.loop("Inlay",p,X,.028,.0047,GILT,n=23)
            g.loop('Pulse',add(p,(.003,0,0)),X,.018,.003,CYAN,n=21)
            g.oval('Pulse',add(p,(.006,0,0)),.003,.007,.007,CYAN,n=9)
            g.cord('Inlay',[(.088,1.655,.078),(.083,1.66,.093),(.067,1.68,.109)],.003,GILT)

def twists(g):
    comb(g)
    for side,s in (("L",-1),("R",1)):
        # Three crossing strands. Vertices interpolate between adjacent joints, including the brass beads.
        keys=["Plait"+side+str(j) for j in range(8)]
        pts=[g.loc(k) for k in keys]
        for spiral,c in enumerate((TWIST,HAIR,AUBURN)):
            line=[]; radii=[]; binds=[]
            for j in range(85):
                i=min(6,j//12)
                t=j/12-i
                p=mix(pts[i],pts[i+1],t)
                a=spiral*(2*pi/3)+j*.976
                amp=.019*(1.17-j/131)
                line.append(p+v((amp*sin(a),amp*.172*cos(a),amp*.49*sin(a*2))))
                radii.append(amp*.672)
                binds.append(weights(keys[i],keys[i+1],t))
            g.cord('Lock',line,radii,c,binds,n=8)
        for j in (1,3,6,7):
            p=pts[j]
            u=(pts[j]-pts[j-1]).normalized()
            for d,c in ((-.011,GILT),(0,CYAN if j!=7 else RED),(.011,GILT)):
                g.loop('Inlay',p+u*d,u,.033-j*.0023,.006,c,keys[j],n=14)
        g.oval('Inlay',pts[-1]-v((0,.028,0)),.012,.031,.012,GILT,bone=keys[-1],n=11)

def portrait(g):
    skull(g)
    eyes(g)
    temple(g)
    twists(g)
