"""Neris, coastal surveyor — diving suit, hammered knee guards, webbing, split boots and gauntlets."""
from Loom import *
from Portrait import spline

def core(g):
    layers=[(.889,.134,.093,-.021),(.919,.165,.124,-.022),(.976,.174,.128,-.022),
          (1.027,.159,.114,-.014),(1.083,.139,.097,-.007),(1.135,.124,.083,0),
          (1.195,.129,.092,.006),(1.25,.148,.107,.009),(1.299,.168,.121,.019),
          (1.339,.18,.123,.012),(1.381,.191,.107,.006),(1.414,.202,.094,0),
          (1.445,.172,.083,.004),(1.466,.114,.072,.011),(1.483,.07,.064,.021)]
    def support(p,i,a):
        if p.y<1.091: joint=weights('Pelvis','Spine',ease((p.y-.973)/.119))
        elif p.y<1.226: joint=weights('Spine','Ribs',ease((p.y-1.09)/.129))
        else: joint=weights('Ribs','Chest',ease((p.y-1.213)/.15))
        return mmul(DENIM,.57+.34*(cos(a*3+.2))**2),joint
    g.form('Vestment',layers,mods=support,n=36,repeat=(2.3,2.5))
    g.form('Pigment',[(1.402,.088,.072,.017),(1.452,.073,.069,.016),(1.508,.061,.057,.019),
                     (1.556,.06,.053,.02),(1.609,.072,.067,.024)],n=24,
           mods=lambda p,i,a: (mmul((.356,.131,.067),.68+.147*cos(a)),weights('Chest','Neck',ease((p.y-1.435)/.09))))
    g.bind('Ribs')
    # Articulated lower buoyancy panels. Their darkest edges frame the diving breastplate.
    for j in range(4):
        y=1.114+j*.037
        g.loop('Inlay',(0,y,.002),Y,.133+j*.007,.008,
               GILT if j==0 else DENIM,weights('Spine','Ribs',j/4),ratio=.751)

    # Sea-green pressure vest, contoured saddle seams, piped leather shoulder webbing and astrolabe.
    # Work from one drape so that both edges of the webbing follow every pose of the armour.
    silhouette=[(1.174,.132,.101,.003),(1.195,.139,.109,.006),(1.214,.151,.115,.008),
                (1.257,.165,.132,.012),(1.306,.185,.135,.016),(1.341,.189,.135,.015),
                (1.372,.194,.131,.009),(1.407,.198,.113,.007),(1.435,.189,.092,.006),
                (1.457,.158,.074,.007)]
    def panel(a,y,extra=0):
        w,d,o=spline(silhouette,y)
        x=w*sin(a)
        f=cos(a)
        z=o+power(f,.84)*d
        fwd=max(0,f)
        z+=.0124*sin(a*2.7)**2*fwd*ease((y-1.216)/.08)*ease((1.424-y)/.08)
        z+=.00251*sat(fwd)*cos(a*8-y*24)
        weight=weights('Ribs','Chest',ease((y-1.203)/.143))
        return v((x+sin(a)*extra,y,z+f*extra)),weight
    rows=[]
    for j in range(24):
        t=j/23
        row=[]
        for i in range(63):
            a=(i-31)*.065
            y=1.175+t*.281+.013*sin(a*2)**2*(1-.84*t)
            col=mmul(TURQ,.81+.064*cos(a*12)+.14*t)
            if i<11 or i>51: col=DENIM
            if j==2 or j==4: col=mmul(TURQ,.39)
            if j==3: col=mmul(GILT,.66)
            p,bone=panel(a,y,-.007 if j in (0,23) else 0.)
            row.append(g.vert(p,col,bone))
        rows.append(row)
    g.surface('Vestment',rows,loop=False,repeat=(3.41,1.57))
    for s in (-1,1):
        for k in range(3):
            detail=[panel(s*(.07+1.4*q/21),1.209+.019*k+.013*sin(q/6)+.031*(q/21)**2,.002)
                    for q in range(22)]
            path=[p for p,b in detail]
            bones=[b for p,b in detail]
            g.cord('Vestment',path,.00162,GILT if k==0 else DENIM,bones,n=6,axis=Y)
        def harness(q):
            a=s*(.149+.713*q**1.29+.131*sin(4*q))
            return a,1.177+.274*q
        rows=[]
        for k in range(28):
            q=k/27
            a,y=harness(q)
            row=[]
            for j in range(9):
                t=(j-4)/4
                h=.0076+.0054*(1-t*t)
                if j in (0,8): h=-.001
                w=1-.4*q
                p,bone=panel(a+t*.183*w,y-.009*t*s,h)
                col=(.139,.049,.023) if j not in (1,7) else (.322,.134,.052)
                row.append(g.vert(p,col,bone))
            rows.append(row)
        g.surface('Vestment',rows,loop=False,repeat=(.32,2.))
        for j in (1,7):
            detail=[]
            for k in range(22):
                q=k/21
                t=(j-4)/4
                a,y=harness(q)
                detail.append(panel(a+t*.183*(1-.4*q),y-.009*t*s,.0103))
            g.cord('Vestment',[p for p,b in detail],.00127,GILT,[b for p,b in detail],n=5)
        for q,w in [(.42,.009),(.51,.021),(.588,.005)]:
            a,y=harness(q)
            path=[panel(a+t*.148,y-.011*t*s,.0149) for t in (-1,-.66,-.33,0,.33,.66,1)]
            g.cord('Inlay',[p for p,b in path],w,PEARL if q==.51 else GILT,
                   [b for p,b in path],n=8,axis=Y,ratio=.39,k=.53)
        for q in (.189,.278,.51,.665):
            p,b=panel(*harness(q),.024 if q==.51 else .013)
            g.oval('Inlay',p,.005,.005,.004,DARK if q==.51 else GILT,bone=b,n=7)
    g.bind("Ribs")
    g.lozenge("Inlay",(0,1.189,.126),.052,.021,.012,LEATHER,spin(1,0,0))
    g.lozenge("Inlay",(0,1.189,.138),.045,.019,.009,GILT)
    g.lozenge("Inlay",(0,1.189,.146),.028,.011,.004,DARK)
    g.lozenge("Inlay",(0,1.189,.149),.008,.008,.003,PEARL,spin(0,0,45))
    g.bind('Chest')
    g.lozenge('Inlay',(0,1.297,.153),.057,.061,.012,DARK,spin(4,0,45))
    g.oval('Inlay',(0,1.298,.157),.058,.058,.016,LEATHER,n=22)
    for rad,z,r,col in [(.056,.169,.0038,DARK),(.049,.171,.0046,GILT),(.032,.174,.00287,PEARL)]:
        g.loop('Inlay',(0,1.298,z),Z,rad,r,col,n=28)
    for i in range(12):
        a=i*pi/6
        g.oval('Inlay',(.04*sin(a),1.298+.04*cos(a),.173),.00197,.0084 if i%3==0 else .00387,
               .00181,GILT,spin(0,0,-30*i),n=6)
    g.oval('Pulse',(0,1.298,.168),.023,.023,.012,CYAN,n=19,powerXY=.881)
    g.lozenge('Inlay',(0,1.298,.179),.007,.007,.002,GILT,spin(0,0,45))
    g.form('Vestment',[(1.015,.177,.127,-.016),(1.042,.182,.136,-.013),(1.085,.155,.117,-.009),
                         (1.094,.148,.109,-.01)],LEATHER,'Pelvis',n=32)
    g.bind("Pelvis")
    for i in range(14):
        a=i*pi/7
        p=(.179*sin(a),1.045+.011*cos(a*2),-.011+.133*cos(a))
        rot=spin(0,180*i/7,0)
        g.lozenge("Inlay",p,.029,.029,.009,GILT if i%3==0 else INK,rot)
        if i%3!=1: g.lozenge("Inlay",add(p,rot@v((0,0,.009))),.019,.004,.004,PEARL,rot)
    g.oval("Inlay",(0,1.057,.133),.047,.049,.016,GILT,spin(0,0,45),n=12,powerXY=.49)
    g.oval("Inlay",(0,1.059,.149),.03,.031,.012,DARK,spin(0,0,45),n=12,powerXY=.49)
    for s in (-1,1):
        p=(.166*s,1.003,-.063)
        g.lozenge('Vestment',p,.058,.078,.051,DENIM,spin(-9,21*s,-13*s))
        g.lozenge('Vestment',(.197*s,1.038,-.064),.04,.034,.063,LEATHER,spin(-9,21*s,-13*s))
        g.oval("Inlay",(.231*s,1.032,-.059),.007,.011,.011,GILT,n=8)

def leg(g,s,side):
    thigh,shin,foot,toe=[name+side for name in ('Thigh','Shin','Ankle','Toe')]
    # A single sealed pair of leggings, including the flex joint at the knee.
    seam=[(.1,.045,.054,-.011),(.139,.044,.057,-.012),(.21,.046,.055,-.017),(.28,.052,.061,-.02),
          (.363,.065,.087,-.018),(.417,.066,.084,.003),(.479,.055,.064,.028),
          (.508,.061,.072,.043),(.531,.062,.077,.044),(.56,.067,.076,.039),
          (.624,.08,.093,.019),(.72,.094,.112,-.002),(.801,.101,.121,-.013),
          (.878,.101,.129,-.023),(.954,.084,.109,-.021),(.994,.058,.094,-.021)]
    seam=[(*q,s*(.104-.017*ease((q[0]-.71)/.25))) for q in seam]
    def dye(p,i,a):
        q=weights(shin,thigh,ease((p.y-.461)/.134))
        if p.y>.827: q=weights(thigh,'Pelvis',.76*ease((p.y-.828)/.164))
        return mmul(DENIM,.74+.19*max(0,cos(a))+.21*abs(sin(a*2))),q
    g.form('Vestment',seam,n=22,mods=dye,repeat=(1,3.2))
    g.bind(thigh)
    for j,y in enumerate((.683,.72,.786)):
        g.loop("Vestment",(.104*s,y,-.004),Y,.098+j*.002,.012,LEATHER if j!=1 else DARK,
               n=26,ratio=1.179)
    g.lozenge('Vestment',(.195*s,.751,.021),.027,.088,.067,LEATHER,spin(-3,s*9,2*s))
    g.lozenge('Inlay',(.212*s,.756,.026),.023,.069,.057,PEARL if s<0 else ASH,spin(-3,s*9,2*s))
    for j in range(3):
        g.lozenge('Inlay',(.233*s,.791-j*.026,.019),.008,.006,.038,INK,spin(-8,0,0))
    g.bind(shin)
    p=(.104*s,.519,.106)
    for r,shift,c in ((1.14,-.014,DARK),(1,0,PEARL)):
        g.oval('Inlay',add(p,(0,0,shift)),.068*r,.084*r,.035*r,c,spin(12,0,-9*s),n=14,powerXY=.58)
    g.lozenge('Inlay',add(p,(0,.011,.035)),.032,.029,.008,GILT,spin(9,0,45))
    g.lozenge('Inlay',add(p,(0,.011,.044)),.016,.015,.004,DARK,spin(9,0,45))
    # One beveled shell around the gaiter. The thin front plate repeats the tapered profile
    # of the ceramic pieces on the rescued animal. A dark leather gusset follows the calf.
    rows=[]
    for i,(y,w,d,z,c) in enumerate([
        (.153,.062,.066,-.004,INK),(.161,.074,.084,-.003,DARK),(.177,.075,.086,-.004,INK),
        (.181,.074,.086,-.004,LEATHER),(.185,.072,.084,-.004,GILT),(.19,.073,.085,-.004,GILT),
        (.197,.073,.084,-.004,DARK),(.216,.071,.084,-.005,DARK),(.225,.069,.083,-.009,LEATHER),
        (.309,.076,.092,-.008,LEATHER),(.37,.079,.101,-.002,LEATHER),(.404,.078,.099,.005,DARK),
        (.427,.077,.096,.009,DARK),(.433,.078,.095,.011,LEATHER),(.446,.074,.092,.014,INK),
        (.453,.066,.087,.017,DARK)]):
        row=[]
        for j in range(26):
            a=j*2*pi/26
            tint=mmul(c,.9+.19*cos(a*5+s))
            row.append(g.vert((.104*s+w*sin(a),y-.012*cos(a),z+d*cos(a)),tint))
        rows.append(row)
    g.surface('Vestment',rows,caps=True)
    plate=[(.201,.016,.084),(.218,.036,.086),(.247,.044,.088),(.353,.065,.104),
           (.394,.068,.119),(.421,.063,.126),(.45,.049,.116),(.459,.029,.098)]
    rows=[]
    for i,(y,w,z) in enumerate(plate):
        row=[]
        for j in range(-8,9):
            t=j/8
            x=.104*s+w*t
            p=(x,y+.017*abs(t),z+.007*(1.-abs(t))-.68*w*t*t-(.013 if abs(j)==8 else 0))
            tint=INK if abs(j)==8 else GILT if abs(j)==6 else ASH if abs(j)>3 else PEARL
            row.append(g.vert(p,tint))
        rows.append(row)
    g.surface('Inlay',rows,loop=False)
    for y,w,z in (plate[2],plate[4]):
        for sidewall in (-1,1):
            t=sidewall*.597
            g.oval('Inlay',(.104*s+w*t,y+.011,z+.005-.68*w*t*t),.0051,.0051,.0041,INK,n=6)
    # Foot and toe use a shared last. The sole articulates at the toe crease; the heel stays planted.
    g.bind(foot)
    last=[(-.105,.018,.066),(-.099,.041,.125),(-.083,.061,.163),
          (-.058,.068,.179),(-.025,.067,.187),(.006,.064,.184),(.033,.063,.178),
          (.058,.061,.164),(.088,.062,.148),(.119,.069,.126),(.147,.073,.112),
          (.172,.07,.108),(.195,.064,.103),(.211,.051,.096),(.22,.03,.077),(.224,.013,.061)]
    x0=.104*s
    def flex(z):
        return weights(foot,toe,ease((z-.074)/.081))
    def place(z,x,h):
        roll=.012*ease((z-.157)/.069)+.011*max(0,1.-abs(z-.024)/.087)
        return v((x0+x-.009*s*ease((z-.139)/.079),h+roll,z))
    for outsole in (True,False):
        rows=[]
        for i,(z,w,h) in enumerate(last):
            row=[]
            for j in range(20):
                a=j*pi/10
                if outsole:
                    lvl=.026-.021*power(cos(a),.46)
                    x=(w+.004)*power(sin(a),.479)
                    c=INK if cos(a)>-.54 else (ASH if i<6 else DENIM)
                else:
                    t=.5-.5*power(cos(a),.79)
                    lvl=.031+(h-.031)*t
                    x=w*power(sin(a),.707)*(1.08-.31*t)
                    c=LEATHER if i in range(4,12) else DARK
                    if i in (3,11): c=mmul(LEATHER,.49)
                    if sin(a)*s>.689 and i in range(5,10): c=mmul(RED,.63)
                row.append(g.vert(place(z,x,lvl),c,flex(z)))
            rows.append(row)
        g.surface('Vestment',rows,caps=True,repeat=(1.4,1.3))
    for lateral in (-1,1):
        welt=[place(z,lateral*(w+.004),.042) for z,w,h in last]
        g.cord('Vestment',welt,.00339,GILT if lateral==s else LEATHER,[flex(z) for z,w,h in last],n=6)
    # Braided laces sit above a tongue with polished eyelets.
    for i in (6,7,8,9):
        for d in (-1,1):
            pts=[]; bones=[]
            for k in range(7):
                t=k/6
                z=last[i][0]*(1-t)+last[i+1][0]*t
                w,h=spline(last,z)
                x=d*(2*t-1)
                p=place(z,w*x*.611,h+.005-.019*(x*x)+.0017*d)
                pts.append(p)
                bones.append(flex(z))
            g.cord('Vestment',pts,.00384,mmul(PEARL,.823),bones,n=6)
            g.oval('Inlay',pts[0],.008,.005,.007,GILT,bone=bones[0],n=7)
    g.oval('Inlay',(x0+.063*s,.114,-.022),.011,.044,.04,DARK,n=16)
    g.loop('Inlay',(x0+.071*s,.115,-.025),X,.028,.004,GILT,n=15,sides=6)
    g.oval('Inlay',(x0+.072*s,.115,-.025),.005,.019,.019,RED,n=10)
    g.lozenge('Inlay',(x0,.082,-.097),.045,.019,.008,ASH,spin(17,0,0))
    for i in range(8):
        z=-.071+i*.0371
        w,h=spline(last,z)
        g.lozenge('Vestment',place(z,0,.009),w*.911,.008,.011,DARK,bone=flex(z))
    # A formed toe guard is a second skin of the last, not an intersecting cap.
    g.bind(toe)
    rows=[]
    for i,(z,w,h) in enumerate(last[10:]):
        row=[]
        for j in range(-7,8):
            a=pi+j*pi/14
            t=.5-.5*power(cos(a),.79)
            lvl=.031+(h-.031)*t+.0036+.0014*max(0,-cos(a))
            x=(w+.0033)*power(sin(a),.707)*(1.08-.31*t)
            p=place(z+.004*(i/5),x,lvl)
            tint=DARK if i in (0,5) or abs(j)==7 else ASH if i!=1 else GILT
            row.append(g.vert(p,tint))
        rows.append(row)
    g.surface("Inlay",rows,loop=False)

def arm(g,s,side):
    upper,fore,hand=[name+side for name in ("Arm","Fore","Hand")]
    u,e,w=(g.loc(n) for n in (upper,fore,hand))
    chain=[u+(u-e)*.129,u,mix(u,e,.188),mix(u,e,.412),mix(u,e,.637),mix(u,e,.878),e,
           mix(e,w,.146),mix(e,w,.337),mix(e,w,.623),mix(e,w,.873),w,mix(e,w,1.117)]
    r=[.046,.071,.077,.066,.059,.049,.047,.05,.055,.044,.035,.032,.033]
    g.cord("Vestment",chain,r,DENIM,['Clavicle'+side,weights('Clavicle'+side,upper,.46),upper,upper,upper,
           weights(upper,fore,.17),weights(upper,fore,.51),weights(upper,fore,.862),fore,fore,fore,fore,hand],n=20,ratio=1.09)
    g.bind(upper)
    arot=v(Y).rotation_difference((e-u).normalized())
    g.oval("Vestment",u,.074,.069,.077,INK,arot,n=22)
    # Articulated oyster-shell pauldron. Continuous beveled rims enclose the dark pressure suit.
    axle=spin(0,6*s,25*s)
    def shell(a,h,rx,rz,layer):
        f=sin(a)*s
        y=h+.006*cos(3*a)-.007*cos(a)**2+.006*f
        if layer==0: y+=.009*max(0.,-f)
        return u+axle@v((rx*sin(a)+s*.012,y,rz*cos(a)))
    for j in reversed(range(3 if s<0 else 2)):
        scale=1-j*.118
        edge=-.032-j*.048
        plan=[(-.006,.079,INK),(-.007,.095,DARK),(-.004,.101,GILT),(0,.103,GILT),
              (.004,.104,LEATHER),(.007,.105,PEARL),(.013,.105,PEARL),
              (.021,.104,GILT if j else PEARL),(.026,.103,PEARL),(.056,.099,PEARL)]
        if j==0:
            plan+=[(.074,.092,PEARL),(.083,.089,PEARL),(.087,.087,GILT),(.091,.084,GILT),
                   (.096,.08,RED),(.112,.059,RED),(.119,.045,RED),(.122,.028,LEATHER),(.123,.012,INK)]
        else:
            plan+=[(.066,.076,PEARL)]
        rows=[]
        for i,(h,r,col) in enumerate(plan):
            row=[]
            for k in range(32):
                a=k*pi/16
                f=sin(a)*s
                stripe=(abs(f-.245)<.159 or abs(f+.381)<.08) and j==1
                pigment=RED if stripe and col==PEARL else col
                row.append(g.vert(shell(a,edge+h,r*scale,r*scale*1.13,j),mmul(pigment,.911+.079*f)))
            rows.append(row)
        g.surface('Inlay',rows,caps=True)
    for i in range(9):
        a=s*(-.69+i*.574)
        p=shell(a,-.013,.105,.119,0)
        g.oval('Inlay',p,.0047,.00468,.0047,GILT if i%2 else INK,n=7)
    for r,c in ((.049,DARK),(.038,GILT),(.028,LEATHER)):
        g.loop("Inlay",u+axle@v((s*.012,.092+( .049-r)*.316,0)),axle@v(Y),r,.0038,c,n=20)
    for j in range(3):
        g.loop("Vestment",mix(u,e,.576+j*.071),u-e,.067,.009,RED if j==1 else DARK,n=19)
    g.bind(fore)
    rot=v(Y).rotation_difference((w-e).normalized())
    g.oval("Inlay",e+v((s*.021,.008,-.023)),.049,.065,.054,ASH,arot,n=15,powerXY=.541)
    g.oval("Inlay",mix(e,w,.545),.063,.116,.064,INK,rot,n=18,powerXY=.77)
    g.oval("Inlay",mix(e,w,.512)+v((s*.028,0,.006)),.048,.103,.063,PEARL,rot,n=18,powerXY=.641)
    for j,t in enumerate((.192,.233,.818,.867,.925)):
        g.loop("Inlay",mix(e,w,t),e-w,.054-.013*t,.013,DARK if j%2==0 else GILT,n=17)
    p=mix(e,w,.628)
    if s<0:
        g.loop("Inlay",p+v((s*.067,0,0)),X,.042,.009,GILT,n=23)
        g.oval("Inlay",p+v((s*.069,0,0)),.014,.039,.039,INK,n=15)
        g.loop("Pulse",p+v((s*.081,0,0)),X,.029,.004,CYAN,n=22)
        g.oval("Pulse",p+v((s*.081,0,0)),.007,.012,.012,WHITE,n=11)
    else:
        for j in range(3):
            g.lozenge('Inlay',mix(e,w,.413+j*.111)+v((s*.071,0,0)),.01,.007,.033,RED,rot)
    glove(g,s,side,w,(w-e).normalized())

def glove(g,s,side,w,fwd):
    """A lined, five-finger glove with independent knuckle, middle and tip joints.
    Positions are measured along the extended hand, before animation."""
    hand='Hand'+side
    g.bind(hand)
    across=v((0,.497,.870))
    up=(across-fwd*across.dot(fwd)).normalized()
    back=up.cross(fwd)*s
    def at(length,width=0,depth=0):
        return w+(fwd*length+up*width+back*depth)*.001

    # Tapered cuff, thenar and a small curved plate along the back of the hand.
    outline=((-12,27,24),(8,30,26),(31,37,26),(50,43,23),(73,44,21),
             (89,41,17),(99,37,10),(105,25,6))
    rows=[]
    for z,r,d in outline:
        row=[]
        for i in range(24):
            phi=pi*i/12
            a,b=power(sin(phi),.78),power(cos(phi),.73)
            web=4*a if z>58 else 0
            tip=at(z+web-abs(a)**4*max(0,z-69)*.19,a*r,b*d-.092*max(0,z-61))
            row.append(g.vert(tip,mmul(DARK,1.22+.44*b)))
        rows.append(row)
    g.surface('Vestment',rows,caps=True,flip=s<0)
    g.loop('Inlay',at(15),fwd,.031,.0034,INK,n=20)
    g.loop('Inlay',at(19),fwd,.031,.0019,GILT,n=20)
    g.oval('Vestment',at(49,22,-10),.018,.031,.017,LEATHER,v(Y).rotation_difference(fwd),n=13)
    rows=[]
    for j,(z,rise,width) in enumerate(((23,23,18),(26,27,22),(31,29,26),
                                      (47,27,32),(69,24,31),(76,21,29),(78,16,24))):
        row=[]
        for i in range(18):
            a=pi*i/9
            edge=power(sin(a),.61)
            p=at(z+edge*3.6,width*edge,rise-6.7*edge**2+4.3*power(cos(a),.58))
            row.append(g.vert(p,(DARK,GILT,ASH,ASH,ASH,GILT,DARK)[j]))
        rows.append(row)
    g.surface('Inlay',rows,caps=True,flip=s<0)
    for i in (-1,0,1):
        g.seam("Inlay",at(50+i*6.,-19,28.),at(53+i*6.,21,27.),.002,
               INK if i else GILT,n=6)
    # A smooth two-bone transition occupies each fold. Keep the padded tips
    # and protective studs entirely on the distal and proximal links.
    sizes=((91,-31,60,9.2),(101,-10.8,76,10.1),(104,10.8,83,10.5),(100,32,75,10.))
    for j,(z,u,length,radius) in enumerate(sizes):
        names=[f'Digit{j}{side}{i}' for i in range(3)]
        base=at(z,u,0 if j in (1,2) else -1.3)
        joints=[0.,.468,.775]
        for i,f in enumerate(joints):
            g.joint(names[i],names[i-1] if i else hand,base+fwd*(length*f*.001))
        plan=((-13,1.02),(-6,1.12),(0,1.08),(7,1.03),
              (.468*length-6,.965),(.468*length,1.),(.468*length+6,.887),
              (.775*length-4,.862),(.775*length,.889),(.775*length+4,.809),
              (length-5,.737),(length-1.5,.526),(length,.24))
        ids=[hand,weights(hand,names[0],.17),weights(hand,names[0],.537),names[0],
             names[0],weights(names[0],names[1],.5),names[1],
             names[1],weights(names[1],names[2],.52),names[2],names[2],names[2],names[2]]
        def sections(p,i,a):
            wax=.788+.37*max(0.,cos(a))+.039*cos(a*3.1)
            hue=(.13,.047,.022) if i not in (1,4,8) else (.087,.031,.019)
            if i<=1: hue=DARK
            elif i>=10: hue=(.162,.064,.034)
            return p,mmul(hue,wax),ids[i]
        g.cord("Vestment",[base+fwd*(d*.001) for d,r in plan],
               [.001*radius*r for d,r in plan],axis=up,n=10,k=.849,sections=sections)
        p=base+back*(radius*.00083)+fwd*.006
        g.oval('Inlay',p,.0063,.0109,.0079,INK,v(Y).rotation_difference(fwd),names[0],n=9)
        g.oval('Inlay',p+back*.0049,.0033,.0051,.0042,GILT if j in (1,2) else ASH,
               v(Y).rotation_difference(fwd),names[0],n=8)
        if j==3:
            g.loop('Inlay',base+fwd*.019,fwd,.0098,.0017,GILT,names[0],n=12,sides=5)
    a,b="Thumb"+side+"0","Thumb"+side+"1"
    g.joint(a,hand,at(38,29,-7))
    g.joint(b,a,at(65,48,-17))
    thumb=[(22,19,-6),(33,26,-8),(40,30,-9),(49,37,-11),(58,44,-15),
           (65,48,-17),(73,51,-19),(83,55,-20),(91,57,-21),(96,58,-21)]
    g.cord("Vestment",[at(*xyz) for xyz in thumb],
           [.016,.018,.017,.015,.013,.013,.012,.011,.009,.004],LEATHER,
           [hand,weights(hand,a,.17),weights(hand,a,.66),a,a,weights(a,b,.5),b,b,b,b],
           n=11,axis=up,k=.85)
    g.oval("Inlay",at(57,51,-10),.006,.014,.008,DARK,
           v(Y).rotation_difference(fwd+up*.59),a,n=11)

def dress(g):
    core(g)
    for side,s in (("L",-1),("R",1)):
        leg(g,s,side)
        arm(g,s,side)
