-- K-01 walks the dry dock. Two independently sprung exhaust banks flank a marine boiler.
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

local function flywheel(b)
    K.joint(b,"Skull")
    local f=V.FORWARD
    M.lens(b,f*.46,.418,Q.IDENTITY)
    ring(b,"Ember",f*.245,.792,.056,56,f)
    ring(b,"Alloy",f*.437,.936,.149,64,f)
    ring(b,"Zest",f*.561,.934,.038,64,f)
    ring(b,"Chrome",f*.416,1.078,.039,64,f)
    for i=0,4 do
        local rot=Q(i*72,f)
        local p=rot*V(.08,.845,.452)
        beam(b,"Zest",rot*V(-.13,.299,.415),p,.104,.143,.027)
        pipe(b,"Alloy",p,p+f*.17,.092,12)
        pipe(b,i==0 and "Ember" or "Chrome",p+f*.161,p+f*.21,.054,6)
    end
    ring(b,"Nacre",f*.512,.757,.096,36,f,211,112)
    for i=0,29 do
        local rot=Q(i*12,f)
        box(b,"Alloy",rot*V(0,1.098,.398),.109,.117,.18,.023,rot)
    end
    K.joint(b,"Hull")
    for s=-1,1,2 do
        local o=V(s*1.39,.014,1.527)
        box(b,"Alloy",o,.425,.481,.785,.079)
        M.lens(b,o+f*.403,.146,Q.IDENTITY,"Cerulean")
        K.cable(b,"Zest",{o,V(s*1.67,-.34,1.31),V(s*1.34,-.48,.123)},.069,20)
    end
end

local function boiler(b)
    K.joint(b,"Mantle")
    local p=V(0,.67,-.62)
    pipe(b,"Alloy",p-V.FORWARD*1.41,p+V.FORWARD*1.22,1.085,40)
    for _,z in ipairs({-1.36,-.97,.31,1.12}) do
        ring(b,"Zest",p+V.FORWARD*z,1.108,.066,48,V.FORWARD)
    end
    fair(b,"Nacre",V(0,1.57,-.64),1.72,.91,1.76,nil,0,0,.52,28,Color(.045,.38,.423))
    for i=-1,1 do
        box(b,"Jet",V(0,1.601+.151*i,.27),1.31,.124,.238,.041)
        box(b,"Ember",V(0,1.601+.151*i,.391),1.18,.032,.028,.008)
    end
    pipe(b,"Zest",V(0,1.91,-1),V(0,2.46,-1),.46,32,.43)
    K.oval(b,"Nacre",V(0,2.37,-1),.447,.34,.447,nil,M.vermilion,28)
    ring(b,"Chrome",V(0,2.39,-1),.452,.048)
    for s=-1,1,2 do
        K.joint(b,s==1 and "RuffR" or "RuffL")
        hub(b,V.ZERO,s,.403,.734,true)
        beam(b,"Alloy",V.ZERO,V(1.78*s,.22,0),.58,.87,.084)
        for i=0,1 do
            local top=spec.funnel(s,i)
            local r=i==0 and .446 or .274
            local h=top.y
            local base=top-V.UP*h
            local function at(y) return base+V.UP*y end
            pipe(b,"Carbon",base,at(h-.07),r,28,r*.81)
            fair(b,"Nacre",at(h*.42),r*2.2,h*.58,r*2.2,nil,0,0,.39,28,
                i==0 and Color(.99,.298,.039) or Color(.035,.251,.287))
            for k=1,5 do ring(b,"Alloy",at(.38+.102*k),r*1.125,.054,32) end
            for _,y in ipairs({h*.65,h-.32,h-.084}) do ring(b,"Zest",at(y),r*.94,.069,32) end
            ring(b,"Ember",at(h-.208),r*.831,.039,32)
            pipe(b,"Jet",at(h-.082),top,r*.776,28)
            for side=-1,1,2 do
                local shift=V(s*r*.646,0,r*.877*side)
                jack(b,base+shift,at(h*.737)+shift,.078)
                K.cable(b,"Zest",{V(0,.13,.21*side),base+shift+V(0,.413,.315*side),at(h*.67)+shift,at(h*.732)},.039,22)
            end
        end
        local y=spec.funnel(s,1).y
        for j=1,6 do box(b,"Chrome",V(s*1.984,.3+j*y*.093,-.09),.425,.083,.61,.031,Q(0,0,-s*14)) end
        jack(b,V(s*.24,.481,.31),V(s*1.87,.384,.364),.169)
        K.cable(b,"Hose",{V(s*.42,.21,0),V(s*1.57,-.246,0),V(s*2.21,.27,-.12),V(s*1.62,y*.89,-.12)},.106,26,10)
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
    flywheel(b)
    boiler(b)
    for i,leg in ipairs(spec.legs) do claw(b,i,leg) end
    M.cells(b,spec.plates)
    return M.skin(b,"Keeper")
end
