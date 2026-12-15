-- K-01 incubates the last viable seed. Twin whorls unfurl around the germination chamber.
local K=require "_proc.Kit"
local M=require "_proc.Machining"
local spec=require("Game.Species").Keeper
local V,Q=Vector3,Quaternion
local fair,cowl,vane,sheet=M.fair,M.cowl,M.vane,M.sheet
local jack,hub=M.jack,M.hub
local box,pipe,beam,ring=K.box,K.pipe,K.beam,K.ring
local sin,cos,pi=math.sin,math.cos,math.pi

local function engineBlock(b)
    K.joint(b,"Hull")
    local c=V(0,.042,-.164)
    fair(b,"Carbon",c,2.57,1.64,2.834,Q(-5,0,0),.102,-.042,.632,24)
    fair(b,"Alloy",c-V(0,.416,0),1.936,1.502,2.172,nil,.112,.11,.696,24)
    K.lathe(b,"Alloy",{{.4,-1.06},{.71,-1.028},{.74,-.942},{.835,-.919},{.923,-.779},{.77,-.681},{.93,-.59},
        {.861,-.282},{.61,-.143},{.621,.427},{.72,.762},{.73,.981},{.621,1.026}},c,32)
    ring(b,"Ember",c+V(0,-.939,0),.749,.045,36)
    ring(b,"Chrome",c+V(0,.762,0),.835,.096,36)
    for j=0,13 do
        local rot=Q(360*j/14,V.UP)
        local d=rot*V.FORWARD
        local p=c+d*.965-V(0,.635,0)
        sheet(b,j%3==0 and "Zest" or "Nacre",p,.374,.173,.869,rot*Q(56,0,0),.277,.036)
        box(b,"Alloy",p+rot*V(0,-.026,.146),.124,.294,.13,.036,rot*Q(-21,0,0))
    end
    for side=-1,1,2 do
        local s=side
        local point=V(s*1.054,0,-.383)
        for i=0,5 do
            local p=point+V(.12*s,.09,-.961+i*.367)
            local tip=p+V(.466*s,.624,-.432)
            cowl(b,"Alloy",p,tip,.381,.473,.172,-.113,21*s)
            vane(b,i%3==0 and "Zest" or "Nacre",p+V(s*.161,.044,0),tip+V(s*.311,.126,-.043),.272,.299,.53,24*s)
            pipe(b,"Ember",p+V(.073*s,-.129,-.013),p+V(.486*s,.224,-.243),.059,6,.047)
        end
        for i=1,3 do
            local y=.881+.119*i
            K.cable(b,i==2 and "Zest" or "Hose",{V(.328*s,y,-.823),V(1.61*s,y+.22,-.834),
                V(1.687*s,.771,-.271+i*.203),V(1.287*s,.288,.813)},.068,11,8)
        end
        jack(b,V(.327*s,.562,.173),V(1.327*s,1.047,.623),.21)
        local p=V(1.41*s,.812,.648)
        pipe(b,"Carbon",p-V(0,.812,0),p+V(0,.73,0),.592,16)
        for i=-1,1,2 do
            ring(b,i==1 and "Zest" or "Alloy",p+V(0,.676*i,0),.576,.116,20)
            pipe(b,"Chrome",p+V(.441*s,.357*i,.182),p+V(.673*s,.853*i,.341),.092,10)
        end
        cowl(b,"Nacre",p+V(s*.184,.286,.179),p+V(s*.136,.806,-.477),.865,.578,.093,-.089)
    end
    -- Roll cage around the three optical elements, kept clear of the battery sockets.
    pipe(b,"Carbon",V(0,0,.869),V(0,-.032,1.526),.849,32,.872)
    ring(b,"Chrome",V(0,0,1.431),.836,.085,34,V.FORWARD)
end

local function lens(b)
    K.joint(b,"Skull")
    M.lens(b,V(0,0,.196),.541,Q.IDENTITY)
    for i=0,13 do
        local a=360*i/14
        local rot=Q(a,V.FORWARD)
        local c=rot*V(0,.687,.229)
        sheet(b,i%3==1 and "Zest" or "Alloy",c,.294,.234,.481,rot*Q(-21,9,0),.088,.031)
        box(b,"Chrome",c+rot*V(0,-.038,.229),.171,.063,.123,.021,rot*Q(-21,9,0))
        if i%2==1 then box(b,"Oculus",c+rot*V(0,-.057,.324),.107,.054,.063,.019,rot) end
    end
    ring(b,"Alloy",V(0,0,.492),.245,.061,28,V.FORWARD)
    -- Automatic optical iris and three radial safety ribs.
    for j=0,2 do
        local rot=Q(120*j,V.FORWARD)
        box(b,"Carbon",rot*V(0,.244,.501),.041,.321,.069,.012,rot)
        box(b,"Zest",rot*V(0,.29,.538),.029,.103,.036,.01,rot)
    end
    ring(b,"Ember",V(0,0,.373),.776,.039,40,V.FORWARD,17,147)
    ring(b,"Ember",V(0,0,.373),.776,.039,40,V.FORWARD,197,147)
    -- Independent sensor stalks.
    for s=-1,1,2 do
        local o=V(s*.613,.614,.031)
        M.cowl(b,"Carbon",o,V(s*.817,.707,.191),.294,.372)
        M.lens(b,V(s*.731,.677,.213),.146,Q(6,9*s,0),"Cerulean")
        vane(b,"Nacre",V(s*.183,.862,-.12),V(s*.89,.934,.391),.277,.181,.47,s*12)
    end
end

-- Blind spiral of segmented thermal shields. Each side fans out when threatened.
local function crown(b)
    K.joint(b,"Mantle")
    local p=V(0,.468,-.227)
    fair(b,"Alloy",p,2.181,1.857,2.147,Q(11,0,0),.083,-.051)
    for j=0,2 do
        local point=p+V(0,.109+j*.121,-.672+j*.564)
        local radius=1.146-j*.052
        ring(b,"Carbon",point,radius,.228,38,V.FORWARD)
        ring(b,"Zest",point,radius+.137,.072,42,V.FORWARD)
        ring(b,"Ember",point+V(0,0,.14),radius+.109,.039,40,V.FORWARD)
    end
    -- Sunburst shutters surround the central incubator, under the two moving fans.
    for i=-4,4 do
        local q=Q(0,0,i*17)
        local socket=p+V(0,.342,.58)+q*V(0,1.245,0)
        fair(b,"Nacre",socket,.306,.411,.546,q*Q(21,0,0),-.216,-.047,.51,16,M.vermilion)
        box(b,"Zest",socket+q*V(0,.019,.265),.199,.263,.086,.036,q)
        box(b,"Ember",socket+q*V(0,.019,.311),.065,.167,.032,.014,q)
    end
    for s=-1,1,2 do
        local az=22*s
        local mast=V(s*.824,.878,-.396)
        hub(b,mast,s,.522,.724,true)
        for i=0,2 do
            local c=V((.428+i*.168)*s,.613,-.492-i*.279)
            local d=V((.501+i*.386)*s,1.912-i*.233,-.889-i*.336)
            vane(b,"Carbon",c,d,.421,.392,.462,az)
            vane(b,"Nacre",c+V(.154*s,.104,0),d+V(.097*s,.193,.04),.338,.298,.535,az)
            vane(b,"Zest",c+V(.077*s,.131,.096),d+V(.063*s,.201,.133),.112,.19,.39,az)
        end
        K.joint(b,s==1 and "RuffR" or "RuffL")
        hub(b,V.ZERO,s,.403,.734,true)
        for i=0,6 do
            local foot,tip,core=spec.petal(s,i)
            M.jack(b,foot,tip*.62,.106)
            M.valve(b,foot,tip,V(.317*s,.288,-.268),V.FORWARD,.499,"Nacre","Ember",
                i%3==2 and Color(.062,.22,.34) or M.vermilion)
            if i<6 then
                M.valve(b,foot+V(0,0,.19),core,V(.072*s,.238,.21),
                    V.FORWARD,.254,"Jet","Zest",i%2==1 and Color(1,.383,.038) or nil)
            end
        end
        K.joint(b,"Mantle")
    end
end

local function claw(b,i,leg)
    K.joint(b,"Hip"..i)
    local s=leg.s
    local q=leg.upper --[[@as Vector3]]
    local v=leg.lower --[[@as Vector3]]
    local r=Q(0,s*(90-39*leg.tier),0)
    local d=r*V.RIGHT --[[@as Vector3]]
    local up=V.UP
    hub(b,V.ZERO,s,.428,.623)
    cowl(b,"Carbon",V.ZERO,q,.654,.474,.166,-.079)
    for j=-1,1,2 do
        local a=d*(.237*j)
        jack(b,a-V(0,.169,0),q+a,.133)
        jack(b,a+V(0,.246,0),q*.884+a+V(0,.184,0),.088)
    end
    local axis=Q(V.FORWARD,q:Normalized())
    sheet(b,"Alloy",q*.512+up*.187,.752,.236,1.713,axis,.17,.037,.081)
    sheet(b,"Nacre",q*.53+up*.291,.729,.318,1.452,axis,.214,.087,.086)
    sheet(b,"Zest",q*.604+up*.461,.612,.111,.321,axis,.021,.023,.035)
    local joint=q*.75+up*.63
    K.cable(b,"Hose",{V.ZERO+up*.423,q*.25+up*.523,joint,q},.074,12)
    for j=1,4 do
        local p=q*(.226+j*.099)+d*.281
        pipe(b,"Chrome",p-up*.193,p+up*.073,.068,7)
    end
    K.joint(b,"Knee"..i)
    hub(b,V.ZERO,s,.448,.74,i<3)
    local rot=Q(V.FORWARD,v:Normalized())
    cowl(b,"Alloy",V.ZERO,v,.491,.469,.266,-.133)
    for j=-1,1,2 do
        local a=d*j*.277
        jack(b,a,v+a*.556,.097)
        local p=a+V(s*.139,-.228,0)
        cowl(b,"Carbon",p,v*.691+a*.821,.281,.22,.269,.107)
        pipe(b,"Cerulean",p,p+v*.279,.023,6)
    end
    local outside=V(s*.27,0,leg.tier*.146)
    local outer=outside:Normalized()
    local p0=outer*.52
    pipe(b,"Carbon",p0-outer*.31,p0,.382,16,.326)
    ring(b,"Chrome",p0,.321,.044,22,outer)
    pipe(b,"Jet",p0,p0+outer*.038,.281,16)
    ring(b,"Zest",p0+outer*.049,.206,.029,18,outer,21,232)
    pipe(b,"Chrome",p0+outer*.019,p0+outer*.068,.108,8)
    local visor=Q(V.FORWARD,outer)
    for f=0,3 do
        local motor=p0+visor*V(.246*cos(f*1.57),.246*sin(f*1.57),.042)
        pipe(b,"Chrome",motor,motor+outer*.037,.04,6)
    end
    cowl(b,"Carbon",outside+up*.164,v*.822+outside*.619,.487,.682,.236,-.18)
    cowl(b,"Nacre",outside*1.28+up*.16,v*.732+outside,.388,.642,.192,-.119)
    sheet(b,"Zest",v*.393+outside*1.63,.298,.283,.697,rot,.268,.076,.045)
    local j0=outside*1.736+v*.054
    local j1=v*.38+outside*1.72
    vane(b,"Alloy",j0,j1,.129,.149,.36)
    vane(b,"Cerulean",j0+outside*.321,j1+outside*.249,.039,.049,.329)
    vane(b,"Carbon",v*.54+outside*.92,v+outside*.416,.389,.377,.359)
    for j=0,4 do
        local t=.224+j*.041
        local g=v*t+outside*1.971
        local span=d*(.151-.009*j)
        beam(b,"Carbon",g-span,g+span,.041,.065,.012)
    end
    jack(b,v*.56-outside*.21,v*.937+outside*.142,.168)
    K.joint(b,"Hoof"..i)
    hub(b,V.ZERO,s,.236,.382)
    fair(b,"Alloy",V(0,-.126,0),.643,.244,.725,r,nil,nil,.441)
    for j=-1,1 do
        local p=r*V(.227*j,-.103,.076)
        local endP=r*V(.341*j,-.24,.661-.146*math.abs(j))
        vane(b,j==0 and "Zest" or "Nacre",p,endP,.201,.118,.551)
        pipe(b,"Carbon",endP,endP+r*V(.047*j,.028,.083),.042,7,.017)
    end
end

return function()
    local b=K.new()
    b:Bone("Hull",nil,spec.root)
    b:Bone("Skull","Hull",V(0,.013,1.358))
    b:Bone("Mantle","Hull",V(0,1.156,-.48))
    b:Bone("RuffR","Mantle",V(.778,.54,-.017))
    b:Bone("RuffL","Mantle",V(-.778,.54,-.017))
    for i,leg in ipairs(spec.legs) do
        b:Bone("Hip"..i,"Hull",leg.hip)
        b:Bone("Knee"..i,"Hip"..i,leg.upper)
        b:Bone("Hoof"..i,"Knee"..i,leg.lower)
    end
    M.joints(b,spec.plates)
    engineBlock(b)
    lens(b)
    crown(b)
    for i,leg in ipairs(spec.legs) do claw(b,i,leg) end
    M.cells(b,spec.plates)
    return M.skin(b,"Keeper")
end
