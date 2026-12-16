-- Caldera 07 | The broken Solarium, the service causeway and submerged annexes.
local K=require "_proc.Kit"
local V=Vector3
local sin,cos,pi=math.sin,math.cos,math.pi
local function solarium(scene)
    local base=scene:CreateChild("Solarium")
    base.position=V(42,0,26)
    local count=24
    local function rib(i,j,dr)
        local t=j/11
        local a=i*2*pi/count+t*.22
        local r=94*cos(1.4*t)+(dr or 0)
        -- The southern rib splays around the viaduct lane, leaving the full carriageway open.
        local arch=math.max(0.,1.-math.abs(i-15))*math.max(0.,math.min(1.,(3-j)*.5))
        return V(r*cos(a)-t*8+10.81*arch,105*sin(t*1.4)-6,r*sin(a)+t*6)
    end
    -- A meteor strike opened the south-west quadrant, leaving arcs at three different heights.
    local lengths={11,11,11,11,10,11,11,11,9,8,10,11,11,8,5,4,2,0,3,6,7,9,11,11}
    assert(#lengths==count,"ring requires one length per rib")
    for k=0,5 do
        local b=K.new()
        for i=k*4,k*4+3 do
            local n=lengths[i+1]
            local n2=lengths[(i+1)%count+1]
            for j=0,n-1 do
                local p,q=rib(i,j),rib(i,j+1)
                local w=(i%3==0 and 3.25 or 1.58)*(1-j*.042)
                K.beam(b,"Ivory",p,q,w,w,.16)
                K.pipe(b,"Steel",rib(i,j,-2.8),rib(i,j+1,-2.8),w*.29,10)
                if j<math.min(n,n2) then
                    local r=rib(i+1,j)
                    if j%3==1 or j==0 then K.beam(b,"Copper",p,r,1.24,1.55,.12) end
                    if (i==14 and j==2) or ((j%3==1 or (i+j)%3==1) and not (i==14 and j==1)) then
                        K.pipe(b,"Steel",p,rib(i+1,j+1),.34)
                    end
                end
            end
            if n>0 and n<11 then
                local endp=rib(i,n)
                local d=(endp-rib(i,n-1)):Normalized()
                K.pipe(b,"Steel",endp,endp+d*3.2,.35)
                K.beam(b,"Copper",endp+V(.3,0,0),endp+d*1.7+V(1.12,.5,0),.64,.35)
                K.pipe(b,"Steel",endp,endp-V(-1.1,4+i%8,1.22),.125)
                K.pipe(b,"Steel",endp,endp-V(.44,2+i%3,-.55),.083)
            end
            if n>0 then
                local foot=rib(i,0)
                K.pipe(b,"Steel",foot-V(0,18,0),foot+V(0,11,0),5.1,12,2.7)
            end
        end
        K.place(base,b,"Crown"..k)
    end
    local b=K.new()
    for j=0,2 do
        local r=21-j*3
        K.add(b,j==1 and "Copper" or "Ivory",TorusGeometry(r,1.75-j*.4,10,72,2*pi),
            V(-8,97+j*2.9,6),Quaternion(90,0,0))
    end
    K.pipe(b,"Steel",V(-7,-25,8),V(-8,66,6),11,20,4)
    K.pipe(b,"Ivory",V(-8,52,6),V(-8,73,6),4,20,12)
    for j=0,5 do
        local a=j*pi/3
        local d=V(cos(a),0,sin(a))
        K.beam(b,"Copper",V(-8,70,6)+d*8,V(-8,104,6)+d*16,1.8,2.2,.23)
        K.pipe(b,"Ivory",V(-8,-19,6)+d*19,V(-8,50,6)+d*6,3.4,8,1.5)
    end
    K.add(b,"Beam",TorusGeometry(10.6,.66,10,64,2*pi),V(-8,73,6),Quaternion(90,0,0))
    -- The broken sun tracker fell against the ribs. Its polar axis is deliberately off the crown axis.
    local tilt=Quaternion(18,-24,24)
    for _,r in ipairs({81,84.8}) do
        K.add(b,"Steel",TorusGeometry(r,1.27,12,96,pi*1.39),V(-8,44,-9),tilt)
    end
    for i=0,31 do
        local a=i*pi*1.39/31
        local t=V(cos(a),sin(a),0)
        K.beam(b,"Ivory",V(-8,44,-9)+tilt*(t*80),V(-8,44,-9)+tilt*(t*85.5),2.1,1.75,.21)
        if i%4==0 then K.add(b,"Copper",TorusGeometry(83,2.3,8,9,.17),V(-8,44,-9),tilt*Quaternion(a*180/pi,V.FORWARD)) end
    end
    K.place(base,b,"Spine")
    local canopy=require "_proc.Canopy"
    canopy(base,rib,lengths)
    require("_proc.Breakwater")(base,rib)
    require("_proc.Rills")(base,rib)
    return rib,lengths
end

local function causeway(scene)
    local root=scene:CreateChild("Causeway")
    root.position=V(-26,12,-128)
    local b=K.new()
    for j=0,11 do
        K.box(b,"Slipway",V(0,-.76,5+j*10),11,1.52,9.99,.2)
        for s=-1,1,2 do
            K.box(b,"Steel",V(s*5.54,-1.73,5+j*10),.86,2.6,10,.09)
            if j%5~=2 then K.milled(b,"TideKeel",V(s*5.29,.33,5+j*10),.52,.78,9.8,.07) end
        end
    end
    for j=0,4 do
        local z=9+j*26
        K.pipe(b,"Steel",V(0,-36,z),V(0,-4,z),3.6,10,2.45)
        for s=-1,1,2 do K.beam(b,"Ivory",V(0,-11,z),V(s*5,-1.4,z),2,3.6,.22) end
    end
    for j=0,1 do
        local z=30+j*58
        for s=-1,1,2 do
            local foot=V(s*6.8,-5,z)
            local crown=V(s*10,42-j*5,z+10)
            K.beam(b,"Ivory",foot,crown,2.35,3.55,.24)
            K.beam(b,"TideKeel",crown-V(0,6,0),crown+V(0,3,0),1.22,1.54,.1)
            for k=0,3 do
                K.pipe(b,"Steel",V(s*5.85,-.5,z-23+k*5.4),crown-V(0,2*k,0),.137)
                K.pipe(b,"Steel",V(s*5.85,-.5,z+30-k*4.7),crown-V(0,2*k,0),.137)
            end
        end
    end
    K.place(root,b,"Deck")
    require("_proc.Tidemill").collapse(root)
    local fittings=require "_proc.Viaduct"
    fittings(root)
end

local function chambers(scene)
    local b=K.new()
    K.box(b,"Slate",V(0,-.9,0),26,1.8,38,.33)
    for j=-3,3 do
        for s=-1,1,2 do
            K.beam(b,"Ivory",V(12*s,0,j*6),V(8*s,11,j*6),.95,1.25)
            K.box(b,j%3==0 and "Beam" or "Gold",V(10.35*s,4.5,j*6-.62),.14,6.4,.14,.04,Quaternion(0,0,s*20))
        end
        K.box(b,"Steel",V(0,11.4,j*6),17,.85,1.33,.13)
    end
    local gallery=K.limits(K.place(scene,b,"Archive",V(-26,-13.5,58)),145)
    local atrium=require "_proc.Atrium"
    atrium(gallery)
    local f=K.new()
    K.add(f,"Obsidian",CylinderGeometry(33,33,2.5,64),V(0,-1.25,0))
    for i=0,23 do
        local a=i*pi/12
        local r=V(sin(a),0,cos(a))
        if i~=12 then
            K.box(f,"Obsidian",r*32.6+V(0,11,0),9.8,40,2.4,.21,Quaternion(0,i*15,0))
            K.beam(f,"Steel",r*32+V(0,26,0),r*16+V(0,34,0),9.1,5.2,.3)
            K.beam(f,"Obsidian",r*31-V(0,3,0),r*25+V(0,30,0),5,5,.34)
            if i%3==0 then K.pipe(f,"Plasma",r*27+V(0,3,0),r*22+V(0,26,0),.094) end
        end
    end
    for j=1,3 do K.add(f,"Copper",TorusGeometry(25-j*2,1.6,10,64,2*pi),V(0,22+j*3,0),Quaternion(90,0,0)) end
    local vault=K.limits(K.place(scene,f,"Foundry",V(-26,2,204)),132)
    local furnace=require "_proc.Furnace"
    furnace(vault)
    local passage=K.new()
    for side=-1,1,2 do
        K.box(passage,"Basalt",V(side*10,-3,30),4,34,65,.42)
        K.box(passage,"Basalt",V(side*7.4,-3,65),4,28,12,.35,Quaternion(0,-side*25,0))
        for j=0,11 do
            local q=V(side*2.56,2.036-j*1.364,63.55-j*1.463)
            K.box(passage,"Steel",q,.42,.347,2.02,.095,Quaternion(-43,0,0))
            K.box(passage,j%3==0 and "Gold" or "Beam",q+V(-side*.091,.154,-.148),.085,.04,1.61,.012,Quaternion(-43,0,0))
        end
        for j=0,5 do
            K.box(passage,"Gunmetal",V(side*2.267,2.006,64.54+j*1.66),.412,.143,1.56,.032)
            K.box(passage,"Amber",V(side*2.28,2.084,64.54+j*1.66),.117,.017,.8,.006)
        end
    end
    K.box(passage,"Basalt",V(0,-17.2,25),24,2.2,60,.36)
    K.box(passage,"Basalt",V(0,4,19),25,14,44,.3)
    K.box(passage,"Basalt",V(0,13,58),26,9,36,.39)
    K.box(passage,"Basalt",V(0,-6.758,55.342),15,1.6,24,.22,Quaternion(-43,0,0))
    -- Keep the wet landing 16 mm below the foundry disk where the two floors overlap.
    K.box(passage,"Basalt",V(0,1.184,70),12,1.6,13.084,.22)
    for i=0,4 do
        for side=-1,1,2 do
            K.box(passage,"Beam",V(side*7.94,-9,i*9),.24,4,.27,.04)
        end
    end
    local cave=K.limits(K.place(scene,passage,"SeaCave",V(-26,0,104)),165)
    local island=require "_proc.Island"
    island.roof(cave)
end
return function(scene)
    local rib,lengths=solarium(scene)
    causeway(scene)
    local growth=require "_proc.Overgrowth"
    growth(scene,rib,lengths)
    chambers(scene)
end
