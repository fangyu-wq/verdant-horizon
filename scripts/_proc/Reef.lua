-- Current-pruned kelp, shelf corals, gorgonians, sponges and a pelagic layer.
local K=require "_proc.Kit"
local bands=require "_proc.Bands"
local V,C=Vector3,Color
local sin,cos,pi=math.sin,math.cos,math.pi

local function ribbon(level)
    local b=K.new()
    local segments=({56,32,17})[level]
    for i=1,({5,4,3})[level] do
        local a=2.4*i
        local h=1-(i-1)*.15
        local w=.037+.014*sin(a)+.002*level
        local g=PlaneGeometry(1,1,({6,4,2})[level],segments)
        g:Deform(function(x,y)
            local v=y+.5
            local t=a+.65*sin(6*v+a)+v*(1.25+sin(a))
            local bell=math.max(.014,math.max(0,sin(pi*v))^.46)
            local curl=sin(44*v+a+x*2.8)+.48*sin(83*v-a+7*x)
            local u=x*w*bell*(1+.15*curl+.17*sin(17*v+a))
            local arc=.013*sin(9*v+a)+v*(.041+.031*i)+.031*sin(v*8+a)*v
            local fold=(.006+.007*curl)*bell*(x*x*4)
            return sin(a)*arc+u*cos(t)+fold*sin(t),v*h-.009*x*curl*bell,cos(a)*arc-u*sin(t)+fold*cos(t)
        end)
        g:ComputeVertexNormals()
        g:ApplyGradientColor({from=.04,to=.58,colorFrom=C(.21,.32,.28),colorTo=C(1,1,.91)})
        b:Add("Ribbon",g)
    end
    return b
end

-- Each UV interval identifies one growth form so the same colony can mature
-- into a fan, a whorl of plates or a cluster of vents, with one material slot.
local function fan(level)
    local b=K.new()
    local function shell(kind,cols,rows,shape)
        local g=PlaneGeometry(1,1,cols,rows)
        g:Deform(function(x,y) return shape(x+.5,y+.5) end)
        g:ComputeVertexNormals()
        g:TransformUV(Vector2.ONE,Vector2(kind*2,0))
        b:Add("Anthozoa",g)
    end
    -- An eroded ledge, skirt of rubble and small pioneer colonies share the
    -- same local tide mark. Sink the skirt deep enough to meet sloping sand.
    for i=0,({10,6,3})[level] do
        local a=i*2.4
        local width=i==0 and .56 or .072+.246/(1+.41*i)
        local offset=i==0 and 0 or .531+.139*sin(i*4.1)
        local height=i==0 and .32 or width*(.54+.19*cos(a))
        local count=i==0 and 2 or 1
        shell(3,({18,12,7})[level]*count,({7,5,4})[level]*count,function(u,v)
            local t=2*pi*u
            local strata=.085*sin(t*4+a+v*3)+.072*sin(9*t-v*16)+.051*cos(36*v+a+sin(7*t))
            local r=width*math.max(0,sin(pi*v))^.65*(1+strata+.18*sin(t*3+i))
            local y=-height*cos(pi*v)+r*(.13*cos(3*t)-.08*sin(t*7+v*25))
            return r*cos(t)+cos(a)*offset,y,.78*r*sin(t)+sin(a)*offset
        end)
    end
    for i=1,({21,12,5})[level] do
        local a=i*2.4
        local height=.13+.094*sin(a*5.3)
        local offset=.34+.08*sin(2*a)
        shell(4,level==1 and 9 or 6,({11,8,6})[level],function(u,v)
            local t=2*pi*u
            local s=sin(v*pi*.5)
            local d=offset+s*(.064+.05*cos(i*3))+.019*sin(6*s)
            local r=(.023+.011*cos(i*4))*(1+.18*sin(s*8)+.38*s*s)*math.min(1,3.2*cos(pi*v*.5))
            return d*cos(a)+r*cos(t),.035+(.17+height)*s,d*sin(a)+r*sin(t)
        end)
    end
    for i=0,({7,5,3})[level]-1 do
        local angle=i*2.4
        local size=.45-.029*i+.027*cos(i*1.9)
        shell(0,({56,28,16})[level],({8,5,3})[level],function(u,v)
            local t=(u-.5)*4.34
            local a=t+angle
            local lobe=sin(t*4+i)+.52*sin(t*9.4-i)+.21*cos(t*18)
            local r=(.022+v*size)*(.73+.34*cos(t)+.085*lobe)
            local rise=.074+i*.053+.053*math.cos(a*3+i)*v+.042*lobe*v*v
            return cos(a)*r,rise+.13*v*v-.12*(1-v)^4,sin(a)*r
        end)
    end
    -- Split a shared trunk into a filigree crown. Always anchor side branches
    -- to the actual parent curve; keep the same parent curves at a distance.
    local function branch(p,q,r,depth,seed)
        local function point(v)
            local bow=sin(pi*v)*r*1.9
            return p:Lerp(q,v)+V(cos(seed)*bow,.17*bow,sin(seed)*bow)
        end
        local axis=(q-p):Normalized()
        local right=axis:CrossProduct(V.FORWARD):Normalized()
        local back=right:CrossProduct(axis)
        shell(1,level==1 and 6 or 4,depth==0 and 3 or 6,function(u,v)
            local a=2*pi*u
            local radius=r*(1-.63*v)*(1+.13*cos(v*16+seed))
            local x=point(v)+(right*cos(a)+back*sin(a))*radius
            return x.x,x.y,x.z
        end)
        if depth>0 then
            for i=1,3 do
                local base=point(.17+i*.244)
                local sign=i%2==1 and 1 or -1
                local swing=sign*(.6+.27*sin(seed*2.33+i))
                local dir=axis*.53+V(swing,.56,.24*sin(seed*7+i))
                branch(base,base+dir*(depth==2 and .167 or .082),r*.55,depth-1,seed*3.12+i)
            end
        end
    end
    for i=-6,6 do
        local a=i*.218
        local top=V(.48*sin(a),.36+.48*cos(a)+.066*cos(4*i),.067*sin(a*3.4))
        branch(V(0,0,0),top,level==1 and .016 or .024,3-level,i+4.6)
    end
    for i=0,({7,5,3})[level]-1 do
        local a=i*2.399
        local h=.586+.224*cos(i*1.34)
        local width=.073+.021*sin(a*4)
        shell(2,({18,12,7})[level],({14,10,6})[level],function(u,v)
            local t=2*pi*u
            local s=math.min(v*1.4,1.)
            local r=width*(.67+.38*s+.061*sin(5*t+7*v)+.21*s^8)
            local inside=math.max(0,v*1.4-1.)
            r=r*(1-1.6*inside^.64)
            local d=(.056+.038*i)*(.32+.68*s)+.023*sin(s*4+a)
            local y=h*(s-.93*inside)+.018*sin(3*t+i)*s
            return cos(t)*r+cos(a)*d,y,sin(t)*r+sin(a)*d
        end)
    end
    return b
end

local function fry(level)
    local b=K.new()
    local body=SphereGeometry(1,level==1 and 26 or 12,level==1 and 15 or 7)
    body:Deform(function(x,y,z)
        local v=math.min(1.,.84+z*.47)
        return x*.149*v,.214*y*v+z*.014,.178+z*.591
    end)
    body:ComputeVertexNormals()
    body:ApplyGradientColor({from=-.098,to=.157,colorFrom=C(.89,.87,.59),colorTo=C(.043,.28,.51)})
    b:Add("Shoal",body)
    for side=-1,1,2 do
        local fin=PlaneGeometry(1,1,level==1 and 8 or 3,level==1 and 7 or 3)
        fin:Deform(function(x,y)
            local u,v=x+.5,y+.5
            return .021*sin(2.6*u+v*2.1),side*v*(.033+.217*u),-.267-u*(.211+.214*v^2)
        end)
        fin:ComputeVertexNormals()
        b:Add("Shoal",fin,{color=C(.98,.49,.081)})
    end
    if level==1 then
        for s=-1,1,2 do
            K.oval(b,"Shoal",V(.101*s,.042,.528),.029,.042,.043,nil,C(.89,.53,.098),9)
            K.oval(b,"Shoal",V(.118*s,.044,.531),.024,.031,.033,nil,C(.006,.015,.022),7)
            K.oval(b,"Shoal",V(.143*s,-.036,.127),.018,.063,.171,Quaternion(-17,s*18,9),C(.96,.56,.127),7)
        end
        K.oval(b,"Shoal",V(0,.183,.161),.017,.087,.214,Quaternion(-24,0,0),C(.077,.53,.66),8)
    end
    return b
end

local function plankton(level)
    local b=K.new()
    for i=0,(level==1 and 6 or 3) do
        local g=PlaneGeometry(1,1,1,1)
        g:TransformUV(Vector2.ONE,Vector2(i*2.,0))
        b:Add("Zooid",g)
    end
    return b
end

return function()
    bands("Kelp",ribbon,{0,6.4,15.3})
    bands("Fans",fan,{0,10.2,23.6})
    bands("Fry",fry,{0,34})
    bands("Drift",plankton,{0,156})
end
