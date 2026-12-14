"""Offline, 48 kHz stereo sound stage for Sunken Wilds.

The only source audio is the game's own SoundSynth bank, bounced by FilmMix.lua.
Event offsets and the short edit are integers in the director's 60 Hz timebase.
"""
from functools import lru_cache
import json
import math
import re
from pathlib import Path
import subprocess

import numpy as np
from scipy.io import wavfile
from scipy import signal
from scipy.ndimage import maximum_filter1d, gaussian_filter1d

RATE=48000
FRAME=800
BLOOMS=(3941,3960,3979,3997,4016)
# The vertical assembly is cut to six 96 bpm bars. Each record gives the first source
# frame, duration and optical centres (master width fractions) along the local rail.
VERTICAL=[
    (855,150,[.686,.734,.791,.706,.4,.392,.415,.457,.483,.506,.531,.54,.557]),
    (1278,50,[.403,.375,.361,.379,.429]),
    # Follow Neris in profile until the forward antler crosses her face.
    # The edit also takes the matching rain, call and hoofbeats from the mix.
    (1440,75,[.491,.502,.509,.513,.52,.53,.545,.568,.605]),
    (1708,62,[.524,.531,.525,.536,.527]),
    (1903,127,[.49,.483,.483,.485,.49,.489,.46,.496,.544,.687]),
    (2098,98,[.358,.43,.532,.682,.615,.53,.509,.487,.414]),
    (3108,60,[.434,.445,.471,.468,.427]),  # H3.5 portrait, leave space ahead of the eyes
    (3264,64,[.58,.584,.548,.497,.486,.51]),
    (3353,64,[.493,.486,.49,.498,.51]),
    (3930,150,[.791,.772,.59,.401,.397,.421,.446,.418,.406]),
]
assert sum(n for _,n,_ in VERTICAL)==900

def read_strokes(text):
    """Actual wrist passes from the weighted rig. World-space sound follows the rail camera."""
    regex=r'^VH/STROKE f=(\d+) hand=(-?1) range=([\d.]+) pan=(-?[\d.]+) depth=(-?[\d.]+)'
    data=[(int(f),int(side),float(d),float(pan),float(depth))
          for f,side,d,pan,depth in re.findall(regex,text,re.M)]
    assert data==sorted(data) and len({e[0] for e in data})==len(data)
    for f,hand,distance,pan,depth in data:
        assert 1976<=f<2757 and distance>0 and abs(pan)<=1. and depth>0, f
    for start,end in ((1976,2460),(2460,2757)):
        pairs=[(f,side) for f,side,_,_,_ in data if start<=f<end]
        assert pairs and pairs[0][0]-start<48 and end-pairs[-1][0]<76,pairs
        assert all(32<=b-a<=40 and u==-v for (a,u),(b,v) in zip(pairs,pairs[1:])),pairs
    return data


def read(directory,sound,index=1):
    rate,x=wavfile.read(directory/f'{sound}{index}.wav')
    assert rate==RATE and x.dtype==np.int16
    return np.float32(x.reshape(len(x),-1))*(1./32768.)

def passage(x,hz,kind='lowpass',order=2):
    sos=signal.butter(order,hz,fs=RATE,btype=kind,output='sos')
    return np.float32(signal.sosfilt(sos,x,axis=0))


def envelope(samples,knots):
    u,v=zip(*knots)
    return np.interp(np.arange(samples),np.asarray(u)*FRAME,v).astype(np.float32)[:,None]


def level(x):
    return 10*np.log10(np.maximum(1.e-12,(x*x).mean()))


class Edit:
    def __init__(self,bank):
        self.read=lru_cache(maxsize=75)(lambda name,variant=1: read(bank,name,variant))
        self.music=np.zeros((4500*FRAME,2),np.float32)
        self.effects=np.zeros_like(self.music)
        self.events=[]
        self.delay=np.zeros_like(self.music)

    def spot(self,frame,name,gain,variant=1,pan=0.,rate=1.,room=.13,cutoff=0):
        """Stamp a source with an equal-power pan and an optional room return."""
        start=int(frame)*FRAME
        a=self.read(name,variant)
        if rate!=1.:
            a=signal.resample_poly(a,1000,round(1000*rate),axis=0)
        if cutoff:
            a=passage(a,cutoff)
        a=a[:len(self.effects)-start]
        portion=slice(start,start+len(a))
        voice=a*np.asarray([math.sqrt(1-pan)*gain,math.sqrt(1+pan)*gain],np.float32)
        self.effects[portion]+=voice
        if room>0: self.delay[portion]+=voice*room
        self.events.append((int(frame),name,variant))

    def bed(self,name,knots,background=True):
        wave=self.read(name)
        dest=self.music if background else self.effects
        gains=envelope(len(dest),knots)
        for start in range(0,len(dest),len(wave)):
            target=slice(start,min(len(dest),start+len(wave)))
            chunk=wave[:target.stop-start]
            if chunk.shape[1]==1:
                # Spatial ambience: offset only the right side of a continuous loop.
                r=np.roll(wave,len(wave)//3,axis=0)
                chunk=np.concatenate([chunk,r[:len(chunk)]],axis=1)
            dest[target]+=chunk*gains[target]

    def orchestra(self):
        self.bed('canopy',[(0,.014),(137,.182),(380,.232),(595,.16),(708,.123),(1160,.139),
                           (1300,.196),(1772,.23),(1925,.08),(2000,.127),(2300,.24),(2630,.127),
                           (2756,.095),(2901,.211),(3150,.151),(3395,.09),(3750,.213),(4092,.114),(4200,0)])
        self.bed('seeds',[(0,0),(246,.013),(357,.379),(575,.477),(675,.173),(969,.327),
                          (1201,0),(1866,.067),(2055,.136),(2209,.46),(2427,.42),(2729,.12),(2934,0),
                          (3510,.04),(3653,.336),(3985,.522),(4147,.221),(4250,0)])
        self.bed('run',[(0,.0),(1039,0),(1134,.184),(1200,.441),(1658,.55),(1757,.428),
                        (1827,.034),(1940,0),(2554,0),(2644,.072),(2844,.201),(2990,.436),
                        (3068,.432),(3145,.029),(3200,0),(3373,.35),(3450,.093),(3565,.0),
                        (3599,.346),(3975,.43),(4112,.079),(4249,0)])
        self.bed('chorale',[(0,.043),(241,.116),(377,.245),(538,.234),(648,.01),
                            (1113,.073),(1296,.263),(1723,.288),(1977,.041),(2072,0),
                            (2655,.027),(2863,.162),(2966,.373),(3141,.251),(3210,.04),
                            (3489,.254),(3625,.369),(3925,.417),(4080,.326),(4212,0)])
        self.bed('breakers',[(0,.138),(233,.264),(305,.127),(790,.062),(1302,.119),(1977,.21),
                             (1994,.0),(3599,0),(3683,.048),(4021,.086),(4487,.025)],False)
        self.bed('cascade',[(0,0.),(209,0.),(352,.041),(571,.08),(619,.0),
                            (1515,.0),(1683,.076),(1914,.149),(1987,.0),(3886,.0),
                            (4042,.026),(4080,.0),(4380,.0),(4432,.049),(4499,.0)],False)
        self.bed('rain',[(0,0),(1202,.0),(1299,.114),(1685,.143),(1857,.108),(1982,.077),(1994,.0),
                         (4230,0),(4248,.078),(4305,.062),(4346,0)],False)
        self.bed('depth',[(0,0),(1953,.0),(2003,.211),(2186,.186),(2325,.115),(2700,.237),
                          (2763,.023),(2790,0)],False)
        self.bed('turbine',[(0,0),(2651,0),(2830,.037),(2989,.142),(3194,.074),(3473,.138),
                            (3617,.0)],False)
        self.bed('tension',[(0,0),(3049,0),(3148,.055),(3210,.116),(3213,0),
                            (3292,0),(3345,.056),(3356,0)],False)
        coda=self.read('solstice')
        i=4050*FRAME
        self.music[i:i+len(coda)]+=coda*.217


    def foley(self,strokes):
        hit=self.spot
        # Sea, main title, and the sudden drop to the level of the seed heads.
        hit(4,'keel',.119,1,-.22,1.,.24)
        hit(56,'swell',.102,2,.3,1.06)
        hit(122,'spring',.094,1,.13,.501,.16)
        hit(245,'swell',.157,1,.076,.983,.19)
        hit(324,'gull',.033,1,-.45,1.06,.196,6200)
        hit(372,'gull',.029,2,.53,.86,.175)
        hit(396,'keel',.124,1,.11,1.,.24)
        hit(562,'reed',.058,2,.25,.662)
        for i,frame in enumerate((606,633,664,688,720,749,787,813,839)):
            hit(frame,'wood',.047+.013*(i%2),1+i%3,.18*(-1)**i,.83+.084*(i%3),.05)
            if i not in (2,5):
                hit(frame+3,'reed',.028+.012*(i%3),1+(2*i)%3,-.29*(-1)**i,.741+.127*(i%3),.03,5400)
        hit(733,'call',.071,1,.58,1.17,.154,1600)
        hit(801,'swell',.127,2,-.04)
        hit(876,'ripple',.356,1,0.,1.,.29)
        hit(946,'spring',.093,1,-.21,1.501)
        for i,n in enumerate((963,997,1045,1096)):
            hit(n,'hoof',.146+.035*i,1+i%3,-.217+.094*i,.871+.047*i,.097)
        hit(1007,'signal',.173,1,.23,1.122)
        hit(1084,'call',.231,2,-.06,.97,.239)
        hit(1125,'swell',.218,2,.211)
        # A syncopated double beat, then the second animal closes from camera right.
        hit(1200,'keel',.181)
        for j,n in enumerate(range(1200,1797,19)):
            drive=1.0 if n<1567 else .62
            hit(n,'hoof',(.192+.036*(j%2))*drive,1+j%3,.051,.814+.059*(j%4),.075)
            hit(n+6,'hoof',.127*drive,1+(j+1)%3,-.131,1.047+.089*(j%2),.09)
            hit(n+7,'reed' if n<1320 else 'paddle',.128,1+j%3,.211,1.457+.16*(j%2),.03)
            if 1290<n<1630:
                f=(n-1290)/340.
                hit(n+12,'hoof',.131*(.467+f),1+j%3,.66-1.21*f,1.197+.047*(j%4))
        hit(1298,'thunder',.254,1,.331,.93,.37)
        hit(1418,'signal',.132,1,.472,.674)
        hit(1471,'call',.181,3,-.334,.927,.193)
        hit(1576,'thunder',.161,2,-.564,1.19,.26)
        hit(1610,'clang',.141,1,-.34,.57)
        hit(1644,'swell',.284,2,.1)
        hit(1718,'string',.474,2)
        hit(1731,'rupture',.337,1,0.,.963,.227)
        hit(1742,'scatter',.442,3,.507,.91,.28)
        hit(1764,'scatter',.259,1,-.597,1.21,.118)
        for k,n in enumerate((1800,1813,1826,1839,1851)):
            hit(n,'wood',.231+.018*k,1+k%3,.17*(-1)**k,.88+.12*(k%3))
        hit(1852,'reed',.253,1,-.242,.57)
        hit(1870,'scatter',.121,1,.79,.897,.13,1800)
        hit(1899,'swell',.246,2,-.122)
        hit(1976,'plunge',.599,1,.06,.88,.226)
        hit(1992,'keel',.134,2,.256,.68,.19,850)
        # A pressure front on the power stroke. The ramp opens into a larger
        # resonant space. The mechanical swimmer has a distinct, lower wash.
        for j,(n,side,d,pan,depth) in enumerate(strokes):
            distance=1./(1.+(d/6.24)**2)
            tunnel=n>=2460
            amount=(.234 if tunnel else .192)*distance*(1.+side*.038)
            pitch=.956+.023*side+.015*(j%3)-.003*depth
            hit(n,'stroke',amount,1+(j*3)%5,pan*.86,pitch,.327 if tunnel else .098,1840.-d*68.)
        hit(2064,'call',.201,2,-.235,.539,.33)
        hit(2118,'signal',.228,1,.23,.756,.48)
        hit(2183,'paddle',.097,3,-.232,.61,.17,653)
        hit(2261,'spring',.185,1,.1,1.26,.316)
        hit(2376,'ripple',.109,1,.18,.838,.23)
        hit(2459,'keel',.164,1,.05,1.12,.332)
        for j,n in enumerate((2497,2546,2597,2649)):
            hit(n,'clang',.079,1+j%3,.597*(-1)**j,.517+.117*j,.482,1970)
        hit(2681,'swell',.206,2)
        hit(2757,'plunge',.301,2,.062,1.331,.28)
        for i,n in enumerate(range(2775,2884,15)):
            hit(n,'wood',.19-.012*i,1+(i+2)%3,.14*(-1)**i,.82+.12*(i%2),.44)
        hit(2848,'clang',.142,2,.317,.41,.483)
        hit(2903,'signal',.141,1,-.081,.843,.417)
        hit(2942,'call',.257,3,0.,.701,.312)
        hit(2963,'hoof',.31,2,-.281,.616,.362)
        hit(2987,'hoof',.356,1,.31,.602,.364)
        hit(3002,'wood',.236,2)
        hit(3016,'reed',.404,2,-.27,.489,.232)
        hit(3024,'scatter',.264,3,-.17,.661,.52)
        hit(3078,'clang',.082,1,.362,.514,.24)
        hit(3135,'swell',.23,2,.274)
        hit(3210,'string',.522,1,-.097,.693,.381)
        hit(3221,'swell',.116,2,.252,1.173,.118)
        hit(3285,'clang',.474,3,.21,.82,.423)
        hit(3288,'scatter',.331,2,-.513,.611,.41)
        hit(3329,'signal',.104,1,-.224,1.581)
        hit(3351,'string',.518,3,-.056,1.046,.317)
        hit(3377,'rupture',.376,2,.074,.88,.34)
        hit(3378,'keel',.161,2,-.127,1.,.209)
        hit(3387,'scatter',.479,3,.56,1.2,.268)
        hit(3394,'scatter',.297,2,-.453,.784,.47)
        hit(3423,'call',.157,2,-.053,.671,.33)
        hit(3487,'clang',.141,2,-.416,.75,.49)
        # Each beacon group answers one octave above the last.
        hit(3457,'swell',.156,1,.058)
        hit(3607,'keel',.172,1,-.027,1.,.177)
        hit(3609,'spring',.186,1,-.163,.788,.381)
        for j,n in enumerate((3657,3694,3732,3769,3807,3844)):
            hit(n,'signal',.049+.006*j,1,(-1)**j*(.316+.061*j),2**((j-3)/6),.51)
        hit(3756,'ripple',.148,1,.241,.704,.19)
        hit(3941,'gull',.028,2,.446,.763,.231,2800)
        for j,frame in enumerate(BLOOMS):
            hit(frame,'pollen',.052-.003*j,j+1,-.57+.188*j,1.,.36)
        hit(4036,'reed',.028,3,-.51,.77)
        for i,n in enumerate((4080,4155,4230,4305,4380)):
            hit(n,'aperture',.149-.012*i,i+1,.11*(i-2),1.,.244)
        hit(4305,'spring',.071,1,-.091,1.12,.37)
        hit(4380,'keel',.109,1,.076,1.,.379)

    def rooms(self):
        # Unequal first reflections, decorrelated gallery tail, and a low-pass curtain at the meniscus.
        reflections=passage(self.delay,6100)
        for i,millis in enumerate((37,59,89,137,161,217,283,311,397,473,553,677,823,1019,1231,1541)):
            samples=round(millis*RATE/1000)
            gain=.74*math.exp(-millis*.00194)
            self.effects[samples:]+=gain*reflections[:-samples,::(-1 if i%2 else 1)]
        ocean=envelope(len(self.effects),[(0,0),(1980,0),(1996,1),(2749,1),(2766,0)])
        self.effects+=(passage(self.effects,1570,order=3)-self.effects)*ocean*.94

    def printmaster(self,vertical=False):
        if not vertical:
            return self.music+self.effects
        n=900*FRAME
        sound=np.zeros((n,2),np.float32)
        # Hard visual cuts with de-clicked FX joins and short outgoing tails.
        begin=0
        for number,(frame,total,_) in enumerate(VERTICAL):
            frames=total*FRAME
            extra=min(5*FRAME,n-begin-frames)
            a=self.effects[frame*FRAME:frame*FRAME+frames+extra].copy()
            if number:
                a[:4*FRAME]*=np.sin(np.linspace(0,np.pi/2,4*FRAME))[:,None]
            if extra:
                a[-extra:]*=np.cos(np.linspace(0,np.pi/2,extra))[:,None]
            sound[begin:begin+len(a)]+=a
            begin+=frames
        assert begin==n
        # Keep the orchestra in phase across the four jumps in the story.
        for name,points in (
            ('run',[(0,.23),(68,.373),(172,.523),(339,.494),(381,.284),(473,.24),
                    (559,.489),(678,.566),(732,.067),(750,.451),(829,.239),(896,0.)]),
            ('canopy',[(0,.176),(360,.119),(451,.192),(692,.131),(802,.211),(865,.16),(900,.0)]),
            ('seeds',[(0,.334),(128,.255),(268,0),(384,.17),(521,.261),(652,.025),(733,.234),(841,.451),(900,.041)]),
            ('chorale',[(0,.121),(229,.238),(407,.19),(601,.236),(754,.374),(836,.328),(900,0)])):
            sound+=self.read(name)[:n]*envelope(n,points)
        for frame,gain,idx in ((0,.144,1),(750,.207,2)):
            start=frame*FRAME
            voice=self.read('keel',idx)[:n-start]
            sound[start:start+len(voice)]+=voice*gain
        return sound


def loudness(x):
    cmd=['ffmpeg','-hide_banner','-nostdin','-f','f32le','-ar','48000','-ac','2','-i','pipe:0',
         '-af','loudnorm=I=-15:TP=-1.8:LRA=11:print_format=json','-f','null','-']
    msg=subprocess.run(cmd,input=np.float32(x).tobytes(),capture_output=True,check=True).stderr.decode('utf8')
    raw=json.loads(msg[msg.rfind('{'):msg.rfind('}')+1])
    return {k[6:]:float(v) for k,v in raw.items() if k.startswith('input_')}


def master(x,destination):
    # Remove infrasonics and retain the same duration down to the last sample.
    x=passage(x,29,'highpass')
    n=len(x)
    x[:2400]*=np.linspace(0,1,2400)[:,None]
    x[-14400:]*=np.linspace(1,0,14400)[:,None]
    assert np.isfinite(x).all()
    initial=loudness(x)
    drive=10**((-14.34-initial['i'])/20)
    x*=drive
    # A linked two-channel crest limiter. Envelope points are spaced 1ms apart.
    # This preserves small interaural level differences and stereo placement.
    pk=np.max(np.abs(x).reshape(-1,48,2),axis=(1,2))
    anticipate=maximum_filter1d(pk,25,origin=-6)
    curve=np.minimum(1.,.769/np.maximum(.0001,anticipate))
    curve=gaussian_filter1d(curve,4.1)
    gain=np.interp(np.arange(n),np.arange(len(curve))*48,curve)
    x*=gain[:,None].astype(np.float32)
    # Soft shoulder for any remaining transients above -2.5 dB.
    top=np.maximum(0,np.abs(x)-.746)
    x=np.sign(x)*(np.minimum(.746,np.abs(x))+.078*np.tanh(top/.078))
    report=loudness(x)
    adjust=min(-15.-report['i'],-1.85-report['tp'])
    x*=10**(adjust/20)
    left=np.int16(np.clip(np.rint(x*32767.),-32767,32767))
    assert not (left==32767).any() and not (left==-32767).any()
    result=loudness(np.float32(left)/32768.)
    assert result['tp']<=-1.48 and -17.7<=result['i']<=-13.,result
    assert -55.<level(x[-RATE:]) and level(x[:RATE])>-50.
    wavfile.write(str(destination),RATE,left)
    return {'file':destination.name,'frames':n//FRAME,'samples':n,'channels':2,
            'rate':RATE,'LUFS':result['i'],'true_peak_dBTP':result['tp'],'LRA':result['lra'],
            'crest_reduction_db':round(float(-20*np.log10(curve.min())),2)}


def render(directory,bank,strokes):
    edit=Edit(bank)
    edit.orchestra()
    edit.foley(strokes)
    edit.rooms()
    master_mix=master(edit.printmaster(),directory/'programme.wav')
    short_mix=master(edit.printmaster(True),directory/'reprise.wav')
    summary={'source':'Game/Sound/Canopy + _proc/FilmMix / SoundSynth','samples_per_frame':FRAME,
             'main':master_mix,'short':short_mix,'cues':len(edit.events),'vertical':VERTICAL,
             'wrist_passes':strokes}
    (directory/'marks.json').write_text(json.dumps({'mix':summary,'events':sorted(edit.events)},indent=2),'utf8')
    return summary


if __name__=='__main__':
    import sys
    marks=read_strokes(Path(sys.argv[3]).read_text(encoding="utf8"))
    print(json.dumps(render(Path(sys.argv[1]),Path(sys.argv[2]),marks),indent=2))
