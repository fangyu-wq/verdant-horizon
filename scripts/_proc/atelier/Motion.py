"""Retarget CMU and expedition strides, solve interactions and write local UANI tracks."""
from math import sin,cos,pi,sqrt,atan2,degrees
from struct import pack
from pathlib import Path
import numpy as np
from scipy.spatial.transform import Rotation as R
from Transfer import GLB,folder,armature,triangle_data

dest=Path(__file__).resolve().parents[3]/'assets/Animations'

# Metres/second from Pilot and the time between successive right footfalls.
gaits={'Walk':(1.7,.87),'Jog':(4.3,.66),'Sprint':(7.6,.54),'Sneak':(1.72,.86)}
with np.load(dest.parents[1]/'tools/neris_strides.npz') as source:
    strides=dict(source)
strides['Sneak']=strides['Walk']
# The generated fast walk has a raised heel even at mid-stance. Keep the
# measured contact curves and borrow the counter-rotation and arm drive.
# Both fits use right support at .25 and left support at .75.
with np.load(dest.parents[1]/'tools/neris_expedition.npz') as field:
    for gait in ('Walk','Jog'):
        run=gait=='Jog'
        weights=np.array([.32 if run else .08,.68 if run else .33,.62,.74,
                          *([.76 if run else .42,.70 if run else .22,.3,0.]*2)])
        strides[gait]=strides[gait]+(field[gait]-strides[gait])*weights[:,None]

def v(x,y,z): return np.array((x,y,z),dtype=float)
def norm(a): return np.linalg.norm(a)
def unit(a): return a/max(norm(a),1.e-7)
def e(x=0,y=0,z=0): return R.from_euler('YXZ',[y,x,z],degrees=True)
def arc(a,b):
    a,b=unit(a),unit(b)
    q=np.append(np.cross(a,b),1+a@b)
    return R.from_quat(q)

class Pose:
    def __init__(self,bones):
        self.bones=bones
        self.coords={}
        self.angles={}
        self.add('Root')
    def add(self,bone,angle=None,off=None):
        parent,local=self.bones[bone]
        if off is not None: local=local+off
        prev=self.coords[parent] if parent else (v(0,0,0),R.identity())
        self.coords[bone]=prev[0]+prev[1].apply(local),prev[1]*(angle or R.identity())
        self.angles[bone]=local,(angle or R.identity())
    def solve(self,chain,target,pole,aim,roll=0.):
        a,b,c=chain
        p,offset=self.bones[a]
        pos,q=self.coords[p]
        root=pos+q.apply(offset)
        u,w=self.bones[b][1],self.bones[c][1]
        direction=target-root
        axis=unit(direction)
        d=min(max(norm(direction),abs(norm(u)-norm(w))+.001),norm(u)+norm(w)-.00074)
        t=(d*d+u@u-w@w)*.5/d
        elbow=axis*t+unit(pole-axis*(axis@pole))*sqrt(max(0,u@u-t*t))
        first=arc(u,elbow)
        second=arc(w,axis*d-elbow)
        # Share pronation across the sleeve. Twist around the two bind
        # segments, leaving the solved elbow and fingertip target intact.
        if roll:
            first=first*R.from_rotvec(unit(u)*np.radians(-32.*roll))
            second=second*R.from_rotvec(unit(w)*np.radians(14.*roll))
        self.add(a,q.inv()*first)
        self.add(b,first.inv()*second)
        if c.startswith("Hand"):
            # Keep the art-directed twist. Cap flexion relative to the solved
            # forearm, including the recovery beat of a swimming stroke.
            delta=arc(aim.apply(w),second.apply(w)).as_rotvec()
            theta=norm(delta)
            if theta>.542:
                limit=.542+.161*ease((theta-.542)/.312)
                aim=R.from_rotvec(delta*max(0.,1.-limit/theta))*aim
        self.add(c,second.inv()*aim)
    def limb(self,side,arm,target,pole,angle,roll=0.):
        keys=('Arm','Fore','Hand') if arm else ('Thigh','Shin','Ankle')
        self.solve([k+side for k in keys],target,pole,angle,roll)

def ease(q):
    t=min(1,max(q,0))
    return t*t*(3.-2.*t)

def markers(mode,t):
    data=strides[mode]
    a=np.arange(1,len(data)//2+1)*2*pi*t
    return np.einsum('i,ijk->jk',np.r_[1.,np.cos(a),np.sin(a)],data)

def stride_leg(mode,t,s,thigh,foot):
    height,reach,pitch=foot
    speed,period=gaits[mode]
    travel=speed*period
    low=mode=='Sneak'
    run=mode in ('Jog','Sprint')
    # Fold about mid-stance. During support, move the boot back by exactly
    # the distance the controller advances. Rejoin the recorded recovery arc
    # outside contact, where the target and the actor have different reach.
    u=(t+(.25 if s>0 else .75))%1.-.5
    before,after={'Walk':(.242,.265),'Sneak':(.249,.265),
                  'Jog':(.090,.128),'Sprint':(.066,.091)}[mode]
    air=ease(max((-u-before)/.093,(u-after)/.124))
    roll=(pitch-(24. if mode=='Sprint' else 28. if run else 23.))
    roll*=.79 if run else .55 if low else .84
    roll*=.16+.84*ease((abs(u)-before*.48)/(.107 if run else .123))
    toe=-min(30.,max(0.,roll)*.83)*(1.-air)
    yaw=s*(11. if low else 4.)
    heel=e(roll-5.32,yaw)
    # Rotate around the supporting edge of the boot instead of the ankle.
    pivot=v(0,-.061,.10) if roll>0 else v(0,-.093,-.045)
    offset=(e(-5.32,yaw).apply(pivot)-heel.apply(pivot))*(1.-air)
    z=(.016-u*travel+offset[2])*(1.-air)+(reach*(1.10 if run else 1.02)+.018)*air
    rise=max(0.,height-(.087 if run else .078))
    y=.110+offset[1]+rise*air*(1.14 if mode=='Sprint' else .94 if run else .57)
    if low: z+=.076
    x=s*(.136 if low else .072 if run else .088)+air*.046*thigh[0]
    return v(x,y,z),heel,toe

def stride_arm(p,side,s,mode,upper,lower,f):
    # Rebuild the captured humerus and radius directions on the shorter
    # A-pose arm. Open the elbows to clear the mantle and the plated cuff.
    run=mode in ('Jog','Sprint')
    low=mode=='Sneak'
    swing={'Walk':15.,'Sneak':11.,'Jog':6.,'Sprint':31.}[mode]
    drive=e(swing*f-(12. if low else 0.))
    u=drive.apply(upper)
    w=drive.apply(lower)
    width=.43 if low else .38 if run else .30
    u[0]=s*(width+.18*s*u[0]+.11*max(f,0.))
    w[0]=s*((-.061 if run else .142)+.21*s*w[0]-.077*max(-f,0.))
    if run:
        w=e(-11. if mode=='Sprint' else -6.).apply(w)
    elif low:
        w=e(-26.).apply(w)
    u,w=unit(u),unit(w)
    # The hard vambrace occupies space the performer's uncovered elbow did
    # not. Ease the forearm open along its bend plane past 100 degrees.
    flex=arc(u,w).as_rotvec()
    angle=norm(flex)
    if angle>1.745:
        limit=1.745+.19*np.tanh((angle-1.745)/.19)
        w=R.from_rotvec(flex*(limit/angle)).apply(u)
    p.add('Clavicle'+side,e(0,s*8.*f,s*(2.-2.4*f)))
    parent=p.coords['Clavicle'+side][1]
    arm=arc(p.bones['Fore'+side][1],u)
    fore=arc(p.bones['Hand'+side][1],w)
    p.add('Arm'+side,parent.inv()*arm)
    p.add('Fore'+side,arm.inv()*fore)
    p.add('Hand'+side,e(7.+4.*f,-s*9.,s*4.))

def fingers(p,side,s,mode,t,phase):
    """Tendon coupling. Close progressively from the little finger, with
    a more independent index for scanning and a short fan on release."""
    fwd=unit(p.bones['Hand'+side][1])
    rise=v(0,.312,.95)
    up=unit(rise-fwd*(fwd@rise))
    back=np.cross(up,fwd)*s
    curl=.326+.052*sin(phase-.31*s)
    if mode in ('Stalk','Sneak','Slide','Inspect','Land'): curl=.217+.056*sin(phase)
    if mode in ('Sprint','Jog','Hit'): curl=.748+.065*cos(phase)
    if mode=='Saddle': curl=.859+.029*sin(phase)
    if mode in ('Draw','Release'):
        curl=.825 if s<0 else .963
        if mode=='Release' and s>0: curl*=1.-.83*ease(t*4.21)
    if mode in ('Leap','Swim','Tread','Splice'): curl=.097+.047*cos(phase+s*1.57)
    if mode=='Resonate': curl=.679 if s>0 else .076
    for j in range(4):
        k=curl*(1.013-j*.012)
        # The ring and middle fingertips share a short web in this scan.
        if mode=='Resonate' and j>=1: k=.061
        if mode=='Resonate' and j==0: k=min(k,.32)
        if mode=='Release' and s>0 and j==0: k+=.184*ease(t*4.)
        spread=(j-1.55)*(1.-min(1.,k))*(1.84 if mode=='Swim' else 4.47)
        # Proximal link provides a few degrees of radial abduction before flexion.
        for q,degrees in enumerate((2.+k*55.,3.+k*83.,2.+k*46.)):
            bend=R.from_rotvec(up*(-s*degrees*pi/180.))
            if q==0: bend=R.from_rotvec(back*(-s*spread*pi/180.))*bend
            p.add(f'Digit{j}{side}{q}',bend)
    # Oppose the thumb over the radial side and flex the tip separately.
    oppose=R.from_rotvec(fwd*(s*(.107+1.064*curl)))
    p.add('Thumb'+side+'0',oppose*R.from_rotvec(up*(-s*.199*curl)))
    p.add('Thumb'+side+'1',R.from_rotvec(back*(s*(.382+.576*curl))))

def expression(p,side,s,mode,t):
    """Local muscle offsets in mm. Smooth closed clips include bilateral
    saccades. The orbital surface keeps its curvature and shutter hinges."""
    a=t*2*pi
    breathe=sin(a-.387)
    alert={'Draw':1.,'Release':.79,'Slide':.74,'Hit':.87,'Sprint':.41,
           'Saddle':.49,'Sneak':.42,'Stalk':.47,'Swim':.36,'Tread':.126}.get(mode,0.)
    brow=alert*(.891-.129*cos(a))-.143*breathe
    turn=.059*sin(a+1.34)
    excursion=sin(a+.264)*.58
    height=.18*breathe-.236
    if mode in ('Draw','Release'):
        # Small correction as the head catches up. Hold on the target.
        settle=ease((t-.091)*10)
        excursion=(.87*(1.-settle)+.083*settle)*cos(a)+.787*ease((t-.924)*14.)
        height=.62+.29*sin(a)
    if mode in ('Resonate','Splice','Inspect'):
        brow=-.586+.241*sin(a)
        turn=-.145
        height=-.661+.26*cos(a)
    if mode in ('Breathe','Walk'):
        excursion+=.497*(ease((t-.431)*34.)-ease((t-.657)*35.))
    tension=brow+turn*s
    set_mouth=alert*(.89-.08*cos(a))
    p.add('Brow'+side,None,v(-s*.78*tension,-4.67*tension,-.19*tension)*.001)
    p.add('Eye'+side,None,v(excursion,height,-s*.355*excursion)*.001)
    p.add('Corner'+side,None,v(1.1*s*set_mouth,-3.96*set_mouth+.36*breathe,-.63*set_mouth)*.001)

def apron(p,mode):
    # Both front ribbons share one embroidered panel. Drive its rest frame
    # over the advancing knee before the cloth solver supplies free motion.
    inv=p.coords['Pelvis'][1].inv()
    rise=[]
    for side in 'LR':
        axis=inv.apply(p.coords['Shin'+side][0]-p.coords['Thigh'+side][0])
        rise.append(max(0.,min(112.,degrees(atan2(axis[2],-axis[1])))))
    lead=max(rise)
    for side,theta in zip('LR',rise):
        share=.875 if mode in ('Leap','Walk','Sprint','Jog') else .68
        lift=(1.-share)*theta+share*lead
        opening=ease((lift-3.)/29.)
        high=ease((theta-51.)/42.)
        pitch=min(118.,lift*1.032+5.1*opening+5.7*high)
        flap=.015*ease((lift-5.)/12.) if mode in ('Walk','Jog','Sprint','Breathe') else 0.
        if mode=='Leap':pitch+=3.5
        p.add('Sash'+side+'0',e(-pitch),v(0,.013*opening+.032*high,.016*opening+.011*high+flap))

def pose(bones,mode,t,*,unbraced=False):
    p=Pose(bones)
    a=2*pi*t
    breath=sin(a)
    cycle=sin(2*a-.41)
    front=cos(a)
    move=mode in gaits
    low=mode in ('Stalk','Sneak','Inspect','Slide')
    sprint=mode in ('Sprint','Jog')
    landing=mode=='Land'
    swim=mode=='Swim'
    tread=mode=='Tread'
    draw=mode in ('Draw','Release')
    ride=mode=='Saddle'
    sense=mode=='Resonate'
    vault=mode=='Leap'
    slide=mode=='Slide'
    impact=mode=='Hit'
    kneel=mode=='Inspect'
    purify=mode=='Splice'
    forward={'Walk':6,'Jog':14,'Sprint':23,'Stalk':28,'Sneak':31,'Resonate':11,
             'Tread':18,'Saddle':29,'Leap':21,'Draw':4,'Hit':-18,'Splice':9}.get(mode,3.)
    shift=v(.016*breath,-.028+.006*breath,-.012)
    tilt,bank,hips,twist=0.,1.61*breath,0.,3.3*front
    focus=2.*breath
    prop=sin(t*pi)
    if move:
        body=markers(mode,t)
        sway,pelvis,thorax,gaze=body[:4]
        shift=sway*v(.86,.89,.52)+v(0,-.063 if sprint else -.046,.003)
        if not sprint: shift[1]-=.022*cos(2*a)
        hips,tilt,bank=pelvis*v(1.18,.58,1.)
        twist=thorax[0]-hips
        forward+=thorax[1]*.81
        focus=gaze[1]*.56
    if low:
        shift[1]=-.271+(sway[1]*.69 if move else .008*breath)
        shift[2]=-.131
    if slide:
        shift=v(-.084,-.648+.032*prop,.019)
        forward=-22+34*t
        bank,hips,twist=21,-13,48
    if draw:
        shift=v(.033,-.082+.003*breath,-.043)
        hips,twist,bank=21,29,-2
        if mode=='Release': twist-=14*prop
    if sense: hips,twist,bank=-5,24+3.1*front,-7.
    if purify: hips,twist,bank=4,-17-1.3*front,2.
    if vault:
        shift=v(.041,.041+.11*prop,.026)
        bank,hips,twist=-7.*prop,-11.-7.*prop,36.*prop
        forward+=14*prop
    if landing:
        shift=v(.028*prop,-.04-.299*prop,-.121*prop)
        forward=8+37*prop
    if impact:
        shift=v(-.1*prop,-.081-.112*prop,-.087*prop)
        hips,twist,bank=-9.,-19*prop,18.*prop
    if ride:
        # The actor follows the articulated hull. Absorb the residual trot
        # at the pelvis and shoulders, keeping the four contacts in hull space.
        shift=v(.0037*breath,.156+.0035*cycle,0)
        if unbraced:  # Deep hip compression for the weight solver only.
            shift=v(.014*breath,.046+.026*cycle,0)
        forward+=5.*cycle
        bank=5.*breath
    if kneel:
        shift=v(.036,-.399+.009*breath,-.044)
        twist=13+5*front
        forward=31.
    if swim:
        tilt=81-5.*breath
        shift=v(.03*breath,.037*cycle,.032)
        hips,bank,twist,forward=4.76*front,8.*front,-13.58*front+5.37*breath,5.6+2.33*cycle
    if tread:
        shift=v(.044*breath,.031*cycle,-.026)
        tilt,twist=10.,12*front
    base=tilt+forward*.24
    p.add('Pelvis',e(base,hips,bank*.54),shift)
    p.add('Spine',e(forward*.36+.86*breath,twist*.407,bank*.23))
    p.add('Ribs',e(forward*.27-.6*front,twist*.453,bank*.21))
    p.add('Chest',e(forward*.13+.59*front,twist*.14,bank*.029),v(0,.0028*breath,0))
    nod=forward*(-.71)+focus-(24. if swim else 0.)
    if draw: nod=-3.
    if sense or kneel: nod+=9.
    look=-(hips+twist)*.91
    if move: look+=.62*gaze[0]
    if mode=='Breathe': look+=5.7*sin(a-.649)
    p.add('Neck',e(nod*.41,look*.41,-bank*.41))
    p.add('Head',e(nod*.59,look*.59,-bank*.57-.8*front))
    for side,s in (('L',-1),('R',1)):
        f=cos(a)*s
        h=sin(a)*s
        if not move: p.add('Clavicle'+side,e(0,0,s*breath*1.5))
        p.add('Lid'+side,e(0))
        expression(p,side,s,mode,t)
        if move:
            upper,lower,thigh,foot=body[4:8] if s<0 else body[8:12]
            ank,heel,toe=stride_leg(mode,t,s,thigh,foot)
            # Ease into full extension rather than snapping the knee straight
            # when the taller performer reaches beyond the target's leg.
            hip,q=p.coords['Pelvis']
            thigh_root=hip+q.apply(bones['Thigh'+side][1])
            limit=norm(bones['Shin'+side][1])+norm(bones['Ankle'+side][1])-.004
            excess=norm(ank-thigh_root)-limit
            ank-=unit(ank-thigh_root)*.016*np.logaddexp(0.,excess/.016)
            p.limb(side,False,ank,v(s*(.64 if low else .19),0,1.),heel)
            p.add('Toe'+side,e(toe))
            stride_arm(p,side,s,mode,upper,lower,f)
            fingers(p,side,s,mode,t,a)
            continue
        ank=v(s*.146,.113,-s*.057+.013)
        pole=v(s*.137,0,1.)
        heel=e(0,s*7.)
        toe=0.
        hand=v((.258+.007*front)*s,.913+.015*breath,.104+.046*s+.021*front)
        elbow=v(s*.46,-.073,-1.)
        wrist=e(23,s*13.,-s*9.)
        if low:
            ank=v(.213*s,.111,-s*.198+.132)
            pole=v(s*.67,0,1.)
            hand=v(.298*s,.709,.31-.184*s)
            wrist=e(11,s*21,s*13.)
        if slide:
            ank=v(.18*s,.124,.813 if s>0 else .28)
            pole=v(s*1.4,.8,1)
            heel=e(-49 if s>0 else 5,19*s,0)
            hand=v(.611*s,.341 if s<0 else .773,.295 if s<0 else .33)
        if draw:
            ank=v(.227*s,.112,-.206*s)
            pole=v(s*.381,0,1.)
            heel=e(0,s*18+9,0)
            hand=v(.016,1.357,.536) if s<0 else v(.211+.105*prop*(mode=='Release'),1.336,.079)
            elbow=v(s*.82,-.27 if s<0 else .117,-1.)
            wrist=e(-48 if s<0 else 11,16+s*9,0)
        if sense:
            if s>0:
                # A two-finger listening gesture. Track the device on the
                # moving right temple without pushing the elbow above the ear.
                head,look_at=p.coords['Head']
                focus=head+look_at.apply(v(.085,.041,-.020))
                hand=focus+v(.108+.0018*front,-.101,.091)
                elbow=v(.425,-1.,-.056)
                wrist=e(18.68,-117.88,149.9)
            else:
                hand=v(-.357,1.048,.39+.037*breath)
                wrist=e(78.,23.,-23.)
        if purify:
            if s>0: hand=v(.167,1.411+.019*front,.632)
            else: hand=v(-.302,1.143,.36+.019*front)
            wrist=e(-91*s,11*s,12*s)
        if vault:
            pole=v(.59*s,0.,1.)
            ank=v(.20*s,.176+(.476 if s<0 else .306)*prop,-.139+(.521 if s<0 else -.372)*prop)
            heel=e(21+16*s,17*s,0)
            hand=v(.43*s,1.38+.114*s+.14*prop,.06+.424*s)
            wrist=e(51,43*s,51*s)
        if landing:
            ank=v(.236*s,.115,.187*s)
            pole=v(.49*s,0,1.)
            hand=v(.374*s,.947-.583*prop,.169+.31*prop-.086*s)
        if impact:
            ank=v(.24*s,.111,.11*s)
            hand=v(.378*s,1.023+prop*(.468+.11*s),.126-.16*prop)
        if ride and unbraced:
            ank=v(.456*s,.338+.032*cycle,.042)
            pole=v(.612*s,.012,1.)
            heel=e(8,s*19.,0)
            hand=v(.268*s,1.232+.009*breath,.538)
            wrist=e(-24,s*11.,0)
        elif ride:
            # Strider's saddle socket is (0, .444, -.144). The player and
            # the director both place the root .873 m below this socket.
            ank=v(.546*s,.444,.126)
            pole=v(s,.33,.688)
            heel=e(-5.32,s*7.,0)
            hand=v(.223*s,1.276,.511)
            wrist=e(-50.,-21.*s,-9.*s)
        if kneel:
            ank=v(s*.202,.181 if s>0 else .103,-.408 if s>0 else .356)
            heel=e(69 if s>0 else 0,s*7.,0)
            hand=v(.211*s,.401+.192*s,.479+.083*breath)
        if swim:
            # A submerged crawl. Reach parallel to the surface, sweep underneath
            # the torso and recover with a lifted elbow, just outside the ribs.
            root=p.coords['Pelvis'][0]
            clav,clav_rot=p.coords['Clavicle'+side]
            shoulder=clav+clav_rot.apply(p.bones['Arm'+side][1])
            pull,carry=max(0.,h),max(0.,-h)
            wrist_side=.099+.039*pull*pull+.167*carry*carry
            hand=shoulder+v(s*wrist_side,-.113+.045*f-.355*pull**1.63-.078*carry**1.67,
                            .008+.427*f-.046*h)
            elbow=v(s*(1.2+.113*pull),.84-.171*pull,-.215-.822*carry)
            wrist=e(-32.+69.*(1.-f)-21.*carry,s*(6.-15.*pull),s*16.*carry)
            # Two kicks per stroke with a soft knee and a delayed, pointed toe.
            flutter=2.*a+.31
            wave=s*sin(flutter)
            tuck=s*cos(flutter)
            ank=root+v(.127*s,.156*wave-.067,-.771+.024*tuck)
            heel=e(151+16.*wave-10*tuck,3.*s,3.*f)
            pole=v(.19*s,-1.,0)
        if tread:
            ank=v(.231*s,.283+.111*h,-.22+.187*f)
            pole=v(s*.496,0,1.)
            heel=e(52+19.*h,26*s,0)
            hand=v((.524+.115*h)*s,1.218+.133*h,.36+.184*f)
            elbow=v(s*.662,-.4,-1.)
            wrist=e(-28,-26*s,21*s)
        # Source heels are 11 mm higher than the ball in the A-pose.
        # Settle the full sole when grounded. The runtime handles slopes.
        if not (swim or tread or vault or ride):
            heel=heel*e(-5.32)
        p.limb(side,False,ank,pole,heel)
        p.add('Toe'+side,e(toe))
        # Let the clavicle share an overhead reach with the upper arm.
        # Compute the swing in rib space, including during the prone crawl.
        chest=p.coords['Chest']
        towards=chest[1].inv().apply(hand-chest[0])-v(.157*s,.06,-.017)
        level=unit(towards)[1]
        flex=ease((level+.69)/1.64)
        forward_reach=unit(towards)[2]*ease((level+.85)/.94)
        p.add('Clavicle'+side,e(0.,-s*forward_reach*10.,
                                  s*(breath*1.5+flex*23.)))
        roll=1. if draw and s>0 else -prop if impact and s<0 else 0.
        p.limb(side,True,hand,elbow,wrist,roll)
        fingers(p,side,s,mode,t,a)
    # Keep the upper pleats loose. The hem still trails through five chains.
    # Send the cloth behind the hips *before* compressing into a skid.
    for j in range(5):
        wind=1.69*sin(a+.86*j) if not (slide or landing) else 0.
        bow=(.7,4.8,-.8,4.3,.9)[j]+wind
        if slide: bow+=71.-2.4*t
        elif mode=='Jog': bow+=4.5
        elif kneel: bow+=6.2
        elif swim: bow+=3.
        elif ride and not unbraced: bow+=22.
        p.add(f'M{j}_0',e(bow))
    apron(p,mode)
    return p.angles

def write_motion(mode,bones,seconds):
    n=max(16,round((60 if mode in gaits else 30)*seconds))
    samples=[pose(bones,mode,j/n) for j in range(n+1)]
    name='Neris_'+mode
    with (dest/(name+'.ani')).open('wb') as out:
        out.write(b'UANI'+name.encode()+b'\0'+pack('<fI',seconds,len(samples[0])))
        for key in samples[0]:
            out.write(key.encode()+b'\0'+pack('<BI',3,n+1))
            last=None
            for i,sample in enumerate(samples):
                p,r=sample[key]
                q=r.as_quat()
                if last is not None and q@last<0.: q=-q
                last=q
                assert np.all(np.isfinite(q))
                out.write(pack('<8f',seconds*i/n,*p,q[3],*q[:3]))
    return n+1

def create():
    dest.mkdir(exist_ok=True)
    blob=GLB(folder/'Neris.glb')
    rig=armature(blob,triangle_data(blob)[0])
    bones={name:(rig[i][0] if i>=0 else None,local.astype(float)) for name,i,local,*_ in rig}
    times=dict(Breathe=3.7,Stalk=2.94,
               Leap=1.01,Slide=.861,Land=.38,Saddle=.588,Tread=2.,Swim=1.19,
               Resonate=1.67,Draw=2.3,Release=.379,Inspect=1.767,Splice=1.36,Hit=.623)
    times.update({mode:period for mode,(_,period) in gaits.items()})
    counts=[write_motion(k,bones,t) for k,t in times.items()]
    print('VH/MOTION',len(times),'clips',sum(counts),'key poses')

if __name__=='__main__': create()
