"""Hand-fitted skeleton and constrained surface weights for the single Tripo A-pose."""
import numpy as np
from Scan import Scan, folder, ease, unit, surfaces
from Relax import refine

sides=(('L',-1),('R',1))
# Traced through the two locks in front of each shoulder, not behind the cape.
locks=np.array([[.071,1.401,.066],[.076,1.366,.095],[.083,1.333,.116],
                [.084,1.299,.136],[.084,1.265,.149],[.084,1.231,.157],
                [.084,1.199,.159],[.084,1.165,.159]])
# Profiles from the two surfaces of the hanging mantle. Join them to the same
# section so thickness is preserved when the hem swings across a thigh.
cape_y=np.array([.45,.62,.66,.73,.83,.98,1.13,1.23,1.29])
cape_w=np.array([.307,.307,.307,.285,.255,.214,.181,.163,.153])
cape_z=np.array([-.156,-.151,-.147,-.137,-.125,-.102,-.081,-.067,-.065])
def hem(u):
    return .455+.094*np.abs(u)+.115*u*u

def mantle(u,t):
    h=1.255+(hem(u)-1.255)*t
    x=u*np.interp(h,cape_y,cape_w)
    z=np.interp(h,cape_y,cape_z)-(.008+.003*np.cos(u*9.))*np.cos(t*1.26)
    return x,h,z

# The scan is right handed. After conversion, the Focus ear and the thumb of
# the casting hand are on the positive-X side. Joint origins are in metres.
def framework():
    b={}
    def add(name,parent,point):
        assert name not in b and (parent is None or parent in b)
        b[name]=(parent,np.asarray(point,float))
    add("Root",None,(0,0,0))
    add("Pelvis","Root",(0,.918,.032))
    add("Spine","Pelvis",(0,1.034,.046))
    add("Ribs","Spine",(0,1.149,.043))
    add("Chest","Ribs",(0,1.274,.028))
    add("Neck","Chest",(0,1.383,.046))
    add("Head","Neck",(0,1.466,.049))
    for side,s in sides:
        add("Clavicle"+side,"Chest",(.042*s,1.333,.029))
        add("Arm"+side,"Clavicle"+side,(.157*s,1.334,.011))
        add("Fore"+side,"Arm"+side,(.269*s,1.132,.003))
        add("Hand"+side,"Fore"+side,(.399*s,.966,.057))
        # The left locator follows the centre of the curled, gloved palm.
        add("Grip"+side,"Hand"+side,(-.422421,.887653,.078125) if s<0 else (.430*s,.895,.077))
        add("Thigh"+side,"Pelvis",(.085*s,.898,.037))
        add("Shin"+side,"Thigh"+side,(.101*s,.491,.019))
        add("Ankle"+side,"Shin"+side,(.113*s,.106,-.014))
        add("Toe"+side,"Ankle"+side,(.132*s,.045,.086))
        add("Lid"+side,"Head",(.033*s,1.518,.12))
        add("Brow"+side,"Head",(.031*s,1.536,.126))
        add("Eye"+side,"Head",(.033*s,1.518,.133))
        add("Corner"+side,"Head",(.021*s,1.457,.138))
        for j,(x,y,z) in enumerate(locks):
            add(f"Plait{side}{j}",f"Plait{side}{j-1}" if j else "Chest",(s*x,y,z))
        for j in range(6):
            add(f"Sash{side}{j}",f"Sash{side}{j-1}" if j else "Pelvis",
                (s*(.065+.004*j),.952-.0448*j,.139+.0029*j))
        for j in range(4):
            # Little, ring, middle, index. The finger lengths and separators
            # come from cross-sections of the two hands in the source file.
            z=(.032,.0525,.074,.097)[j]
            a=np.array([(.448,.452,.455,.456)[j]*s,(.898,.901,.903,.904)[j],z])
            tip=np.array([(.477,.490,.495,.502)[j]*s,(.847,.835,.828,.843)[j],z+.0019])
            for k,t in enumerate((0,.424,.747)):
                add(f'Digit{j}{side}{k}',f'Digit{j}{side}{k-1}' if k else 'Hand'+side,
                    a+(tip-a)*t)
        add('Thumb'+side+'0','Hand'+side,(.406*s,.937,.102))
        add('Thumb'+side+'1','Thumb'+side+'0',(.417*s,.907,.121))
    for k in range(5):
        for j in range(6):
            add(f'M{k}_{j}',f'M{k}_{j-1}' if j else 'Chest',mantle((k-2)*.5,j*.2))
    assert len(b)==119
    return b

def line_mantle(g,indices,idx,vals):
    """Use a common rest sheet for both skins of the embroidered cape."""
    # If the irregular triangles are relaxed independently, lining and wool
    # take different paths at the very thin scallops during sharp turns.
    # Project along the sloping back, then address the same four joints on
    # both sides.  Width and drop ease inward short of the last moving link.
    x,y,z=g.p[g.cape].T
    release=ease(1.218,1.170,y)
    loose=ease(1.221,1.043,y)
    height=y+.125*release*(z-np.interp(y,cape_y,cape_z))
    u=x/np.interp(height,cape_y,cape_w)
    u=np.clip(u*(1.-.06*loose),-.99999,.99999)
    edge=.455+(hem(u)-.455)*(1.-.024*release)
    drop=(1.255-height)*5./(1.255-edge)
    drop=np.clip(drop*ease(1.245,1.149,y)-.20*loose,0.,4.9999)
    across=2.+2.*u
    j,k=across.astype(int),drop.astype(int)
    chains=np.array([[indices[f'M{col}_{row}'] for row in range(6)] for col in range(5)])
    def soften(t,amount):
        return t+(t*t*(3.-2.*t)-t)*(amount*release)
    s=soften(across-j,.34)
    t=soften(drop-k,.17)
    bones=np.c_[chains[j,k],chains[j,k+1],chains[j+1,k],chains[j+1,k+1]]
    weights=np.c_[(1.-s)*(1.-t),(1.-s)*t,s*(1.-t),s*t]
    # Retain the original geodesic shoulder and feather into it over 48 mm.
    # Combine matching bones before truncating to the four GPU influences.
    seam=(y>=1.170)&(y<1.218)
    original=idx[g.cape][seam]
    blend=release[seam,None]
    influence=np.zeros((len(original),len(indices)))
    rows=np.arange(len(original))[:,None]
    np.add.at(influence,(rows,original),vals[g.cape][seam]*(1.-blend))
    np.add.at(influence,(rows,bones[seam]),weights[seam]*blend)
    bones[seam]=np.argsort(-influence,axis=1,kind='stable')[:,:4]
    weights[seam]=np.take_along_axis(influence,bones[seam],axis=1)
    # The glTF exporter drops sub-0.01% influences. Normalize once here
    # so Blender and the audited UrhoX skin receive the same weight set.
    weights[weights<=1.e-4]=0.
    weights/=weights.sum(axis=1,keepdims=True)
    moving=y<1.218
    select=np.flatnonzero(g.cape)[moving]
    idx[select]=bones[moving]
    vals[select]=weights[moving]
    assert vals.min()>=0 and np.max(abs(vals.sum(1)-1.))<1.e-5

def weights(g,b):
    x,y,z=g.p.T
    X=np.abs(x)
    red,green,blue=g.color.T
    w=np.zeros((len(g.p),len(b)),np.float32)
    labels=list(b)
    indices={name:i for i,name in enumerate(labels)}
    def blend(key,weight,region=None):
        mask=(weight>.00001)
        if region is not None:mask=mask&region
        t=weight[mask]
        w[mask]*=1.-t[:,None]
        w[mask,indices[key]]+=t
    def chain(prefix,param,amt,segments,region):
        ids=np.flatnonzero(region & (amt>.00001))
        t=param[ids].clip(0,segments-.00001)
        k=t.astype(int)
        r=t-k
        j=np.asarray([indices[prefix+str(i)] for i in range(segments+1)])
        w[ids]*=1.-amt[ids,None]
        w[ids,j[k]]+=amt[ids]*(1.-r)
        w[ids,j[k+1]]+=amt[ids]*r
    w[:,indices["Pelvis"]]=1.
    for name,lo,hi in [('Spine',.964,1.084),('Ribs',1.072,1.20),
                       ('Chest',1.189,1.301),('Neck',1.36,1.409),('Head',1.397,1.454)]:
        blend(name,ease(lo,hi,y))
    # Hold all face planes at 100% including the underside of the chin.
    blend("Head",ease(1.399,1.428,y)*ease(.058,.092,z))
    # The nape can turn over a longer arc than the rigid jaw plane.
    back_hair=(y>1.265)&(z<-.042)&(X<.087)
    blend('Chest',np.ones_like(y),back_hair)
    blend('Neck',ease(1.275,1.429,y),back_hair)
    blend('Head',ease(1.357,1.486,y),back_hair)
    placket=g.island(y<.895,[0,.75,.15])
    assert g.apron.sum()<=placket.sum()<357
    # Heal the inside seam of the two trousers progressively above the fork.
    hip_area=~(placket|g.cape|g.back|g.arms)&(y<1.01)
    pocket=ease(.122,.173,X)*ease(.78,.88,y)
    rise=ease(.986,.804,y)*(.55+.45*ease(.00,.066,X))
    rise=np.maximum(rise,ease(.853,.746,y))
    rise*=1.-.64*pocket
    right=ease(-.051,.051,x)*ease(.751,.813,y)+(x>=0)*ease(.813,.751,y)
    blend('ThighL',rise*(1.-right)/np.maximum(1.-rise*right,1.e-6),hip_area)
    blend('ThighR',rise*right,hip_area)
    for side,s in sides:
        side_mask=x*s>=0
        for name,cx,cy,rx,ry,k in [('Lid',.033,1.523,.018,.005,.19),
                                   ('Brow',.031,1.536,.019,.009,.37),
                                   ('Eye',.033,1.518,.013,.006,.58),
                                   ('Corner',.021,1.457,.013,.009,.27)]:
            falloff=((X-cx)/rx)**2+((y-cy)/ry)**2
            blend(name+side,np.exp(-falloff)*k,side_mask&(z>.096))
        # The upper portion of the scan joins the costume. Ramp the hair into
        # its inertial rig along the join and keep the loose tips independent.
        hair=(side_mask&(y>1.153)&(y<1.421)&(X<.118)&(X>.035)&(z>.034))
        front=np.interp(y,locks[::-1,1],locks[::-1,2])
        free=ease(1.405,1.21,y)
        hair_amount=ease(front-.029,front+.004,z)*ease(.046,.067,X)*ease(.117,.098,X)
        hair_amount*=ease(1.418,1.386,y)*ease(1.157,1.215,y)*(.29+.71*free)
        hair_amount*=np.maximum(ease(105,62,green)*ease(111,64,red),
                                .83*ease(1.271,1.235,y))
        hair_amount=np.where(g.braid_ends,1.,hair_amount)
        t=np.interp(y,locks[::-1,1],np.arange(7,-1,-1))
        chain('Plait'+side,t,hair_amount,7,hair)
        # Sleeve cap and axillary fold. Vertex neighbourhood, not X, decides
        # whether lower vertices are on the chest, the arm, or the mantle.
        upper=side_mask&~g.cape&(y>1.215)&(y<1.425)&(z>-.074)&(X>.072)
        bridge=ease(.073,.146,X)*ease(1.425,1.386,y)*ease(-.075,-.043,z)
        blend('Clavicle'+side,bridge,upper)
        angle=(X-.145)*.87+(1.334-y)*.34
        arm=ease(-.045,.052,angle)*bridge
        # Keep the glazed outer stave on the humerus through the swing.
        arm=np.maximum(arm,.97*ease(.137,.17,X)*ease(.113,.047,z))
        arm*=ease(1.185,1.249,y)+(1.-ease(1.185,1.249,y))*ease(.124,.193,X)
        blend('Arm'+side,arm,upper)
        sleeve=side_mask&g.arms
        blend('Arm'+side,np.ones_like(y),sleeve)
        u=unit(b['Hand'+side][1]-b['Arm'+side][1])
        elbow=(g.p-b['Fore'+side][1])@u
        blend('Fore'+side,ease(-.062,.06,elbow),sleeve)
        reach=unit(b['Hand'+side][1]-b['Fore'+side][1])
        wrist=(g.p-b['Hand'+side][1])@reach
        blend('Hand'+side,ease(-.029,.032,wrist),sleeve)
        # The four fingers have separate tips, but share vertices close to the
        # web. Transition before the bend, never assign the thumb by Z alone.
        fingers=sleeve&(y<.941)&(X>.393)
        row=np.array([.032,.0525,.074,.097])
        digit=np.abs(z[:,None]-row).argmin(axis=1)
        for j in range(4):
            name='Digit'+str(j)+side
            start=b[name+'0'][1]
            vec=b[name+'2'][1]-start
            t=(g.p-start)@vec/(vec@vec)
            chain(name,np.interp(t,[0,.424/.747,1],[0,1,2]),ease(-.21,.26,t),2,
                  fingers&(digit==j))
        thumb=fingers&(X<.449)&(z>.091)
        blend('Thumb'+side+'0',ease(.091,.12,z)*ease(.949,.91,y),thumb)
        blend('Thumb'+side+'1',ease(.921,.892,y),thumb)
        hips=side_mask&hip_area
        # Move the front guard like a hinged plate, let the textile behind
        # the knee use a broader blend. Keep both boot soles rigid at rest.
        guard=ease(.021,.064,z)
        blend('Shin'+side,ease(.579+guard*.053,.418+guard*.065,y),hips)
        blend('Ankle'+side,ease(.178,.075,y),hips)
        blend('Toe'+side,ease(.048,.106,z)*ease(.123,.042,y),hips)
    # Two front plackets. The articulated strip has its own thigh colliders.
    tab=placket|((y>=.895)&(y<.981)&(X<.128)&(z>.122))
    along=(.952-y)/.0448
    free=ease(.968,.859,y)
    across=ease(-.071,.071,x)
    def pair(first,second,alpha,mix,u):
        a=alpha*(1.-mix)
        chain(first,u,a/np.maximum(1.-alpha*mix,1.e-6),5,tab)
        chain(second,u,mix*alpha,5,tab)
    pair('SashL','SashR',free,across,along)
    # A 5 by 6 lattice. Interpolate transversally as well as longitudinally
    # to avoid five stiff slabs. The scalloped point is lower in the middle.
    u=np.clip(x/np.interp(y,cape_y,cape_w),-.99999,.99999)
    # Keep the yoke on the driven pivots. The first simulated links can
    # travel far from the neck on landing; their influence starts below it.
    afloat=ease(1.266,1.213,y)
    t=5.*(1.255-y)/(1.255-hem(u))
    t*=ease(1.178,1.068,y)
    k=(2.+u*2.).astype(int)
    for j in range(4):
        mask=g.cape&(k==j)
        bmix=u*2.+2.-k
        chain(f'M{j}_',t,afloat*(1.-bmix)/np.maximum(1.-afloat*bmix,1.e-6),5,mask)
        chain(f'M{j+1}_',t,afloat*bmix,5,mask)
    # A few graph diffusion steps where motion changes abruptly. No heat
    # crosses to a geometrically nearby but disconnected surface. Preserve
    # rigid face planes and give distal phalanges a short falloff.
    neighbours=g.neighbours()
    amount=np.full(len(y),.39,np.float32)
    amount[y>1.411]=0.
    amount[g.cape|g.apron]=.117
    amount[(X>.39)&(y<1.01)]=.205
    amount[g.arms&(y>1.17)]=.69
    amount[(y>1.22)&(y<1.4)&(X>.096)]=.68
    for _ in range(4):
        w+=(neighbours@w-w)*amount[:,None]
    # Relax only the skin around the hard-to-soft transitions. The porcelain
    # rim, original scalp and facial region stay out of this second pass.
    pressure=np.zeros_like(y)
    web=g.arms&(y<.965)&(X>.402)
    pressure[web]=.275
    pressure[hip_area&(y>.723)&(y<.939)]=.422
    pressure[hip_area&(y>.455)&(y<.58)]=.243
    pressure[(X>.096)&(y>1.151)&(y<1.32)&(X<.207)&(z<.095)]=.74
    pressure[(y>1.19)&(y<1.367)&(X>.068)&(X<.211)&(z<-.029)]=.693
    pressure[back_hair&(y<1.459)]=.36
    pressure[placket]=.089
    pressure[g.cape]=.164
    pressure[g.braid_ends]=0.
    for _ in range(12):
        w+=(neighbours@w-w)*pressure[:,None]
    # Across a shared shoulder seam a sleeve can be millimetres from the
    # cape. Distance over the triangles keeps its motion on the arm side.
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import dijkstra
    edges=g.edges
    length=np.linalg.norm(g.p[edges[:,0]]-g.p[edges[:,1]],axis=1)
    graph=coo_matrix((length,edges.T),shape=(len(y),)*2).tocsr()
    dist=dijkstra(graph,directed=False,indices=np.flatnonzero(g.cape),min_only=True,limit=.132)
    follow=ease(.116,.003,np.minimum(.132,dist)).astype('f4')
    for side,s in sides:
        for muscle in ('Arm','Clavicle'):
            influence=w[:,indices[muscle+side]]*follow
            w[:,indices[muscle+side]]-=influence
            w[:,indices['Chest']]+=influence
    idx=np.argsort(-w,axis=1,kind='stable')[:,:4]
    vals=np.take_along_axis(w,idx,axis=1)
    vals[vals<.001]=0.
    vals/=np.maximum(vals.sum(1,keepdims=True),1e-8)
    assert np.all(np.isfinite(vals)) and vals.min()>=0 and np.max(abs(vals.sum(1)-1))<1e-5
    idx,vals=refine(g,b,idx,vals)
    line_mantle(g,indices,idx,vals)
    used=np.bincount(idx[vals>0],minlength=len(b))
    for i,n in enumerate(labels):
        if n.startswith(('Digit','Thumb','Plait','M','Sash')):assert used[i]>0,n
    return idx[g.mapping].astype('u1'),vals[g.mapping].astype('f4')

def prepare():
    scan=Scan()
    scan.anatomy()
    joints=framework()
    idx,vals=weights(scan,joints)
    slots=np.load(folder/'regions.npy',allow_pickle=False)
    assert len(slots)==len(scan.tri) and set(range(len(surfaces)))==set(np.unique(slots))
    np.savez(folder/'bind.npz',positions=scan.pos,normals=scan.normal,uv=scan.uv,
             faces=scan.tri,ids=idx,weights=vals,slots=slots.astype('i4'),materials=surfaces,
             bones=list(joints),parents=[a or '' for a,b in joints.values()],
             origins=[b for a,b in joints.values()])
    print('VH/BIND',len(joints),'joints, normalized',len(idx),'vertex groups',
          'influences',np.bincount((vals>0).sum(1)).tolist())

if __name__=='__main__':prepare()
