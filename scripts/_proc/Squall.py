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
         grow=None, fade=.22, duration=.18, delay=0):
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
    uniform("Lifetime","Lifetime",life,3)
    uniform("Size","StartSize",size,5)
    if offset:
        uniform("Location","StartLocation",offset,7)
    uniform("Velocity","StartVelocity",velocity,21)
    if gravity:
        add(modules,"Module",type="AccelerationConstant",acceleration=gravity,alwaysInWorldSpace="true")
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
cloud=(".33 .168 .092",".104 .122 .157",".132 .174 .188")
sizes=("1.9 1.5 1.7","3.87 3.7 3.5")
grow=[(0,.37),(.32,1.11),(1,1.6)]
emit("Blowout","Chimney","Cinder",41,(.594,1.276),sizes,("-2.47 .082 -2.1","2.54 3.43 1.87"),
     ("1.364 1.184 1.046",".873 .747 .628",".41 .53 .67"),offset=("-.71 -.7 -.6",".74 .87 .6"),
     burst=13,angle=49,grow=grow,duration=.27,alpha=.694,gravity="0 1.51 0")
emit("Blowout","Carbon","Vapour",19,(1.02,2.49),sizes,("-1.5 1.81 -1.34","1.93 3.38 1.63"),
     cloud,offset=("-.63 -.7 -.62",".71 .78 .68"),burst=14,angle=117,grow=grow,duration=.51,
     delay=.176,alpha=.627,fade=.61)
emit("Blowout","Streak","Spindrift",48,(.421,1.88),(".044 .22 .045",".179 1.12 .131"),
     ("-10.74 -4.83 -11.13","10 11.76 10.66"),hot,burst=168,axis="Velocity",gravity="0 -12.31 0")
emit("Blowout","Pulse","Spindrift",0,(.16,.313),("2 2 2","4 4 4"),("0 0 0","0 0 0"),
     hot,alpha=.418,burst=2,grow=[(0,.52),(.38,1.53),(1,.04)])
emit("Blowout","Surge","Discharge",14,(.28,.676),("3.3 3.3 2.7","5.6 5.21 6.1"),
     ("-4.23 -2.63 -4","4.1 4.8 4.63"),blue,burst=11,angle=180,duration=.307)
emit("Crack","Glass","Spindrift",26,(.194,.78),(".04 .25 .07",".11 .68 .17"),
     ("-4.81 -1.14 -5.9","6.31 6.63 4.11"),blue,gravity="0 -8 0",burst=67,axis="Velocity")
emit("Crack","Arc","Discharge",12,(.229,.89),("1.2 1.32 1.13","2.57 2.54 2.53"),
     ("-1.51 -1.61 -1.71","1.56 1.56 1.61"),blue,burst=9,angle=170)
emit("Crack","Charge","Spindrift",0,(.117,.292),("1 1 1","2.4 2.4 2.4"),
     ("0 0 0","0 0 0"),blue,burst=3)
emit("Hiss","Sand","Spindrift",0,(.243,.55),(".024 .26 .04",".069 .519 .083"),
     ("-3 -1 -3","3 5 3"),hot,gravity="0 -9 0",burst=21,axis="Velocity")
emit("Rush","Squall","Spindrift",1536,(.522,.694),(".018 .47 .028",".046 1.114 .059"),
     ("3.14 -26.41 -1.65","5.78 -20.3 -.93"),white,offset=("-13 -.67 -13","13 .68 13"),
     axis="Velocity",alpha=.346,fade=.7,duration=2.37)
emit("Rush","Curtain","Spindrift",965,(.686,.894),(".024 .744 .047",".065 1.252 .091"),
     ("4.64 -31 -3.17","6.42 -23.3 -.83"),white,offset=("-23 0 -22","22 3.4 22"),
     axis="Velocity",alpha=.234,fade=.716,duration=1.917)
emit("Wash","Lace","Spindrift",451,(.169,.455),(".016 .073 .022",".047 .132 .051"),
     ("-.819 .494 -.917","1.13 1.62 .78"),white,offset=("-6.76 -.24 -5","6.74 .15 6.1"),
     gravity="0 -7.73 0",axis="Velocity",alpha=.727,duration=1.517)
emit("Wash","Dew","Deluge",154,(.19,.346),(".164 .164 .164",".287 .287 .287"),("-.07 .02 -.063",".084 .085 .042"),
     white,offset=("-6.6 .017 -4.87","6.65 .041 6.14"),angle=4,alpha=.837,fade=.31,duration=1.62)
emit("Spray","Fall","Spindrift",164,(.472,1.16),(".023 .106 .021",".103 .467 .153"),
     ("-4.51 1.72 -4.23","4.62 7.61 4.47"),white,burst=164,gravity="0 -11 0",axis="Velocity",alpha=.614)
emit("Spray","Foam","Vapour",83,(.371,1.05),(".543 .433 .563","1.32 1.14 1.21"),
     ("-2.4 .721 -2.31","2.6 4.31 2.49"),white,burst=15,angle=65,alpha=.096,grow=grow)
emit("Gills","Oxygen","Spindrift",37,(.62,2.67),(".022 .032 .019",".096 .113 .08"),
     ("-.289 .21 -.238",".341 1.02 .243"),white,offset=("-.2 -.1 -.14",".2 .1 .14"),alpha=.87,
     gravity="0 .81 0",duration=2.23)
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
