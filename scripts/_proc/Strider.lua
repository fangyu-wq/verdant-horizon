-- A coastal pilot. The two reefed sails fold aft at speed, the tail trims the turn.
local K=require "_proc.Kit"
local M=require "_proc.Machining"
local V,Q=Vector3,Quaternion
local spec=require("Game.Species").Strider
local vane,sheet=M.vane,M.sheet
local fair,cowl,hub,jack=M.fair,M.cowl,M.hub,M.jack
local beam,box,pipe,cable=K.beam,K.box,K.pipe,K.cable
local sin,cos,pi=math.sin,math.cos,math.pi

local function gait(b,leg,i)
    local s=leg.s
    local a=leg.upper --[[@as Vector3]]
    local v=leg.lower --[[@as Vector3]]
    local axis=V(s,0,0)
    local fore=leg.fore
    K.joint(b,"Hip"..i)
    hub(b,V.ZERO,s,.201,.273,true)
    cowl(b,"Carbon",V.ZERO,a,.253,.291,.19,-.074)
    local q1=V(.011*s,-.089,fore and -.187 or .224)
    jack(b,q1,a+V(0,0,.029),.081)
    local wire={-q1+V(-s*.036,-.078,0),V(s*.07,-.193,a.z*.551),a*.753,a}
    cable(b,"Hose",wire,.029,10,6)
    cowl(b,"Nacre",axis*.152+V(0,.04,0),a*.83+axis*.143,.12,.378,.315,-.127)
    cowl(b,"Zest",axis*.209+V(0,.037,-.08),a*.716+axis*.205+V(0,0,-.062),.061,.121,.368,-.139)
    sheet(b,"Nacre",a*.39+axis*.191+V(0,0,.072),.28,.074,.466,Q(fore and 74 or 118,0,-s*90),.25,.029)
    for j=-1,1,2 do
        local p=a*.244+axis*.234+V(0,.011*j,.126*j)
        pipe(b,"Alloy",p-axis*.013,p+axis*.014,.023,8)
    end
    -- Upper fairing vents.
    for j=0,3 do
        local t=.111+j*.097
        local p=a*t+V(s*.216,0,.064)
        box(b,"Alloy",p,.024,.023,.129,.007,Q(fore and -25 or 8,0,0))
    end
    K.joint(b,"Knee"..i)
    hub(b,V.ZERO,s,.134,.226)
    jack(b,V.ZERO,v,.088)
    pipe(b,"Alloy",V(.048*s,0,.067),v+V(.042*s,0,.052),.028,8,.019)
    cowl(b,"Carbon",v*.072+axis*.083,v*.776+axis*.071,.087,.179,.17,-.053)
    cowl(b,"Nacre",v*.096+axis*.103+V(0,0,.02),v*.556+axis*.093+V(0,0,.021),.079,.181,.31,-.124)
    vane(b,"Alloy",v*.21+axis*.118+V(0,0,.064),v*.82+axis*.119+V(0,0,.05),.038,.041,.51)
    for j=1,4 do
        local p=v*(.61+j*.055)
        pipe(b,"Carbon",p,p+v*.024,.068,8)
    end
    K.joint(b,"Hoof"..i)
    hub(b,V.ZERO,s,.088,.155)
    local bottom=fore and -.202 or -.205
    fair(b,"Carbon",V(0,-.068,.033),.205,.195,.31,Q(16,0,0),.04)
    for k=-1,1,2 do
        local pos=V(k*.073,bottom+.058,.073)
        box(b,"Hose",pos,.125,.108,.29,.036,Q(0,k*7,0))
        fair(b,"Alloy",pos+V(0,.06,.025),.134,.128,.274,Q(8,k*7,0),-.082)
        box(b,"Zest",pos+V(0,.058,.144),.114,.054,.048,.018,Q(21,k*7,0))
    end
end

-- The mounted sash can settle vertically between the thighs under braking.
-- Keep the pelvis on the original crown, and roll the front of the foam
-- down 40 mm. The bottom, seat socket, controls and footrests stay fixed.
local function saddlePad(b)
    local pad=SphereGeometry(1,40,20)
    local function rounded(a)
        if math.abs(a)<.00001 then return 0. end
        return a<0 and -((-a)^.616) or a^.616
    end
    pad:Deform(function(x,y,z)
        x,y,z=rounded(x),rounded(y),rounded(z)
        local along=.3625*z
        local t=math.max(0.,math.min(1.,(along-.040)/.146))
        local rise=.166*(.5*y*(1.-.0336*z)+.067*z*z)
        local roll=.040*t*t*(3.-2.*t)*(.5+.5*y)
        return .134*x*(1.-.24*z),rise-roll,along
    end)
    pad:ComputeVertexNormals()
    K.add(b,"Hose",pad,V(0,.3905,-.144))
end

local function trunk(b)
    K.joint(b,"Hull")
    fair(b,"Carbon",V(0,-.058,.012),.674,.591,1.816,Q(-2,0,0),-.03,.038,.69,24)
    fair(b,"Alloy",V(0,.002,-.773),.722,.666,.687,Q(-4,0,0),-.193,.058)
    fair(b,"Carbon",V(0,.071,.636),.813,.734,.774,Q(-6,0,0),-.13,.076)
    cowl(b,"Nacre",V(0,-.289,.193),V(0,-.167,1.083),.424,.236,-.31,-.187)
    for j=0,2 do
        local p=V(0,.157-j*.146,1.031+.026*j)
        for s=-1,1,2 do
            local q=Q(-11,s*27,s*24)
            local center=p+V(s*(.207-.034*j),0,-.04)
            fair(b,"Nacre",center,.483-.079*j,.147,.179,q,.18,-.08,.549,16,j==1 and M.vermilion or nil)
            K.oval(b,"Zest",center+q*V(s*(.148-.026*j),0,.079),.027,.027,.019,q,nil,10)
        end
    end
    vane(b,"Zest",V(0,.213,1.134),V(0,-.292,1.206),.09,.068,.69)
    for j=0,7 do
        local z=-.531+j*.142
        local r=.254+.024*cos(j*.853)
        K.ring(b,j%3==0 and "Zest" or "Alloy",V(0,-.078,z),r,.046,20,V.FORWARD,146,228)
    end
    for s=-1,1,2 do
        local mid=V(s*.339,.081,0)
        cable(b,"Alloy",{mid+V(0,0,-.819),mid+V(0,-.162,-.324),mid+V(0,-.135,.324),mid+V(0,0,.742)},.052,12,8)
        cable(b,"Zest",{mid+V(0,0,-.573),mid+V(0,-.196,-.324),mid+V(0,-.178,.286),mid+V(0,0,.561)},.022,12)
        for j=0,2 do
            -- Tuck the front scale under the boot cuff at full gallop.
            local p=V(s*(j==2 and .269 or .321),j==2 and .128 or .164,-.448+j*.201)
            fair(b,"Nacre",p,.139,.268,.234,Q(-33,0,-s*16),.15,-.15,.529,16)
            box(b,"Chrome",p+V(s*.073,0,.016),.018,.042,.063,.007,Q(-33,0,-s*16))
        end
        cowl(b,"Nacre",V(.232*s,.252,-.411),V(.198*s,.173,-1.086),.332,.217,.166,-.377)
        cowl(b,"Zest",V(s*.363,.165,-.334),V(s*.359,.179,-.913),.086,.106,.187,-.371)
        cowl(b,"Nacre",V(s*.257,.218,.201),V(s*.343,.252,.956),.296,.261,.229,-.28)
        cowl(b,"Jet",V(s*.218,.328,.22),V(s*.278,.369,.811),.118,.071,.077,-.28)
        box(b,"Cerulean",V(s*.41,.178,.646),.072,.049,.448,.018,Q(-4,0,0))
        sheet(b,"Nacre",V(.371*s,.328,.556),.195,.126,.617,Q(1,s*11,-s*26),-.131,.012,.026)
        sheet(b,"Alloy",V(.465*s,.32,.494),.073,.032,.388,Q(1,s*11,-s*26),-.136,.011,.009)
        sheet(b,"Zest",V(.481*s,.313,.537),.054,.034,.269,Q(1,s*11,-s*26),-.188,.011,.007)
        for j=1,5 do
            local p=V(s*(.27+.014*j),.378,.25+.066*j)
            box(b,"Carbon",p,.104,.046,.028,.008,Q(-11,21*s,-s*24))
        end
        local flank=V(s*.299,-.098,.568)
        jack(b,flank+V(-.024*s,.221,.32),flank+V(-.068*s,-.176,-.481),.061)
        local scar=V(.37*s,.22,-.082)
        for j=1,2 do cable(b,j==1 and "Hose" or "Chrome",{scar+V(.065*s,0,-.34),scar+V(.016*s,-.136*j,0),scar+V(.072*s,.009,.239)},.019,8,5) end
        -- Suspended step with an outboard heel stop. The plate and the hand
        -- controls are rigid hull attachments, shared by travel and cinematics.
        local step=V(.559*s,-.1205,.037)
        beam(b,"Carbon",step+V(0,-.029,0),V(s*.315,-.073,.062),.072,.103,.018)
        box(b,"Alloy",step,.205,.077,.303,.016)
        box(b,"Zest",step+V(s*.103,.022,0),.024,.065,.214,.012)
        box(b,"Hose",step+V(0,-.017,-.148),.178,.067,.033,.012)
        for j=-2,2 do
            box(b,"Hose",step+V(.004*s,.034,j*.047),.159,.009,.019,.003)
        end
        -- Cant the grips through the line between the four knuckles and palm.
        local axis=V(.061*s,.75,.658):Normalized()
        local at=V(.215*s,.808,.448)
        local stem=at-axis*.089
        local base=V(.252*s,.362,.324)
        local tip=at+axis*.079
        pipe(b,"Alloy",base,stem,.032,12,.021)
        pipe(b,"Chrome",base,base+(stem-base)*.296,.041,12,.034)
        pipe(b,"Zest",stem-axis*.007,stem+axis*.021,.026,14)
        pipe(b,"Hose",stem+axis*.017,tip,.0146,14)
        pipe(b,"Alloy",tip-axis*.019,tip+axis*.009,.0215,14)
        pipe(b,"Cerulean",tip+axis*.003,tip+axis*.011,.019,14)
        local guide=V(.30*s,.429,.521)
        cable(b,"Carbon",{base,guide,stem+V(s*.028,-.075,.075),stem},.009,10,6)
    end
    -- A narrow pommel clears the abducted thighs. Keep the existing rear bolster.
    fair(b,"Alloy",V(0,.295,-.132),.432,.151,.869,nil,.15,.64)
    saddlePad(b)
    box(b,"Nacre",V(0,.494,-.518),.513,.211,.12,.036,Q(-26,0,0))
    box(b,"Cerulean",V(0,.485,-.584),.333,.042,.033,.009,Q(-26,0,0))
    K.joint(b,"Tail")
    hub(b,V.ZERO,1,.125,.214,true)
    -- Twin rudders share the steering stock. Leave the slot between them open.
    local stock=V(0,-.23,-.33)
    pipe(b,"Chrome",V.ZERO,stock,.084,16)
    pipe(b,"Alloy",stock-V.RIGHT*.31,stock+V.RIGHT*.31,.068,16)
    for s=-1,1,2 do
        local p=stock+V(s*.19,0,0)
        hub(b,p,s,.094,.083,true)
        local function fin(u,v)
            return p+V(s*(.065*v+u*(.185-.049*v)),-.605*v,-.06-.398*v-.143*u)
        end
        local skin=V(0,.017,.041)
        K.plate(b,"Jet",fin(-.63,0),fin(1,0),fin(1,1),fin(-.63,1),skin)
        K.plate(b,"Nacre",fin(-.51,.09)-skin,fin(.92,.09)-skin,fin(.92,.72)-skin,fin(-.51,.72)-skin,skin,M.vermilion)
        K.plate(b,"Nacre",fin(-.51,.74)-skin,fin(.92,.74)-skin,fin(.92,.86)-skin,fin(-.51,.86)-skin,skin)
        pipe(b,"Zest",fin(-.63,0),fin(-.63,1),.024,12)
        pipe(b,"Cerulean",fin(-.62,.89)-skin,fin(.99,.89)-skin,.012,10)
    end
end
local function sails(b)
    K.joint(b,"Neck")
    local head=V(0,.631,.49)
    cowl(b,"Alloy",V.ZERO,head,.373,.416,.209,.097)
    for s=-1,1,2 do
        local d=V(.142*s,0,0)
        jack(b,d+V(0,.046,.226),head+d+V(0,-.071,.1),.063)
        local points={d,d+V(0,.42,.139),d+head+V(0,.021,-.059)}
        cable(b,"Carbon",points,.071)
        cowl(b,"Nacre",d+V(0,.017,.129),d+head+V(0,-.146,.013),.159,.289,.215,-.158)
        cowl(b,"Zest",d*1.49+V(0,.037,.083),d*1.45+head+V(0,-.11,-.011),.066,.166,.228,-.222)
        for j=0,3 do
            local p=V(s*.093,j*.141+.137,j*.104-.043)
            cowl(b,"Carbon",p,p+V(.013*s,.207-j*.023,-.212),.134,.183,.471,-.232)
            cowl(b,"Nacre",p+V(0,.086,-.016),p+V(.011*s,.189-j*.021,-.273),.085,.069,.379,.166)
        end
    end
    for j=1,3 do
        local t=j*.257
        sheet(b,j==2 and "Zest" or "Nacre",head*t+V(0,-.167,.187),.31-.021*j,.068,.242,Q(55,0,0),.081,.014)
    end
    K.joint(b,"Skull")
    fair(b,"Jet",V(0,.066,.143),.571,.446,.654,Q(9,0,0),.13,-.094,.86,36)
    fair(b,"Nacre",V(0,.211,.146),.562,.233,.692,Q(8,0,0),.166,-.46,.85,32)
    -- A single iris floats inside an orrery. The keel curves past the iris,
    -- leaving an open throat rather than a mammal's nose and teeth.
    local iris=V(0,.052,.45)
    M.lens(b,iris,.14,Q.IDENTITY)
    K.ring(b,"Zest",iris,.203,.021,48,V.FORWARD)
    for j=0,11 do
        local rot=Q(30*j,V.FORWARD)
        local p=iris+rot*V(0,.195,.021)
        K.oval(b,j%3==0 and "Cerulean" or "Chrome",p,.009,j%3==0 and .032 or .013,.012,rot)
    end
    M.valve(b,V(0,.265,-.09),V(0,.266,.518),V(0,.092,0),V.UP,.11,"Jet","Zest")
    for s=-1,1,2 do
        hub(b,V(s*.236,.033,.003),s,.147,.108,true)
        M.valve(b,V(.194*s,.091,.033),V(.03*s,-.263,.784),V(.102*s,-.087,.015),
            V(s,.31,.51),.122,"Nacre","Zest")
        cable(b,"Zest",{V(.232*s,.064,.074),V(.261*s,.158,.313),V(.137*s,.213,.478)},.014,16)
        K.joint(b,s<0 and "PinnaL" or "PinnaR")
        local pin=V(.163*s,.056,.02)
        pipe(b,"Alloy",V.ZERO,pin,.096,18,.073)
        -- The raked spars carry a cambered, reefed sail with a split trailing edge.
        local function cloth(u,v)
            return pin+V(s*(.13+.66*v+u*(1.14-.956*v)),.042+1.438*v+.227*u,
                -.35*v-.24*u+.219*sin(u*pi)*(1-v))
        end
        local mast=cloth(0,1.13)
        pipe(b,"Carbon",pin,mast,.051,14,.018)
        pipe(b,"Zest",pin,cloth(1.07,0),.032,12,.019)
        cable(b,"Hose",{pin,cloth(.36,-.046),cloth(1.07,0),mast},.009,30)
        for i=0,6 do
            local y=i/7
            local edge=(i+.966)/7
            local tint=i==4 and Color(1.,1.,.98) or Color(1,.066+.013*i,.022)
            for j=0,4 do
                local a,bay=j/5,(j+1)/5
                K.plate(b,"Nacre",cloth(a,y),cloth(bay,y),cloth(bay,edge),cloth(a,edge),V(0,0,.014),tint)
            end
            pipe(b,"Zest",cloth(-.021,y),cloth(.054,y),.022,8)
            cable(b,i==4 and "Zest" or "Alloy",{cloth(0,y),cloth(.5,y),cloth(1.04,y)},.014,10)
            pipe(b,"Zest",cloth(1,y),cloth(1,edge),.018,10)
            K.oval(b,"Chrome",cloth(.94,y),.027,.027,.024,nil,nil,10)
        end
        K.oval(b,"Cerulean",mast,.029,.051,.029)
        M.jack(b,pin+V(0,0,-.08),cloth(.76,0),.042)
        M.lens(b,pin+V(0,0,.068),.071,Q(0,18*s,0),"Zest")
        K.joint(b,"Skull")
    end
end

return function()
    local b=K.new()
    b:Bone("Hull",nil,spec.root)
    b:Bone("Neck","Hull",V(0,.165,.682))
    b:Bone("Skull","Neck",V(0,.631,.49))
    b:Bone("PinnaL","Skull",V(-.184,.099,-.013))
    b:Bone("PinnaR","Skull",V(.184,.099,-.013))
    b:Bone("Tail","Hull",V(0,.24,-.947))
    b:Bone("Saddle","Hull",spec.seat)
    for i,leg in ipairs(spec.legs) do
        b:Bone("Hip"..i,"Hull",leg.hip)
        b:Bone("Knee"..i,"Hip"..i,leg.upper)
        b:Bone("Hoof"..i,"Knee"..i,leg.lower)
    end
    M.joints(b,spec.plates)
    trunk(b)
    sails(b)
    for i,leg in ipairs(spec.legs) do gait(b,leg,i) end
    M.cells(b,spec.plates)
    return M.skin(b,"Strider")
end
