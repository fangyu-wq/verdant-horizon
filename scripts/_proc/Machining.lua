-- Deep-drawn fairings, actuators and removable arc batteries. Rest-space axes: +Z is the face.
local K=require "_proc.Kit"
local V,Q=Vector3,Quaternion
local M={vermilion=Color(1,.069,.023)}
local sin,cos,pi=math.sin,math.cos,math.pi
local function signed(x,n)
    if math.abs(x)<.00001 then return 0 end
    return x<0 and -((-x)^n) or x^n
end

-- The tip and keel use a different bend. The bevel is continuous, down to the rolled under-edge.
function M.fair(b,mat,p,w,h,l,rot,taper,bend,form,quality,tint)
    local n=quality or 20
    local part=SphereGeometry(1,n,n//2)
    part:Deform(function(x,y,z)
        local f=form or .616
        x,y,z=signed(x,f),signed(y,f),signed(z,f)
        local shrink=1-(taper or 0)*z
        return x*w*shrink*.5, h*(y*(.86+shrink*.14)*.5+(bend or 0)*z*z),z*l*.5
    end)
    part:ComputeVertexNormals()
    K.add(b,mat,part,p,rot,tint)
end

-- A folded die, with a high central spine. Unlike the soft fenders, the edge stays straight.
function M.sheet(b,key,p,w,h,d,rot,taper,arch,edge,shear)
    local span=math.min(w,h,d)
    local sheet=ChamferBoxGeometry(w,h,d,math.min(edge or span*.183,span*.42))
    sheet:Deform(function(x,y,z)
        local f=z*2/d
        local crown=1-math.abs(x)*2/w
        return x*(1-f*(taper or .17))+(shear or 0)*f,y+(arch or 0)*f+(h*.28*crown),z
    end)
    sheet:ComputeVertexNormals()
    K.add(b,key,sheet,p,rot)
end
---@param p Vector3
---@param q Vector3
function M.vane(b,key,p,q,w,h,base,turn)
    local axis=(q-p)
    local dir=Q(V.FORWARD,axis:Normalized())*Q(turn or 0,V.FORWARD)
    M.sheet(b,key,(p+q)*.5,w,h,axis.length,dir,base or .64,.013)
end

---@param p Vector3
---@param q Vector3
function M.cowl(b,mat,p,q,w,h,taper,bend,twist)
    local d=q-p --[[@as Vector3]]
    M.fair(b,mat,(p+q)*.5,w,h,d.length,Q(V.FORWARD,d:Normalized())*Q(twist or 0,V.FORWARD),taper,bend,.59,16)
end

---@param a Vector3
---@param c Vector3
function M.jack(b,a,c,r)
    local d=c-a --[[@as Vector3]]
    K.pipe(b,"Alloy",a,a+d*.576,r,12,r*.87)
    K.pipe(b,"Chrome",a+d*.536,c,r*.63,12)
    K.pipe(b,"Hose",a+d*.487,a+d*.526,r*1.104,12)
    K.pipe(b,"Zest",a+d*.06,a+d*.16,r*1.06,12)
    K.pipe(b,"Alloy",a+d*.91,c,r*.87,12,r)
end

---@param p Vector3
function M.hub(b,p,s,r,w,detail)
    local axis=V(s,0,0)
    local outer=p+axis*w*.5
    K.pipe(b,"Alloy",p-axis*w*.5,outer,r,20)
    K.ring(b,"Hose",outer-axis*.12*w,r*.85,r*.164,20,axis)
    K.pipe(b,"Chrome",outer,outer+axis*r*.097,r*.74,16,r*.62)
    K.pipe(b,"Carbon",outer+axis*r*.094,outer+axis*r*.15,r*.55,16)
    K.pipe(b,"Zest",outer+axis*r*.149,outer+axis*r*.19,r*.29,6)
    if detail then
        K.ring(b,"Zest",outer+axis*r*.11,r*.741,r*.044,22,axis,31,226)
        for k=1,6 do
            local a=k*pi/3
            local q=outer+V(0,sin(a)*r*.81,cos(a)*r*.81)
            K.pipe(b,"Chrome",q,q+axis*r*.077,r*.085,6)
        end
    end
end

---@param p Vector3
function M.lens(b,p,r,rot,mat)
    local n=rot*V.FORWARD
    K.pipe(b,"Carbon",p-n*r*.27,p+n*r*.11,r*1.31,16,r*1.18)
    K.ring(b,"Chrome",p+n*r*.116,r*1.014,r*.121,24,n)
    K.pipe(b,"Jet",p+n*r*.095,p+n*r*.231,r*.943,20,r*.839)
    K.ring(b,mat or "Oculus",p+n*r*.23,r*.751,r*.037,40,n)
    K.oval(b,mat or "Oculus",p+n*r*.241,r*.536,r*.536,r*.27,rot,nil,32)
    -- Recess a dark pupil into the lit disc. The brass index sits in front of it.
    K.oval(b,"Jet",p+n*r*.373,r*.41,r*.41,r*.212,rot,nil,32)
    K.ring(b,"Zest",p+n*r*.418,r*.408,r*.028,32,n)
    K.oval(b,mat or "Oculus",p+rot*V(.117,.123,.569)*r,r*.086,r*.092,r*.043,rot)
    for j=0,11 do
        local q=rot*Q(30*j,V.FORWARD)
        K.box(b,"Zest",p+q*V(0,.672,.27)*r,.057*r,.244*r,.056*r,.01*r,q)
    end
end

-- A pressed seed valve. Its two rolled brass edges, vein and porcelain shell
-- follow one arched section, all rigidly skinned to the current hinge.
---@param p Vector3
---@param tip Vector3
---@param bow Vector3
---@param facing Vector3
function M.valve(b,p,tip,bow,facing,width,key,vein,inlay)
    local axis=tip-p
    local across=axis:CrossProduct(facing):Normalized()
    local normal=across:CrossProduct(axis):Normalized()
    local function point(t,x,z)
        local h=4*t*(1-t)
        local w=width*(.64+.56*t)
        return p+axis*t+bow*h+across*(w*x)+normal*(width*(.158*z+.31*x*x))
    end
    local shell=SphereGeometry(1,20,22)
    shell:Deform(function(x,y,z)
        local q=point(.5+.5*y,x,z)
        return q.x,q.y,q.z
    end)
    shell:ComputeVertexNormals()
    K.add(b,key,shell,V.ZERO)
    -- Nest a second, shorter scale on the curved shell. Its rim rises off the
    -- leading edge, without extending the outline used by the hinge or its debris.
    if inlay then
        local function scale(t,span,thick,mat,tint)
            local part=SphereGeometry(1,16,12)
            part:Deform(function(x,y,z)
                local u=.525+t*y
                local v=span*x*(1.-.198*y)
                local skin=math.sqrt(math.max(0,4*u*(1-u)-v*v))
                local q=point(u,v,skin+.08+thick*z)
                return q.x,q.y,q.z
            end)
            part:ComputeVertexNormals()
            K.add(b,mat,part,V.ZERO,nil,tint)
        end
        scale(.371,.818,.224,"Zest")
        scale(.343,.746,.355,"Nacre",inlay)
    end
    for i=-1,1 do
        local rail={}
        for j=0,16 do
            local a=pi*j/16
            local t=.5-.5*cos(a)
            local lift=inlay and .445*math.sqrt(math.max(0,1-((t-.525)/.37)^2)) or 0
            rail[#rail+1]=point(t,i*sin(a),i==0 and sin(a)*.98+lift or 0)
        end
        K.cable(b,i==0 and vein or "Zest",rail,width*(i==0 and .056 or .042),22,6)
    end
    for s=-1,1,2 do
        for j=1,3 do
            local trace={}
            for k=0,8 do
                local u=k*.125
                local t=.053+.128*j+u*.363
                local x=.81*math.sin(u*pi*.63)
                local section=2*math.sqrt(t*(1-t))
                trace[#trace+1]=point(t,s*x*section,section*math.sqrt(1-x*x))
            end
            K.cable(b,"Zest",trace,width*.019,12,5)
        end
    end
    local bud=point(.739,0,inlay and 1.22 or .856)
    local rot=Q(V.UP,axis:Normalized())
    if inlay then
        K.oval(b,"Jet",bud,width*.304,width*.472,width*.289,rot)
        K.ring(b,"Zest",bud+normal*(width*.152),width*.247,width*.049,16,normal)
        K.oval(b,vein,bud+normal*(width*.244),width*.141,width*.184,width*.105,rot)
    else
        K.oval(b,"Zest",bud,width*.173,width*.32,width*.173,rot)
        K.oval(b,vein,bud+normal*(width*.076),width*.12,width*.25,width*.12,rot)
    end
end

-- Plate and cell have independent, closely fitted bone bounds. The rigid fragment uses the same geometry.
function M.armour(b)
    M.fair(b,"Carbon",V(0,-.006,-.061),.78,.927,.152,nil,.04,0,.461)
    M.fair(b,"Nacre",V(0,0,0),.773,.873,.243,nil,.055,-.03,.455,24)
    K.box(b,"Nacre",V(0,.081,.102),.573,.342,.095,.035)
    K.box(b,"Zest",V(0,-.214,.114),.56,.119,.066,.021)
    for s=-1,1,2 do
        K.box(b,"Nacre",V(.302*s,.055,.108),.07,.572,.052,.017,nil,M.vermilion)
        K.beam(b,"Alloy",V(.332*s,-.343,.019),V(.336*s,.366,.021),.076,.108,.026)
        K.beam(b,"Zest",V(.322*s,-.171,.077),V(.342*s,.286,.082),.073,.062,.019)
        for j=-1,1,2 do
            local p=V(s*.226,.318*j,.101)
            K.pipe(b,"Alloy",p,p+V(0,0,.031),.041,8)
            K.pipe(b,"Chrome",p+V(0,0,.029),p+V(0,0,.039),.022,6)
        end
        K.box(b,"Strontium",V(.263*s,-.227,.151),.045,.17,.023,.01,Q(0,0,-s*25))
        K.box(b,"Hose",V(s*.124,-.325,.112),.208,.026,.026,.006)
    end
    for i=-1,1 do
        K.box(b,"Carbon",V(.08*i,-.21,.15),.041,.116,.012,.005,Q(0,0,-32))
    end
end

local function cell(b)
    K.pipe(b,"Carbon",V(0,-.404,0),V(0,.403,0),.261,12)
    K.pipe(b,"Strontium",V(0,-.295,0),V(0,.295,0),.281,16)
    for i=-1,1,2 do
        K.pipe(b,"Alloy",V(0,.299*i,0),V(0,.44*i,0),.344,16,.314)
        K.pipe(b,"Zest",V(0,.371*i,0),V(0,.411*i,0),.337,16)
        K.ring(b,"Chrome",V(0,.289*i,0),.289,.028,24)
        K.box(b,"Carbon",V(.197*i,0,.225),.028,.61,.04,.012)
        K.ring(b,"Alloy",V(0,.16*i,0),.284,.013,22)
    end
    K.pipe(b,"Cerulean",V(0,0,.269),V(0,0,.313),.093,10)
    K.ring(b,"Alloy",V(0,0,.303),.108,.031,16,V.FORWARD)
end

function M.joints(b,parts)
    for i,part in ipairs(parts) do
        local pos=part[2] --[[@as Vector3]]
        local rot=part[3] --[[@as Quaternion]]
        b:Bone("Tank"..i,part[1],pos,rot)
        b:Bone("Plate"..i,part[1],pos+rot*V(0,0,.426*part[4]),rot)
    end
end

function M.cells(b,parts)
    for i,part in ipairs(parts) do
        local scale=V.ONE*part[4]
        K.joint(b,"Tank"..i)
        b:Push(V.ZERO,Q.IDENTITY,scale)
        cell(b)
        b:Pop()
        K.joint(b,"Plate"..i)
        b:Push(V.ZERO,Q.IDENTITY,scale)
        M.armour(b)
        b:Pop()
    end
    K.joint(b,nil)
end

function M.skin(b,id)
    return K.compile(b,id,{seed=1217,groundHeight=.4,groundDarken=.28,
        groundTint=Color(.87,.814,.78),smallScale=25.3,largeScale=4.27,largeAmount=.105,smallAmount=.075})
end
return M
