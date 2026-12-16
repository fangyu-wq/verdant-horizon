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
         grow=None, fade=.22, duration=.18, delay=0, curl=None, drag=0, per_metre=0, ring=None):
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
    if material=="NacreTrail":
        add(bank,"TypeDataRibbon",maxParticleInTrailCount="72",renderAxis="CameraUp",
            distanceTessellationStepSize=".061",spawnInitialParticle="true",deadTrailsOnDeactivate="true")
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
    if ring:
        radius, low, high = ring
        vent=add(modules,"Module",type="LocationPrimitiveCylinder",heightAxis="Z",surfaceOnly="true",
                 velocity="true",radialVelocity="true")
        add(vent,"StartRadius",type="Constant",constant=str(radius))
        add(vent,"StartHeight",type="Constant",constant=".08")
        add(vent,"VelocityScale",type="Uniform",min=str(low),max=str(high))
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
# The seam opens perpendicular to the fish's gaze. Ejected air then rises in world space.
emit("PufferVent","Jets","Slipstream",0,(.21,.31),(".037 .17 .02",".071 .39 .04"),
     ("-.08 -.08 -.2",".08 .08 .2"),("2.1 3.5 4.3","1.1 2.2 2.6",".42 1.17 1.36"),
     burst=28,axis="Velocity",ring=(.455,7.8,10.4),drag=3.6,fade=.34,grow=[(0,.64),(.27,1.13),(1,.14)])
emit("PufferVent","Pearls","Vesicle",0,(.53,.87),(".035 .035 .035",".105 .105 .105"),
     ("-.06 -.12 -.21",".06 .12 .21"),white,burst=54,ring=(.425,5.4,9.5),
     gravity="0 3.6 0",drag=3.2,curl=(2.8,1.26),fade=.47,grow=[(0,.41),(.19,1.),(1,.62)])
# A flower call bleeds off the pressure in a slow rising collar of foam.
emit("PufferRelief","Sigh","Vesicle",0,(.76,1.49),(".044 .04 .04",".174 .17 .17"),
     ("-.21 .23 -.14",".21 .73 .19"),white,burst=35,ring=(.47,.39,1.4),
     gravity="0 2.1 0",curl=(2.15,1.3),drag=1.4,fade=.54,grow=[(0,.24),(.24,1.),(1,.69)])
emit("PufferRelief","Pollen","Spindrift",0,(.83,1.57),(".071 .07 .07",".21 .2 .2"),
     ("-.31 .22 -.53",".31 1.21 .47"),("5.1 3.3 1.2","3.6 2.3 .64","1.1 .68 .33"),
     burst=41,ring=(.5,.69,2.),drag=1.28,curl=(3.1,1.53),fade=.48,grow=[(0,.18),(.26,1.),(1,.05)])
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
# The long wings shed two narrow vortices. Their bubbles rise out of the plankton trail.
emit("Undertow","Roll","Vesicle",0,(.79,1.87),(".016 .016 .02",".089 .089 .09"),
     ("-.24 -.23 -.31",".29 .34 .31"),white,per_metre=13,gravity="0 1.13 0",duration=1.37,
     curl=(2.17,2.43),drag=1.17,fade=.46,grow=[(0,.19),(.34,1.),(1,.61)])
emit("Undertow","Wake","Spindrift",0,(.63,1.74),(".029 .029 .02",".087 .087 .09"),
     ("-.14 -.11 -.24",".14 .16 .27"),sea_glow,per_metre=24,curl=(2.91,2.17),drag=1.67,
     alpha=.71,duration=1.37,fade=.24,grow=[(0,.37),(.23,1.27),(1,.31)])
# Grass awns are carried downwind rather than radiating from the actor.
straw=("2.31 1.72 .71","1.36 1.15 .71",".81 .63 .47")
emit("Winnow","Awn","Slipstream",19,(.59,1.84),(".018 .058 .02",".041 .186 .06"),
     (".81 .4 -.71","3.16 2.49 1.13"),straw,offset=("-.91 -.22 -.48",".81 .46 .58"),
     burst=14,axis="Velocity",curl=(1.53,2.51),gravity=".52 -1.78 0",drag=.47,fade=.57,alpha=.84)
emit("Winnow","SeedDust","Spindrift",18,(.86,2.28),(".026 .026 .02",".097 .097 .08"),
     (".89 .38 -.81","2.73 1.78 .94"),straw,burst=21,curl=(2.43,1.77),drag=.52,alpha=.68)
emit("Sand","Tracks","Vapour",31,(.42,1.03),(".32 .263 .291",".87 .673 .712"),
     ("-.746 .21 -.94","1.34 .72 .81"),(".52 .36 .193",".61 .48 .32",".62 .54 .42"),
     offset=("-.44 0 -.39",".44 .12 .39"),angle=97,duration=1.37,alpha=.29,curl=(1.6,.81),grow=grow)
emit("Sand","Grit","Slipstream",0,(.16,.43),(".009 .028 .012",".038 .13 .042"),
     ("-1.7 .3 -1.13","1.78 2.34 1.35"),straw,per_metre=9,axis="Velocity",gravity="0 -8.6 0",alpha=.64)

# A hoof kicks loose soil on the climb but scrapes rust and salt off the bridge deck.
emit("Scuff","Loam","Vapour",0,(.39,.87),(".37 .21 .29",".73 .47 .63"),
     ("-1.51 .32 -1.35","1.83 1.47 1.27"),(".68 .38 .13",".76 .52 .33",".76 .64 .49"),
     burst=6,angle=175,alpha=.43,drag=1.44,curl=(2.41,2.17),grow=grow)
emit("Scuff","Grain","Slipstream",0,(.21,.62),(".012 .038 .02",".038 .11 .03"),
     ("-2.1 .61 -2.6","2.19 2.72 1.9"),straw,burst=11,axis="Velocity",gravity="0 -10.7 0",alpha=.74)
emit("Skid","Filing","Slipstream",0,(.13,.45),(".013 .073 .01",".041 .234 .02"),
     ("-3.2 .36 -3.6","3.1 1.89 2.73"),hot,burst=11,axis="Velocity",gravity="0 -9.8 0",drag=.81,
     grow=[(0,.69),(.15,1.09),(1,.13)])
emit("Skid","Salt","Vapour",0,(.21,.46),(".24 .18 .24",".63 .43 .49"),
     ("-1.6 .09 -1.69","1.67 .45 1.55"),(".57 .39 .23",".41 .39 .38",".26 .27 .33"),
     burst=4,angle=175,alpha=.17,drag=1.13,curl=(1.72,1.19),grow=grow)

# Metal contact, the delayed halo in the mist, then cooling fragments.
emit("Splice","Swarth","Slipstream",43,(.24,.94),(".011 .12 .02",".052 .42 .08"),
     ("-4.38 .41 -3.71","4.59 6.87 3.78"),hot,burst=64,gravity="0 -8.9 0",drag=.84,axis="Velocity",fade=.39)
emit("Splice","Dross","Spindrift",37,(.52,1.83),(".028 .031 .02",".124 .127 .1"),
     ("-2.4 .56 -2.54","2.52 4.72 2.67"),hot,burst=64,delay=.083,curl=(2.13,1.9),drag=1.37,gravity="0 -2.7 0")
emit("Splice","Flux","Vapour",15,(.51,1.34),(".61 .56 .54","1.37 1.21 1.7"),
     ("-.77 .48 -.91",".96 2.12 .81"),("2.22 .964 .38",".59 .48 .35",".38 .43 .47"),
     burst=6,angle=168,alpha=.32,delay=.041,grow=grow,curl=(.87,1.2))

# A pair of water jets strikes the wheel before the safety valve blows.
emit("Backwash","Deflect","Slipstream",274,(.28,.78),(".015 .086 .021",".046 .274 .039"),
     ("-3.17 .23 -2.57","3.24 3.35 2.66"),white,offset=("-.59 0 -.16",".59 .06 .16"),
     axis="Velocity",gravity="0 -13.9 0",drag=.51,duration=1.38,fade=.68,alpha=.91)
emit("Backwash","Mist","Vapour",31,(.35,.87),(".33 .34 .37",".93 .71 .86"),
     ("-.93 .13 -.56","1.24 1.83 .79"),white,angle=153,curl=(1.41,3.8),drag=1.24,
     grow=grow,alpha=.18,duration=1.4)
# Continuous stack pressure. Mature vapour keeps drifting after the rocker recoils.
steam=(".74 .96 1.18",".31 .53 .72",".169 .238 .45")
exhaust=("1.17 .57 .26",".39 .41 .57",".17 .21 .43")
emit("Charge","Boiler","Vapour",29,(.78,1.83),(".48 .51 .57","1.32 1.24 1.17"),
     ("-.44 2.41 -.58",".93 4.31 .37"),exhaust,angle=175,alpha=.41,drag=.78,curl=(.93,2.4),
     gravity="1.43 1.06 -.19",grow=[(0,.29),(.24,1.08),(1,3.07)],duration=1.31)
emit("Charge","Scale","Spindrift",26,(.41,1.33),(".019 .037 .02",".094 .153 .08"),
     ("-.91 1.71 -.87","1.21 5.67 .95"),hot,curl=(2.21,3.),drag=1.73,duration=1.16)
emit("Relief","Throat","Vapour",89,(.44,1.17),(".72 .82 .78","1.99 1.64 1.43"),
     ("-2.46 7.7 -1.99","2.79 12.41 2.34"),steam,burst=17,angle=144,alpha=.49,
     duration=.24,drag=1.37,curl=(1.46,5.2),grow=[(0,.27),(.26,1.05),(1,2.77)])
emit("Relief","Condensate","Slipstream",81,(.36,1.14),(".021 .117 .02",".081 .451 .04"),
     ("-6.97 2.58 -6.31","6.91 9.21 6.87"),white,burst=211,axis="Velocity",gravity="0 -14.56 0",drag=.56,alpha=.96)
emit("Relief","Skirt","Vapour",0,(.74,1.76),(".63 .49 .68","1.68 .79 1.64"),
     ("-7.96 .04 -7.87","7.86 1.13 7.94"),steam,burst=72,angle=129,delay=.029,
     curl=(1.93,1.63),alpha=.24,drag=1.56,grow=grow)
emit("Relief","Silt","Spindrift",26,(.53,1.61),(".04 .04 .04",".18 .18 .18"),
     ("-6.3 1.12 -5.64","6.3 5.7 5.45"),hot,burst=107,delay=.04,drag=1.21,gravity="0 -4.47 0",fade=.48)

# Two scales of entrained air with rising, light-catching plankton in their wake.
emit("Sounding","Pearls","Vesicle",72,(1.16,2.84),(".046 .042 .043",".185 .18 .153"),
     ("-1.56 .44 -1.43","1.52 2.15 1.38"),white,burst=54,drag=1.14,gravity="0 2.53 0",curl=(1.4,1.86),fade=.63,alpha=.79)
emit("Sounding","Effervescence","Vesicle",172,(.47,1.59),(".015 .017 .01",".081 .083 .082"),
     ("-2.57 -.47 -2.33","2.67 2.37 2.34"),white,burst=143,drag=1.41,gravity="0 2.1 0",curl=(2.65,3.7))
emit("Sounding","Algae","Spindrift",42,(.52,2.14),(".029 .032 .03",".123 .123 .12"),
     ("-2.38 -.97 -1.75","2.61 1.93 2.18"),sea_glow,burst=103,drag=1.39,curl=(2.3,2.72),delay=.091,fade=.44)

# A capillary filament follows a travelling lamp. A few gold beads fall free of it.
emit("Relay","Filament","NacreTrail",63,(.44,.44),(".084 .084 .084",".084 .084 .084"),
     ("0 -.18 0","0 -.09 0"),(".41 3.71 4.13",".11 1.83 2.32",".14 .48 .86"),
     fade=.43,alpha=.78,duration=1.2,grow=[(0,.7),(.25,1.),(1,.06)])
emit("Relay","Drops","Spindrift",0,(.21,.68),(".026 .026 .026",".092 .092 .092"),
     ("-.31 -.18 -.29",".34 .48 .29"),("6.81 3.54 .93","3.79 1.42 .26",".69 .41 .16"),
     per_metre=28,gravity="0 -3.21 0",curl=(2.1,1.06),drag=1.2,fade=.36,duration=1.32)

if __name__=='__main__':
    ROOT.mkdir(parents=True,exist_ok=True)
    for name, resource in effects.items():
        indent(resource)
        path=ROOT/(name+".effect")
        content=tostring(resource,encoding="utf-8",xml_declaration=True)+b"\n"
        if not path.exists() or path.read_bytes()!=content:
            path.write_bytes(content)
    print("CascadeParticle systems",len(effects),"emitters",sum(len(root) for root in effects.values()))
