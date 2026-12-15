"""Author the storm, discharges and spray as seeded CascadeParticle resources.
Flipbooks are evaluated analytically in BLGL. Their 4x4 chart is sampled by native SubUV.
"""
from pathlib import Path
from xml.etree.ElementTree import Element, SubElement as add, tostring, indent
import sys
ROOT = Path(__file__).resolve().parents[2] / "assets/Effects"
effects = {}


def curve(parent, key, values):
    result = add(parent, key, type="ConstantCurve")
    for t, v in values:
        add(result, "Point", inVal=str(t), outVal=str(v))


def emit(effect, tag, material, amount, life, size, velocity, color,
         *, offset=None, gravity=None, burst=None, angle=0, alpha=1, axis="Square",
         grow=None, fade=.22, duration=.18, delay=0, curl=None, drag=0, per_metre=0):
    seed = 2377 + sum(ord(v)*(i+1)*57 for i, v in enumerate(tag+effect))
    root = effects.setdefault(effect, Element("ParticleSystem",version="2",maxPoolSize="14"))
    bank = add(root, "Emitter", emitterName=tag)
    chart = material in ("Discharge", "Cinder", "Vapour", "Deluge")
    need = add(bank,"Required",material="Materials/"+material+".xml",
               emitterDuration=str(duration), emitterLoops="0" if burst is None else "1",
               emitterDelay=str(delay), screenAlignment=axis, useLocalSpace="false",
               useMaxDrawCount="true",maxDrawCount="1120",sortMode="ViewProjDepth")
    if chart:
        need.attrib.update(subImagesHorizontal="4",subImagesVertical="4",interpolationMethod="Linear")
    start = add(bank,"Spawn")
    add(start,"Rate",type="Constant",constant=str(amount))
    if burst:
        add(add(start,"BurstList"),"Burst",count=str(burst),time="0")
    modules = add(bank, "Modules")

    def module(name):
        return add(modules, "Module", type=name)

    def uniform(name, key, interval, n):
        m = module(name+"_Seeded")
        add(m,key,type="Uniform",min=str(interval[0]),max=str(interval[1]))
        add(m,"RandomSeedInfo", randomSeeds=str(seed+n*91),resetSeedOnEmitterLooping="false")
    if per_metre:
        trail=add(modules,"Module",type="SpawnPerUnit",unitScalar="1",movementTolerance=".001",maxFrameDistance="1.5")
        add(trail,"SpawnPerUnit",type="Constant",constant=str(per_metre))
    uniform("Lifetime","Lifetime",life,3)
    uniform("Size","StartSize",size,5)
    if offset:
        uniform("Location","StartLocation",offset,7)
    uniform("Velocity","StartVelocity",velocity,21)
    if gravity:
        add(modules,"Module",type="AccelerationConstant",acceleration=gravity,alwaysInWorldSpace="true")
    if curl:
        flow=add(modules,"Module",type="CurlNoiseForce",noiseFrequency=str(curl[0]),
                 inWorldSpace="true",panNoiseField=".21 .48 -.12")
        add(flow,"NoiseStrength",type="Constant",constant=str(curl[1]))
    if drag:
        add(module("AccelerationDrag"),"DragCoefficientRaw",type="Constant",constant=str(drag))
    if material=="Vesicle":
        surface=add(modules,"Module",type="KillHeight",absolute="true",floor="false")
        add(surface,"Height",type="Constant",constant="0")
    if angle:
        uniform("Rotation","StartRotation",(-angle,angle),15)
        uniform("RotationRate","StartRotationRate",(-angle*.791,angle*.791),16)
    if grow:
        curve(module("SizeMultiplyLife"),"LifeMultiplier",[(t,(" ".join([str(v)]*3))) for t,v in grow])
    pigment=module("ColorOverLife")
    curve(pigment, "ColorOverLife", [(0,color[0]),(.54,color[1]),(1,color[-1])])
    curve(pigment, "AlphaOverLife", [(0,alpha if burst else 0),(.079,alpha),(fade,alpha*.87),(1,0)])
    if chart:
        curve(module("SubUV"),"SubImageIndex",[(0,0),(.999,15)])
        param=add(module("ParameterDynamic"),"DynamicParam",index="0",paramName="Erode",
                  valueMethod="UserSet",useEmitterTime="false",spawnTimeOnly="false")
        curve(param,"ParamValue",[(0,.01),(.523,.184),(1,1)])


hot=("8 3 .62","4.76 .82 .052",".97 .045 .003")
blue=("2.3 9.2 14.1",".199 3.48 8.84",".42 .4 2")
white=("1.29 1.62 1.86",".547 .977 1.242",".382 .696 .925")
cloud=(".86 .26 .074",".084 .082 .107",".156 .167 .192")
sizes=("1.9 1.5 1.7","3.87 3.7 3.5")
grow=[(0,.37),(.32,1.11),(1,1.6)]
emit("Blowout","Chimney","Cinder",33,(.72,1.47),sizes,("-2.47 .082 -2.1","2.54 3.43 1.87"),
     ("1.364 1.184 1.046",".873 .747 .628",".41 .53 .67"),offset=("-.71 -.7 -.6",".74 .87 .6"),
     burst=10,angle=49,grow=grow,duration=.27,alpha=.78,gravity="0 1.51 0",curl=(.64,3.8))
emit("Blowout","Carbon","Vapour",19,(1.02,2.49),sizes,("-1.5 1.81 -1.34","1.93 3.38 1.63"),
     cloud,offset=("-.63 -.7 -.62",".71 .78 .68"),burst=10,angle=69,grow=grow,duration=.51,
     delay=.227,alpha=.64,fade=.61,curl=(.59,3.2),drag=.78)
emit("Blowout","Streak","Slipstream",67,(.42,1.54),(".023 .18 .035",".067 .87 .093"),
     ("-15.74 -6.83 -13.13","16 14.76 14.66"),hot,burst=176,axis="Velocity",gravity="0 -12.31 0",
     grow=[(0,.64),(.11,1.18),(.59,.64),(1,.09)],drag=1.18)
emit("Blowout","Fireflies","Spindrift",89,(.83,2.36),(".038 .024 .034",".125 .13 .12"),
     ("-6.1 -3.2 -5.7","6.1 7.1 5.7"),hot,offset=("-.72 -.61 -.43",".73 .83 .41"),
     burst=102,delay=.096,duration=.78,gravity="0 .72 0",curl=(1.16,4.23),drag=1.24,fade=.71)
emit("Blowout","Pulse","Spindrift",0,(.083,.158),("2 2 2","4 4 4"),("0 0 0","0 0 0"),
     hot,alpha=.36,burst=2,grow=[(0,.52),(.38,1.53),(1,.04)])
emit("Blowout","Surge","Discharge",9,(.13,.35),("2.53 2.89 2.7","4.7 4.71 4.8"),
     ("-4.23 -2.63 -4","4.1 4.8 4.63"),blue,burst=4,angle=180,duration=.11,alpha=.45)
emit("Crack","Glass","Slipstream",26,(.194,.78),(".017 .14 .07",".074 .55 .17"),
     ("-4.81 -1.14 -5.9","6.31 6.63 4.11"),blue,gravity="0 -8 0",burst=76,axis="Velocity",drag=1.08)
emit("Crack","Arc","Discharge",12,(.193,.65),("1.2 1.32 1.13","2.57 2.54 2.53"),
     ("-1.51 -1.61 -1.71","1.56 1.56 1.61"),blue,burst=6,angle=170,alpha=.83)
emit("Crack","Charge","Spindrift",0,(.117,.292),("1 1 1","2.4 2.4 2.4"),
     ("0 0 0","0 0 0"),blue,burst=3)
emit("Hiss","Sand","Slipstream",0,(.243,.55),(".024 .26 .04",".069 .519 .083"),
     ("-3 -1 -3","3 5 3"),hot,gravity="0 -9 0",burst=21,axis="Velocity")
emit("Rush","Squall","Slipstream",1536,(.522,.694),(".011 .38 .028",".032 .98 .059"),
     ("3.14 -26.41 -1.65","5.78 -20.3 -.93"),white,offset=("-13 -.67 -13","13 .68 13"),
     axis="Velocity",alpha=.29,fade=.7,duration=2.37)
emit("Rush","Curtain","Slipstream",965,(.686,.894),(".018 .614 .047",".046 1.114 .091"),
     ("4.64 -31 -3.17","6.42 -23.3 -.83"),white,offset=("-23 0 -22","22 3.4 22"),
     axis="Velocity",alpha=.18,fade=.716,duration=1.917)
emit("Wash","Lace","Slipstream",451,(.169,.455),(".016 .073 .022",".047 .132 .051"),
     ("-.819 .494 -.917","1.13 1.62 .78"),white,offset=("-6.76 -.24 -5","6.74 .15 6.1"),
     gravity="0 -7.73 0",axis="Velocity",alpha=.727,duration=1.517)
emit("Wash","Dew","Deluge",154,(.19,.346),(".164 .164 .164",".287 .287 .287"),("-.07 .02 -.063",".084 .085 .042"),
     white,offset=("-6.6 .017 -4.87","6.65 .041 6.14"),angle=4,alpha=.837,fade=.31,duration=1.62)
emit("Spray","Fall","Slipstream",164,(.472,1.16),(".017 .086 .021",".081 .389 .153"),
     ("-4.51 1.72 -4.23","4.62 7.61 4.47"),white,burst=167,gravity="0 -11 0",axis="Velocity",alpha=.59)
emit("Spray","Cavity","Vesicle",184,(.54,1.49),(".027 .04 .02",".143 .14 .15"),
     ("-1.88 -5.01 -1.91","1.86 -.48 1.87"),white,offset=("-.46 -.45 -.48",".46 -.18 .48"),
     gravity="0 5.71 0",burst=107,curl=(1.8,3.22),duration=.32,fade=.63,drag=.39)
emit("Spray","Foam","Vapour",83,(.371,1.05),(".543 .433 .563","1.32 1.14 1.21"),
     ("-2.4 .721 -2.31","2.6 4.31 2.49"),white,burst=15,angle=65,alpha=.16,grow=grow,curl=(.9,2.4))
emit("Gills","Oxygen","Vesicle",16,(1.19,2.72),(".031 .032 .019",".086 .078 .08"),
     ("-.249 .31 -.238",".291 .95 .243"),white,offset=("-.15 -.1 -.14",".15 .1 .14"),alpha=.89,
     gravity="0 .81 0",duration=2.23,curl=(2.34,1.22),drag=.61,fade=.59,grow=[(0,.42),(.18,.93),(1,1.13)])
emit("Gills","Fizz","Vesicle",56,(.48,1.39),(".013 .012 .02",".047 .042 .048"),
     ("-.47 .16 -.54",".44 .91 .43"),white,offset=("-.3 -.21 -.23",".3 .21 .24"),
     gravity="0 .55 0",duration=1.24,curl=(1.72,1.13),fade=.42)
# Disturbed plankton stays in the water after the hand has passed.
sea_glow=(".61 5.2 5.1",".032 1.88 3.1",".011 .24 1.19")
emit("Noctiluca","Flecks","Spindrift",0,(.26,.94),(".014 .014 .014",".061 .061 .061"),
     ("-.49 -.23 -.42",".45 .41 .52"),sea_glow,per_metre=33,offset=("-.081 -.07 -.1",".081 .071 .1"),
     duration=1.6,fade=.37,curl=(3.7,3.2),drag=1.69,grow=[(0,.62),(.22,1.14),(1,.29)])
emit("Noctiluca","Bloom","Vapour",0,(.37,.72),(".17 .18 .19",".337 .29 .31"),
     ("-.28 -.15 -.31",".29 .28 .32"),sea_glow,per_metre=12,angle=139,alpha=.033,
     duration=1.6,fade=.21,curl=(2.3,1.91),grow=[(0,.47),(.34,1.16),(1,1.81)])
emit("Noctiluca","Eddy","Vesicle",0,(.29,.91),(".008 .01 .01",".038 .038 .038"),
     ("-.32 -.124 -.24",".27 .44 .33"),white,per_metre=13,offset=("-.092 -.064 -.06",".092 .064 .06"),
     gravity="0 .58 0",duration=1.6,curl=(3.4,1.88),drag=.72,fade=.47)
emit("Splice","Memory","Spindrift",72,(.38,1.87),(".059 .137 .076",".163 .43 .186"),
     ("-.894 .47 -.942",".846 3.61 .924"),blue,offset=("-.92 0 -.92",".92 .12 .92"),
     burst=67,axis="Velocity",alpha=.746,duration=1.08)
emit("Charge","Eye","Discharge",19,(.123,.53),(".812 .812 .8","2.18 2.18 2.18"),
     ("-1.63 -1.63 -1.63","1.63 1.63 1.63"),hot,angle=180,duration=.86)
emit("Sand","Tracks","Vapour",56,(.234,.62),(".273 .273 .273",".593 .593 .593"),
     ("-.946 .45 -1.46",".94 1.34 .719"),(".72 .48 .293",".65 .51 .38",".54 .43 .31"),
     offset=("-.44 0 -.39",".44 .12 .39"),angle=97,duration=1.37,alpha=.54,grow=grow)

if __name__=='__main__':
    ROOT.mkdir(parents=True,exist_ok=True)
    for name, resource in effects.items():
        indent(resource)
        path=ROOT/(name+".effect")
        content=tostring(resource,encoding="utf-8",xml_declaration=True)+b"\n"
        if not path.exists() or path.read_bytes()!=content:
            path.write_bytes(content)
    print("CascadeParticle systems",len(effects),"emitters",sum(len(root) for root in effects.values()))
