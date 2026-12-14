-- A canopy surveyor. Needle-swept pinnae, a bifurcated weather vane and split trail shoes.
local K=require "_proc.Kit"
local M=require "_proc.Machining"
local V,Q=Vector3,Quaternion
local spec=require("Game.Species").Strider
local vane,sheet=M.vane,M.sheet
local fair,cowl,hub,jack=M.fair,M.cowl,M.hub,M.jack
local beam,box,pipe,cable=K.beam,K.box,K.pipe,K.cable
local sin,cos=math.sin,math.cos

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
    for i=-1,1 do
        local a=V(.026*i,0,0)
        local p=V(.061*i,-.449+i*.052,-.476)
        cable(b,"Carbon",{a,V(i*.082,.021,-.234),p,V(.141*i,-.714,-.417)},.038,12)
        cowl(b,i==0 and "Zest" or "Nacre",p,V(.141*i,-.78-i*.096,-.409),.071,.104,.58,-.23)
    end
end
local function coronet(b)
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
    fair(b,"Carbon",V(0,.043,.211),.457,.344,.769,Q(13,0,0),.22,-.147,.55,24)
    fair(b,"Jet",V(0,.067,.265),.477,.252,.549,Q(23,0,0),.267,-.171)
    fair(b,"Nacre",V(0,.161,.217),.491,.151,.725,Q(14,0,0),.248,-.418,.61,24)
    sheet(b,"Nacre",V(0,.165,.33),.236,.082,.581,Q(22,0,0),.46,-.027)
    vane(b,"Zest",V(0,.269,-.078),V(0,.069,.526),.093,.057,.577)
    vane(b,"Carbon",V(0,.285,-.019),V(0,.098,.479),.025,.041,.41)
    for j=0,3 do
        box(b,"Alloy",V(0,.12-j*.017,.471+j*.031),.094,.026,.014,.005,Q(23,0,0))
    end
    cowl(b,"Nacre",V(0,.006,.454),V(0,-.091,.719),.26,.178,.104,-.193)
    fair(b,"Alloy",V(0,-.107,.669),.308,.144,.183,Q(17,0,0),.251)
    cowl(b,"Chrome",V(0,-.142,.111),V(0,-.213,.623),.221,.078,.164,-.037)
    for s=-1,1,2 do
        hub(b,V(s*.236,.033,.003),s,.147,.108,true)
        local lens=V(s*.176,.035,.403)
        M.lens(b,lens,.088,Q(11,41*s,0))
        K.oval(b,"Oculus",V(.093*s,-.127,.746),.043,.019,.015,Q(12,0,0))
        cowl(b,"Nacre",V(s*.217,-.058,.108),V(s*.17,-.155,.485),.101,.11,.211,.09)
        local socket=V(s*.151,.17,0)
        local mid=V(s*.343,.546,-.144)
        cowl(b,"Alloy",socket,mid,.151,.159,.179,.035)
        cowl(b,"Zest",socket+V(s*.042,.057,.031),mid+V(s*.031,.027,.073),.104,.109,.188,.016)
        local horn=V(s*.579,.943,-.673)
        local hornb=V(s*.568,.821,.217)
        cowl(b,"Alloy",mid-V(s*.063,.113,-.077),horn,.094,.112,.647,-.211)
        vane(b,"Nacre",mid,hornb,.106,.125,.621)
        K.pipe(b,"Oculus",mid+V(.026*s,.07,-.014),mid+(horn-mid)*.762,.017,6,.009)
        cowl(b,"Chrome",mid+V(.071*s,.133,-.127),V(.52*s,.989,-.182),.079,.107,.653,.18)
        vane(b,"Alloy",V(s*.134,.255,-.074),mid+V(s*.052,.13,-.108),.101,.097,.619)
        vane(b,"Zest",mid+V(s*.019,.014,-.043),horn+V(s*.042,.099,-.184),.076,.102,.847)
        vane(b,"Nacre",mid+V(s*.017,.096,-.054),horn+V(s*.04,.146,-.248),.093,.109,.89)
        vane(b,"Chrome",mid+V(s*.131,.209,.157),hornb+V(s*.072,.118,.139),.058,.061,.87)
        vane(b,"Jet",V(s*.09,.226,.14),lens+V(.036*s,.08,.061),.078,.043,.36)
        vane(b,"Nacre",V(s*.221,.156,.071),lens+V(.052*s,.069,.063),.059,.037,.184)
        vane(b,"Nacre",V(.215*s,.013,.109),V(.135*s,-.071,.676),.096,.082,.322)
        for j=0,3 do
            local ear=V(s*.271,-.004+j*.021,.238)
            box(b,"Alloy",ear,.012,.01,.062,.002,Q(-12,-s*11,0))
        end
        K.joint(b,s<0 and "PinnaL" or "PinnaR")
        cowl(b,"Nacre",V.ZERO,V(s*.314,.093,-.362),.152,.096,.323,-.36)
        cowl(b,"Zest",V(0,.035,0),V(s*.319,.146,-.338),.084,.052,.51,-.15)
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
    coronet(b)
    for i,leg in ipairs(spec.legs) do gait(b,leg,i) end
    M.cells(b,spec.plates)
    return M.skin(b,"Strider")
end
