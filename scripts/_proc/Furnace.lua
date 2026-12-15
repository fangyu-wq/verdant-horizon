-- A continuous caster in the north bay of the circular lift hall.
local K=require "_proc.Kit"
local V,Q=Vector3,Quaternion
local pi,cos,sin=math.pi,math.cos,math.sin
local box,beam,pipe,ring=K.box,K.beam,K.pipe,K.ring
local U,F,X=V.UP,V.FORWARD,V.RIGHT
local axis=V(0,0,20.7)

---@return Vector3,Vector3,Quaternion
local function radial(degrees)
    local yaw=Q(degrees,V.UP)
    return yaw*V.FORWARD,yaw*V.RIGHT,yaw
end

---@type table<string,table<string,string>>
local finishes={
    Armature={TideSteel="PressSteel",TideBronze="PressBronze",TideAmber="PressAmber",
        TideEnamel="PressEnamel",Gunmetal="PressIron",Chrome="PressChrome"},
    Rotor1={TideSteel="DieSteel",TideBronze="DieBronze",TideAmber="DieAmber"},
    Rotor2={TideSteel="FeedSteel",TideBronze="FeedBronze",TideAmber="FeedAmber"},
}
local function assembly(root,b,name,p)
    return K.limits(K.place(root,b,name,p,nil,finishes[name]),116,90)
end

local function dial(root)
    local b=K.new()
    local reset=K.stream(3349)
    -- The floor stays almost flush, including the movable lift.
    for k,r in ipairs({3.1,3.47,6.66,11.53,16.08,20.07,23.1}) do
        ring(b,k%2==0 and "Copper" or "Steel",V(0,-.09,0),r,.153,96)
        if k==1 or k==4 or k==6 then ring(b,"Ember",V(0,.014,0),r+.176,.022,96) end
    end
    for i=0,47 do
        local d,t,q=radial(i*7.5)
        for j=0,2 do
            local u,v=({6.82,11.82,16.23})[j+1],({11.37,15.94,19.94})[j+1]
            local inner=V(0,reset(.011,.032),0)
            local su,sv=u*.0652-.013,v*.0652-.01
            K.plate(b,((i+j)%11==2 and "Gunmetal" or "Obsidian"),
                d*u-t*su+inner,d*v-t*sv+inner,d*v+t*sv+inner,d*u+t*su+inner,V(0,.2,0))
        end
        box(b,"Steel",d*14,.058,.082,12.69,.014,q)
        box(b,"Copper",d*5.1,.062,.12,2.29,.02,q)
        if i%4==0 then
            box(b,"Ember",d*8.22+V(0,.058,0),.09,.034,2.55,.015,q)
            box(b,"Copper",d*12.8+V(0,.04,0),.37,.06,.87,.017,q)
            box(b,"Gold",d*12.8+V(0,.073,0),.13,.017,.45,.005,q)
            for s=-1,1,2 do
                box(b,"Steel",d*17.99+t*.2*s+V(0,.025,0),.31,.115,2.75,.034,q)
            end
            box(b,"Plasma",d*17.99+V(0,.045,0),.087,.055,2.4,.012,q)
        end
        box(b,"Grate",d*21.47,.87,.084,2.37,.03,q)
        box(b,"Steel",d*21.47+t*.6,.14,.118,2.58,.02,q)
    end
    assembly(root,b,"Dial")
    local c=K.new()
    pipe(c,"Gunmetal",V(0,-.64,0),V(0,.065,0),3.03,48)
    pipe(c,"Obsidian",V(0,.048,0),V(0,.115,0),2.46,36)
    ring(c,"Beam",V(0,.086,0),2.65,.041,48)
    for i=0,5 do
        local d,t=radial(i*60)
        beam(c,"Copper",V(0,.124,0)+d*.66-t*.3,V(0,.124,0)+d*1.92,.1,.046,.012)
        beam(c,"Copper",V(0,.124,0)+d*.66+t*.3,V(0,.124,0)+d*1.92,.1,.046,.012)
    end
    for i=0,23 do
        local d,t,q=radial(i*15)
        box(c,"Copper",d*2.33+V.UP*.091,.021,.133,.33,.007,q)
        if i%2==0 then
            box(c,"Amber",d*2.33+V.UP*.162,.029,.021,.247,.005,q)
            K.ring(c,"Steel",d*2.838+V.UP*.051,.118,.021,10)
        end
    end
    ring(c,"Copper",V(0,.107,0),2.045,.031,64)
    local lift=assembly(root,c,"Lift")
    for s=-1,1,2 do
        local rim=lift:CreateChild("Skywell"..s)
        rim.position=V(1.94*s,1.42,-1.47)
        local fill=rim:CreateComponent("Light")
        fill.color=s==1 and Color(.093,.86,1) or Color(1,.472,.18)
        fill.range=5.86
        fill.brightness=0.
        fill.sourceRadius=.63
        fill.specularIntensity=.317
        fill.volumetricFogIntensity=1.74
    end
end

-- Roll a tapered blank around the mould. Preserve the return faces on the edges
-- rather than using a second, slightly larger cylinder for the casing.
local function shell(b,mat,y0,y1,r0,r1,angle,span,depth,twist)
    local g=BoxGeometry(2,1,depth,8,6,1)
    g:Deform(function(x,y,z)
        local u=y+.5
        local a=math.rad(angle+(twist or 0)*u+span*.5*x*(1-.13*math.abs(2*y)^6))
        local r=r0+(r1-r0)*u+z+depth*.35*sin(pi*u)
        return r*sin(a),y0+(y1-y0)*u,r*cos(a)
    end)
    g:ComputeVertexNormals()
    K.add(b,mat,g,V.ZERO)
end

-- Catwalks turn in 15-degree sections. At the entrance the transfer line
-- crosses above the tunnel lintel, leaving the entire floor open.
local function gallery(b,h,r)
    for i=0,23 do
        local d,t,q=radial(i*15)
        local p=d*r+U*h
        local w=r*math.tan(pi/24)
        local a=p-t*w
        local z=p+t*w
        K.plate(b,"Gunmetal",a,z,z+d*2.5+t*.33,a+d*2.5-t*.33,U*.41)
        beam(b,"TideBronze",a-U*.13,z-U*.13,.21,.31)
        for j=0,1 do
            local post=a+t*(w*j)
            pipe(b,"Steel",post-U*.24,post+U*1.01,.058,6)
        end
        for _,y in ipairs({.48,1.01}) do pipe(b,"TideAmber",a+U*y,z+U*y,.043,6) end
        if i%2==0 then
            if i~=12 then beam(b,"TideSteel",p-U*.38,p+d*4.6-U*3.81,.45,.43) end
            box(b,"Gunmetal",p-U*.56,2.37,.47,.47,.05,q)
            box(b,"Gold",p-U*.6-d*.24,1.84,.103,.075,.018,q)
        end
    end
end

local function hall(root)
    local b=K.new()
    gallery(b,6.16,23.6)
    gallery(b,17.74,22.14)
    for i=0,11 do
        local d,t,q=radial(i*30)
        local h=d*22+U*23
        local top=d*11+U*34
        beam(b,"Gunmetal",h,top,2.8,1.68,.17)
        pipe(b,"TideBronze",h-d*.87,top-d*.87,.44,12)
        for s=-1,1,2 do
            local offset=t*s*1.53
            beam(b,"TideSteel",h+offset,top+offset,.37,2.06,.08)
            local nextBay=radial(i*30+15*s)
            K.cable(b,"Rubber",{h+offset,nextBay*19+U*(18+i%4),nextBay*14+U*31,top+offset},.14,16)
        end
        if i~=0 and i~=6 then
            b:Push(d*26.73,q)
            -- Pressure vessels below the overhead feed, with a cutaway bank of hot tubes.
            K.lathe(b,"Obsidian",{{2.93,0},{2.96,.67},{2.19,1.7},{2.09,11.4},{2.52,12.7},
                {2.52,15.1},{1.89,16.23},{1.6,16.47},{1.6,21.9},{.91,23.55},{.91,29}},V.ZERO,24)
            for _,y in ipairs({1.43,4.87,7.57,11.4,15.09,20.3}) do
                ring(b,"TideBronze",U*y,y>16 and 1.62 or y>12 and 2.52 or 2.16,.16,24)
            end
            for k=-3,3 do
                local v=radial(180+k*16)
                pipe(b,k%2==0 and "TideBronze" or "Ember",v*2.19+U*7.6,v*2.19+U*11.42,.21,8)
            end
            shell(b,i%3==0 and "TideAmber" or "TideSteel",1.59,4.71,2.38,2.31,180,136,.26)
            for j=-1,1 do
                shell(b,j==0 and "TideSteel" or "TideBronze",12.56,15.28,2.69,2.68,180+42*j,38,.22,-7)
            end
            for j=0,3 do
                ring(b,"TideBronze",U*(11.74+j*.216),2.36,.086,24)
            end
            -- Inspection door below the sight tubes.
            pipe(b,"Gunmetal",V(0,3,-2.26),V(0,3,-2.64),1.09,24,.977)
            ring(b,"TideBronze",V(0,3,-2.648),.78,.102,24,F)
            for j=-2,2 do box(b,"TideSteel",V(0,3+j*.222,-2.71),1.25-.09*j*j,.117,.17,.013) end
            for j=0,10 do
                local y=6.29+j*.383
                pipe(b,"TideSteel",V(2.66,y,-2.91),V(3.46,y,-2.91),.037,6)
            end
            for _,x in ipairs({2.66,3.46}) do
                pipe(b,"TideAmber",V(x,6,-2.91),V(x,10.23,-2.91),.064,7)
                pipe(b,"Steel",V(x,10.18,-2.91),V(x,10.18,-.35),.077,7)
            end
            for s=-1,1,2 do
                local a=V(s*3.91,0,-.48)
                pipe(b,"TideSteel",a,a+U*22,.68,12)
                K.cable(b,"TideBronze",{a+U*21,a+U*23,V(s*3,24,-1.6),V(s*1.1,24,-4),V(0,24.7,-5.66)},.51,12,8)
                for j=0,3 do pipe(b,"Gunmetal",a+U*(j*5+.12),a+U*(j*5+.56),.878,12) end
            end
            b:Pop()
        end
        local rib=radial(i*30+15)
        local base=rib*24.74
        beam(b,"Gunmetal",base,rib*23.5+U*21,1.74,2.71,.18)
        beam(b,"TideSteel",base+U*1.09,rib*21.38+U*19.4,1.02,1.27,.11)
        beam(b,"TideBronze",rib*21.38+U*19.4,top,.46,.61)
        pipe(b,"TideBronze",base,base+U*21.1,.85,12)
    end
    for i,r in ipairs({20,16.5,11}) do
        local p=U*(21.8+i*4.1)
        ring(b,"Steel",p,r,.87,80)
        ring(b,i==3 and "Beam" or "TideBronze",p-U*.79,r-.28,.15,80)
    end
    assembly(root,b,"Tuyeres")
end

-- A machined trunnion with a recessed lock and separate through bolts. The
-- same assembly is used at the press and at the two hand controls.
local function bearing(b,p,r)
    pipe(b,"Gunmetal",p+F*(r*.91),p,r,32,r*.93)
    ring(b,"TideBronze",p,r*.82,r*.087,32,F)
    pipe(b,"TideSteel",p,p-F*(r*.14),r*.606,24,r*.52)
    pipe(b,"TideAmber",p-F*(r*.14),p-F*(r*.21),r*.421,16)
    pipe(b,"Gunmetal",p-F*(r*.211),p-F*(r*.24),r*.29,6)
    ring(b,"Chrome",p-F*(r*.241),r*.19,r*.019,20,F)
    pipe(b,"TideSteel",p-F*(r*.238),p-F*(r*.271),r*.137,8)
    for i=0,7 do
        local a=Q(45*i,F)*X
        local head=p+a*(r*.704)
        pipe(b,"Chrome",head,head-F*(r*.08),r*.058,6)
    end
end

---@param a Vector3
---@param z Vector3
local function ram(b,a,z,r)
    local v=z-a
    pipe(b,"Chrome",a,z,r*.67,18)
    pipe(b,"TideSteel",a,a+v*.596,r,20)
    pipe(b,"TideAmber",a+v*.18,a+v*.416,r*1.04,20)
    for _,u in ipairs({.09,.445,.563,.871}) do
        pipe(b,"Gunmetal",a+v*u,a+v*(u+.043),r*1.17,20)
        pipe(b,"TideBronze",a+v*u,a+v*(u+.013),r*1.22,20)
    end
    for _,u in ipairs({.206,.231,.396}) do pipe(b,"TideEnamel",a+v*u,a+v*(u+.009),r*1.053,20) end
    local tangent=v:Normalized():CrossProduct(F)
    for s=-1,1,2 do
        local off=(tangent*(s*.94)-F*.584)*r
        pipe(b,"TideBronze",a+v*.114+off,a+v*.59+off,r*.078,8)
        pipe(b,"Chrome",a+v*.46+off,a+v*.58+off,r*.116,8)
    end
end

-- Split the return at the shoulder and catch it in the cup over the side channel.
local function spillway(b,s)
    local cup=V(s*4.96,4.26,.72)
    local spout=cup+V(-.48*s,10.18,0)
    pipe(b,"TideSteel",spout,spout+U*2.66,.59,16,1.032)
    pipe(b,"TideBronze",spout,spout+U*.21,.696,20)
    ring(b,"Gunmetal",spout+U*.54,.728,.13,20)
    for j=-3,3 do
        local off=V(.109*j*s,0,.097*j)
        K.cable(b,"Pour",{spout+off,spout+off*.89+V(.23*s,-1.41,.014*j),
            cup+off*.67+V(-.095*s,5.6,.028*j),cup+off*.91+V(.043*s,1.14,.066*j)},.165-.037*math.abs(j),33,8)
    end
    K.lathe(b,"TideSteel",{{.31,-.34},{.76,.18},{1.18,1.11},{1.22,1.42},{.96,1.42},{.92,.97},{.07,.81}},cup,24)
    ring(b,"TideBronze",cup+U*1.22,1.21,.129,24)
    pipe(b,"Flux",cup+U*1.13,cup+U*1.395,.97,24)
    for j=0,7 do
        local d=radial(45*j)
        pipe(b,"Gunmetal",cup+d*.65,cup+d*1.21+U*1.22,.111,8)
    end
end

local function outriggers(b,s)
    local heel=V(10.46*s,1.68,-2.1)
    local elbow=V(7.92*s,10.85,-1.55)
    local head=V(4.81*s,16.92,-1.1)
    -- A braced knee takes the load behind each pair of dampers.
    K.lathe(b,"Obsidian",{{.1,-1.8},{3.01,-1.8},{3.01,-.71},{2.51,-.1},{2.04,.33},{.05,.33}},heel,12)
    ring(b,"TideBronze",heel-U*.67,2.98,.135,24)
    K.strut(b,"Gunmetal",heel+F,elbow+F,3.54,3.65,.38)
    K.strut(b,"TideSteel",elbow+F,head+F,2.77,3.49,.32)
    ram(b,heel-F*.92,elbow-F*1.29,.854)
    ram(b,elbow-F*1.29,head-F*1.27,.682)
    local clevis=V(6.64*s,8.24,-1.87)
    K.strut(b,"TideSteel",clevis,elbow-F*.38,1.24,1.39,.144)
    bearing(b,elbow-F*2.24,1.78)
    bearing(b,head-F*2.16,1.37)
    bearing(b,heel-F*1.75,1.47)
    local spur=V(s*4.31,3.31,-.7)
    K.strut(b,"Gunmetal",heel,spur,1.62,1.98,.17)
    ram(b,spur,clevis,.58)
    bearing(b,clevis-F*.82,.984)
    bearing(b,spur-F,1.026)
    spillway(b,s)
    local header=V(15.6*s,26,-2)
    pipe(b,"Gunmetal",header-U*.92,header+U*2.54,1.38,16)
    ring(b,"TideBronze",header-U*.79,1.38,.17,20)
    for i=0,2 do
        local x=s*(i*.62+1.18)
        K.cable(b,i==1 and "TideBronze" or "Rubber",{head+V(0,.55+i*.48,.15),elbow+V(x+2.26*s,1.4,.2),
            V(11.27*s+x,7.6,-.59),heel+V(x,1,.19)},.243,24,9)
        K.cable(b,"TideSteel",{V(s*3.4,20+i*.97,-2.5),V(s*6.2,19+i*.97,-3.24),
            V(s*10.28,17+i*.94,-1.83),V(s*13.45,21+i*.91,-1.82),header-X*(s*(i-1)*.8)},.354,22,9)
    end
    -- Refractory launders carry the overflow sideways, clear of the aisle.
    local a=V(4.88*s,4.42,.83)
    local z=V(15.29*s,1.26,-6.48)
    local across=(z-a):CrossProduct(U):Normalized()
    pipe(b,"Flux",a,z,.47,12)
    pipe(b,"Gunmetal",a-U*.52,z-U*.52,.666,8)
    for side=-1,1,2 do
        local offset=across*(side*.535)-U*.16
        pipe(b,"TideBronze",a+offset,z+offset,.17,8)
    end
    for j=1,5 do
        local foot=a+(z-a)*(j*.2)
        pipe(b,"Steel",V(foot.x,0,foot.z),foot-U*.51,j==5 and 1.26 or .41,10)
        ring(b,"Gunmetal",foot-U*.35,.868,.122,16,(z-a):Normalized())
    end
    -- The final casting well stands above the channels, which enter from the back.
    K.lathe(b,"TideSteel",{{1.64,-1.28},{1.64,-.96},{1.29,-.74},{1.29,.45},{1.46,.68},
        {1.46,.96},{1.19,.96},{1.1,.39},{.02,.28}},z,32)
    pipe(b,"Flux",z+U*.48,z+U*.83,1.19,32)
    ring(b,"TideBronze",z+U*.71,1.485,.123,32)
    ring(b,"TideAmber",z-U*.59,1.337,.102,32)
    for j=0,9 do
        local d=radial(36*j)
        pipe(b,"Gunmetal",z+d*1.33-U*.54,z+d*1.41+U*.71,.124,8)
    end
end

local function crucible(b)
    -- The hot bell is suspended; the mould below is independently keyed into the floor.
    K.lathe(b,"Obsidian",{{.1,15.62},{3.59,15.62},{4.34,16.1},{5.12,17.8},{5.23,19.3},
        {4.72,20.5},{3.72,21.57},{3.36,24.6},{2.72,25.15},{2.72,33.3}},V.ZERO,64)
    K.lathe(b,"Gunmetal",{{.1,0},{5.04,0},{5.04,.53},{4.65,.91},{3.87,1.31},{3.62,3.74},
        {4.41,4.05},{4.45,4.47},{4.34,4.57},{.1,4.57}},V.ZERO,64)
    for _,v in ipairs({{.62,4.93},{1.02,4.43},{3.83,3.93},{4.24,4.48},{16.12,4.36},{19.83,5.14},{21.76,3.82},{24.64,3.48}}) do
        ring(b,"TideBronze",U*v[1],v[2],.156,56)
    end
    ring(b,"Flux",U*3.64,3.67,.179,64)
    ring(b,"Flux",U*16.33,4.45,.203,64)
    ring(b,"TideSteel",U*30.27,8.37,.491,64)
    ring(b,"Gunmetal",U*31.86,3.24,.64,48)
    for i=0,11 do
        local a=i*30
        local d=radial(a)
        local mat=i%3==0 and "TideAmber" or "TideEnamel"
        shell(b,mat,1.18,3.52,4.54,3.97,a,24,.287,5)
        shell(b,"TideSteel",1.36,2.62,4.74,4.43,a,16,.164,3)
        shell(b,mat,16.61,19.72,4.82,5.56,a,24,.363,-6)
        shell(b,"TideSteel",20.08,23.93,5.17,3.89,a-6,21,.344,6)
        local front=Q(a+1.5,U)*Q(-13,X)
        b:Push(Q(a+1.5,U)*F*4.723+U*1.95,front)
        K.milled(b,"Gunmetal",V.ZERO,1.09,.774,.126,.059)
        for j=-2,2 do
            K.milled(b,"TideBronze",V(0,j*.142,.092),.97,.062,.108,.018,Q(21,X))
            box(b,"Ember",V(0,j*.142-.043,.067),.86,.012,.01,.003)
        end
        for s=-1,1,2 do
            pipe(b,"Gunmetal",V(.41*s,.534,-.204),V(.41*s,.534,.048),.075,12)
            pipe(b,"Chrome",V(.41*s,.534,.04),V(.41*s,.534,.075),.044,6)
        end
        b:Pop()
        local v=radial(a+15)
        pipe(b,"TideBronze",v*4.66+U*.79,v*3.96+U*3.82,.123,10)
        pipe(b,"TideBronze",d*3.28+U*22,d*3.28+U*32,.356,12)
        if i%2==0 then beam(b,"Steel",d*3.24+U*31.86,d*8.37+U*30.27,.54,.85) end
        K.cable(b,"Rubber",{v*4.09+U*21,v*6.11+U*22.34,v*6.82+U*26.33,v*8.37+U*30.27},.217,15,8)
    end
    for s=-1,1,2 do outriggers(b,s) end
end

-- Two opposed indexing drums. Both are built from the same profile, with the
-- feed drum inverted so the open jaws face the cast rather than the ceiling.
local function drum(root,upper)
    local b=K.new()
    if upper then b:Push(V.ZERO,Q(180,X)) end
    K.lathe(b,"TideSteel",{{.06,-1.12},{3.03,-1.12},{3.46,-.76},{3.43,-.46},{2.72,-.28},
        {2.51,.62},{2.3,.88},{1.68,.88},{1.52,.36},{.05,.36}},V.ZERO,56)
    ring(b,"TideBronze",U*(-.27),2.96,.197,56)
    ring(b,"Ember",U*.69,2.25,.355,56)
    pipe(b,"Flux",U*.41,U*.91,1.82,48)
    ring(b,"TideBronze",U*.89,1.95,.238,48)
    for i=0,11 do
        local a=i*30
        local d,t,q=radial(a)
        local shoe=d*3.11-U*.49
        box(b,"Obsidian",shoe,1.21,.79,1.22,.153,q)
        shell(b,i%3==0 and "TideAmber" or "TideSteel",-.29,1.36,3.33,2.91,a,21,.428,13)
        local socket=d*3.674-U*.473
        pipe(b,"TideBronze",socket,socket+d*.166,.277,12,.241)
        pipe(b,"Chrome",socket+d*.152,socket+d*.224,.149,6)
        local lip=radial(a+13)
        pipe(b,"TideBronze",lip*2.82+U*1.27,lip*3.21+U*1.27,.119,10)
        local ferrule=radial(a+6.5)
        pipe(b,"TideBronze",ferrule*3.44+U*.51,ferrule*3.58+U*.526,.129,12,.096)
        pipe(b,"Chrome",ferrule*3.56+U*.526,ferrule*3.596+U*.534,.068,6)
        if i%3==0 then
            local pivot=d*2.76+U*.96
            pipe(b,"Gunmetal",pivot-t*.58,pivot+t*.58,.429,16)
            K.strut(b,"TideSteel",pivot,d*2.44+U*2.13,.776,.721,.14)
            K.strut(b,"TideBronze",d*2.49+U*2.01,d*1.89+U*2.37,.627,.493,.087)
            box(b,"Ember",d*1.93+U*2.311,.657,.31,.316,.069,q)
        end
    end
    if upper then b:Pop() end
    assembly(root,b,upper and "Rotor2" or "Rotor1",axis+U*(upper and 14.74 or 5.46))
end

local function pour(root)
    local core=K.new()
    local centre=axis+U*10.1
    K.lathe(core,"Flux",{{1.54,-3.81},{.87,-3.27},{.51,-2.21},{.64,-1.48},{.49,.74},
        {.49,2.26},{.73,3.19},{1.48,3.75}},V.ZERO,32)
    for j=0,5 do
        local d,t=radial(j*60)
        K.cable(core,"Ember",{d*1.41+U*3.78,d*.92+U*2.68,
            d*.93+t*.32,d*.88-U*2.76,d*1.61-U*3.76},.061,22,7)
    end
    assembly(root,core,"Heart",centre)
    local cast=K.new()
    K.oval(cast,"Flux",V.ZERO,1.49,2.7,1.49,nil,nil,36)
    -- The vanes swell at the equator like the tiny seed held in the console.
    for i=0,5 do
        local g=BoxGeometry(2,2,.197,6,24,1)
        g:Deform(function(x,y,z)
            local a=math.rad(60*i+58*y+21*x*(1-y*y*.73))
            local r=.64+1.12*(1-y*y)^.66+z
            return r*sin(a),2.83*y,r*cos(a)
        end)
        g:ComputeVertexNormals()
        K.add(cast,i%2==0 and "TideBronze" or "TideSteel",g,V.ZERO)
    end
    assembly(root,cast,"Rotor3",centre)
end

local function gauge(b,s)
    b:Push(V(.708*s,1.57,.294),Q(32,-s*14,0))
    pipe(b,"TideAmber",F*.23,-F*.018,.288,32,.272)
    pipe(b,"Gunmetal",V.ZERO,-F*.05,.252,40)
    ring(b,"TideBronze",-F*.056,.241,.025,40,F)
    ring(b,"Chrome",-F*.056,.217,.008,40,F)
    for i=0,24 do
        local q=Q(-121+10*i,F)
        local mat=i<4 and "Ember" or (i%3==0 and "Beam" or "TideEnamel")
        box(b,mat,q*U*.181-F*.055,.008,i%3==0 and .046 or .022,.009,.002,q)
    end
    local dir=Q(s==1 and -47 or 28,F)*U
    beam(b,"Gold",-F*.071-dir*.042,-F*.071+dir*.166,.012,.011,.003)
    pipe(b,"TideBronze",-F*.055,-F*.096,.037,16,.023)
    for j=0,2 do box(b,"TideEnamel",V((j-1)*.036,-.121,-.057),.018,.04,.009,.002) end
    b:Pop()
end

local function console(b)
    b:Push(V(0,0,14.1),Q.IDENTITY)
    K.lathe(b,"Gunmetal",{{.01,0},{1.34,0},{1.34,.157},{1.24,.211},{.821,.274},{.56,.61},
        {.56,1.05},{.81,1.157},{.824,1.19},{.01,1.19}},V.ZERO,48)
    ring(b,"TideBronze",U*.196,1.241,.033,56)
    ring(b,"TideAmber",U*.354,.814,.056,48)
    ring(b,"TideBronze",U*1.16,.814,.046,48)
    for i=0,11 do
        local d,t,q=radial(30*i)
        local p=d*1.08+U*.216
        pipe(b,"TideSteel",p,p+U*.057,.096,12)
        pipe(b,"Chrome",p+U*.054,p+U*.092,.056,6)
        pipe(b,"TideBronze",d*.804+U*.222,d*.652+U*1.204,.059,12)
        if i%3~=0 then
            shell(b,"TideEnamel",.35,1.14,.888,.713,i*30,27,.096)
            shell(b,"TideAmber",.48,.571,.94,.926,i*30,27,.019)
            for y=0,1 do
                local screw=d*(.965-.126*y)+U*(.419+.65*y)
                pipe(b,"TideSteel",screw-d*.074,screw,.035,12)
                pipe(b,"Chrome",screw,screw+d*.012,.023,6)
            end
        else
            K.milled(b,"TideSteel",d*.79+U*.766,.232,.865,.211,.036,q*Q(-9,X))
            for j=1,5 do box(b,j>3 and "Ember" or "Beam",d*(.962-j*.021)+U*(.369+j*.135),.132,.033,.044,.007,q) end
        end
    end
    -- Tilt the lock towards the approaching player. Its centre stays on the Focus volume.
    b:Push(U*1.365,Q(-11,X))
    pipe(b,"TideSteel",-U*.313,V.ZERO,.622,48,.641)
    ring(b,"Gunmetal",-U*.063,.634,.042,48)
    ring(b,"TideBronze",U*.006,.596,.039,48)
    ring(b,"Beam",U*.013,.365,.011,48)
    ring(b,"TideBronze",U*.023,.269,.018,48)
    pipe(b,"Gunmetal",U*.01,U*.064,.239,32,.201)
    ring(b,"Beam",U*.067,.16,.008,40)
    for i=0,47 do
        local d,t,q=radial(i*7.5)
        box(b,i%4==0 and "Gold" or "TideEnamel",d*.488+U*.012,.015,.024,i%4==0 and .107 or .048,.004,q)
    end
    b:Pop()
    K.oval(b,"Beam",U*1.706,.147,.291,.147,Q(0,0,15),nil,28)
    for i=0,3 do
        local q=Q(i*90,U)
        K.cable(b,"TideBronze",{V(.065,1.416,0),q*V(.246,1.587,.106),q*V(.112,1.866,-.191),V(-.074,2.002,0)},.027,24,8)
    end
    for s=-1,1,2 do
        local p=V(s*.91,1.119,-.352)
        local h=V(s*1.158,1.54,-.61)
        K.strut(b,"Gunmetal",V(.37*s,.87,0),V(.738*s,1.576,.411),.297,.312,.061)
        gauge(b,s)
        K.strut(b,"TideSteel",V(.47*s,.692,.12),p,.279,.347,.067)
        K.strut(b,"TideAmber",p,h,.126,.131,.027)
        bearing(b,p-F*.113,.186)
        pipe(b,"TideBronze",h-X*.21,h+X*.21,.064,16)
        pipe(b,"Rubber",h-X*.162,h+X*.162,.078,20)
        for j=-5,5 do ring(b,"Gunmetal",h+X*(j*.029),.078,.006,16,X) end
        K.cable(b,"TideBronze",{p,p+V(s*.24,.022,.14),V(1.18*s,1.86,.27),V(.794*s,1.68,.445)},.038,18,8)
        for j=0,1 do
            local a=p+F*(j*.117)
            local foot=V(s*(.85+j*.119),.189,.323)
            K.cable(b,j==0 and "Rubber" or "TideBronze",{a,a+V(s*.233,-.328,.176),foot+U*.264,foot},.045,16,8)
            pipe(b,"TideSteel",foot,foot+U*.135,.074,8)
        end
    end
    b:Pop()
end

local function glow(root,name,p,color,range,power,radius,fog)
    local n=root:CreateChild(name)
    n.position=p
    local l=n:CreateComponent("Light")
    l.lightType=LIGHT_POINT
    l.color=color
    l.range,l.brightness=range,power
    l.sourceRadius=radius
    l.volumetricFogIntensity=fog
    l.drawDistance=94
end

return function(root)
    dial(root)
    hall(root)
    local b=K.new()
    b:Push(axis,Q.IDENTITY)
    crucible(b)
    b:Pop()
    console(b)
    assembly(root,b,"Armature")
    drum(root,false)
    drum(root,true)
    pour(root)
    glow(root,"Igniter",axis+V(0,10.1,-2.3),Color(1,.207,.051),21,17,1.45,1.05)
    glow(root,"Locklight",V(0,1.96,13.75),Color(.15,.78,1),3.2,1.64,.41,.18)
    for s=-1,1,2 do
        glow(root,"Runner"..s,V(4.96*s,6.06,21.42),Color(1,.244,.041),12,29,.85,.62)
        glow(root,"Hood"..s,V(4.52*s,13.71,21.41),Color(1,.264,.065),11,26,.82,.4)
    end
end
