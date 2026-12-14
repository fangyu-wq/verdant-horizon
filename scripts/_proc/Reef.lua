-- Ribbon kelp, branching coral, glassfish and bioluminescent zooplankton.
local K=require "_proc.Kit"
local bands=require "_proc.Bands"
local V,C=Vector3,Color
local sin,cos,pi=math.sin,math.cos,math.pi

local function ribbon(level)
    local b=K.new()
    local nr=({5,3,2})[level]
    local segments=({19,9,4})[level]
    for i=1,nr do
        local angle=2*pi*i/nr+level*.31
        local h=1.0-(i-1)*.091
        local w=({.034,.046,.058})[level]
        local g=PlaneGeometry(1,1,level==1 and 2 or 1,segments)
        g:Deform(function(x,y)
            local r=y+.5
            local t=angle+sin(r*5.51+angle)*.74+sin(r*17.4)*.19
            local f=math.max(.011,math.max(0,sin(r*pi))^.56)*(.78+.22*sin(24.8*r+angle))
            local u=x*w*f
            local v=.133*r*(.63+.42*sin(r*6.21+angle))+.016*sin(angle+r*14.1)+.015*math.abs(x)*f
            return u*cos(t)+v*sin(t),r*h,v*cos(t)-u*sin(t)
        end)
        g:ComputeVertexNormals()
        g:ApplyGradientColor({from=.04,to=.86,colorFrom=C(.14,.22,.24),colorTo=C(.94,1,.91)})
        b:Add("Ribbon",g)
    end
    return b
end

local function fan(level)
    local b=K.new()
    local material="Anthozoa"
    local n=({7,4,2})[level]
    local r=({.066,.084,.121})[level]
    for i=0,n-1 do
        local a=i*2.399
        local d=V(sin(a),0,cos(a))
        local peak=V(0,.69+.27*cos(2.71*i),0)+d*(.33+.18*sin(a))
        local elbow=V(0,.31,0)+d*.19
        K.pipe(b,material,V.ZERO,elbow,r,5,r*.81)
        K.pipe(b,material,elbow,peak,r*.81,5,r*.34)
        if level==1 then
            local side=(peak+elbow)*.5+d*.19
            K.pipe(b,material,(elbow+peak)*.5,side+V(0,.09,0),r*.68,5,r*.31)
            K.oval(b,material,peak,.05,.085,.05,nil,nil,6)
        end
    end
    return b
end

local function fry(level)
    local b=K.new()
    local body=SphereGeometry(1,level==1 and 14 or 6,level==1 and 9 or 5)
    body:Deform(function(x,y,z)
        local v=math.min(1.,.84+z*.47)
        return x*.149*v,.214*y*v+z*.014,.178+z*.591
    end)
    body:ComputeVertexNormals()
    body:ApplyGradientColor({from=-.098,to=.157,colorFrom=C(.89,.87,.59),colorTo=C(.043,.28,.51)})
    b:Add("Shoal",body)
    K.add(b,"Shoal",ConvexGeometry({V(0,0,-.22),V(.03,0,-.31),V(.01,.23,-.69),V(-.025,-.21,-.61)}),
        V.ZERO,nil,C(.95,.64,.22))
    if level==1 then
        for s=-1,1,2 do
            K.oval(b,"Shoal",V(.101*s,.042,.528),.029,.042,.043,nil,C(.89,.53,.098),9)
            K.oval(b,"Shoal",V(.118*s,.044,.531),.024,.031,.033,nil,C(.006,.015,.022),7)
            K.oval(b,"Shoal",V(.143*s,-.036,.127),.018,.063,.171,Quaternion(-17,s*18,9),C(.96,.56,.127),7)
        end
        K.oval(b,"Shoal",V(0,.183,.161),.017,.087,.214,Quaternion(-24,0,0),C(.077,.53,.66),8)
        for i=0,3 do K.oval(b,"Shoal",V(0,.073,.392-.15*i),.137-.009*i,.11,.017,Quaternion(-11,0,0),C(.01,.186,.24),8) end
    end
    return b
end

local function plankton(level)
    local b=K.new()
    K.add(b,"Zooid",OctahedronGeometry(level==1 and .34 or .62,0),V.ZERO)
    return b
end

return function()
    bands("Kelp",ribbon,{0,5.4,12.3})
    bands("Fans",fan,{0,9.1,18.2})
    bands("Fry",fry,{0,24})
    bands("Drift",plankton,{0,156})
end
