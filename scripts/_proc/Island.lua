local K=require "_proc.Kit"
local bands=require "_proc.Bands"
local V,Q,C=Vector3,Quaternion,Color
local abs,sin,cos=math.abs,math.sin,math.cos
local function stone(n,m,phase,cliff)
    local b=SphereGeometry(1,n,m)
    local function rounded(v)
        return math.max(-1,math.min(1,v*1.39))*.49+v*.51
    end
    b:Deform(function(x,y,z)
        local t=sin(x*6+z*9+y*3.5+phase)
        local band=sin(y*14+phase+x*1.46)
        local strata=1+.072*t+.086*band
        local r=cliff and (.862-.21*y) or .95
        return rounded(x)*strata*r+.14*y,
            rounded(y)+.063*t+.08*sin(x*4.2+phase)+.035*band,
            rounded(z)*r*(strata+.087*sin(x*7.13+y*3+z*4.32))
    end)
    b:ComputeVertexNormals(true)
    b:ApplyNoiseColor({base=.71,range=.293,scale=V(1.8,3.17,1.38),seed=324})
    b:ApplyGradientColor({from=-.1,to=.93,colorFrom=C(.91,.92,.94),colorTo=C(.71,.97,.58)})
    return b
end

local function stack(level)
    local b=K.new()
    local parts=({4,3,2})[level]
    local n,m=({13,9,6})[level],({11,6,4})[level]
    for i=1,parts do
        local scale=1.18-.19*i
        local angle=i*2.712
        local p=V(sin(angle)*.21,.13,cos(angle)*.192)
        local shape=stone(n,m,i*.95,true):Scale(.28*scale,.633*scale,.342*scale)
        shape:ScaleUVToMeters(.065)
        b:Push(p,Q(6,16*i,3+i)):Add("Gneiss",shape):Pop()
    end
    return b
end
local function rock(level)
    local b=K.new()
    local g=stone(({11,7,5})[level],({8,5,3})[level],2.61,false):Scale(.531,.385,.639)
    g:ScaleUVToMeters(.493)
    b:Add("Basalt",g)
    return b
end
local function shingle(level)
    local b=K.new()
    local g=stone(level==1 and 8 or 5,level==1 and 5 or 3,.61,false)
    g:Scale(.541,.292,.641):ScaleUVToMeters(2.25)
    b:Add("DeckStone",g)
    return b
end

local A={}
function A.bands()
    bands("Ridge",stack,{0,5.57,12.11})
    bands("Scree",rock,{0,7.45,19.67})
    bands("Stones",shingle,{0,28})
end
-- Low seaward lip with 5 offset courses of jointed basalt. The rock ceiling covers the actual hole.
function A.roof(root)
    local b=K.new()
    local rand=K.stream(1152)
    for j=0,6 do
        for i=-4,4 do
            local y=1.97+j*2.567+rand(-1.1,1.96)
            local x=i*5.38+rand(-1.7,1.7)
            local z=1.34+j*5.84+rand(-1.47,1.53)
            local g=stone(14,11,rand(.1,7),false):Scale(rand(4,6),y*.726+3,rand(6,8.1))
            K.add(b,"Gneiss",g,V(x,6.7+y*.68,z),Q(rand(-19,14),rand(-25,23),-17+rand(-11,8)))
            if j<4 then
                local f=stone(13,8,rand(.1,7),false):Scale(6,3.28,6.5)
                K.add(b,"Basalt",f,V(x-1,2.76+rand(-.8,1.48),z-4.1),Q(6,21*i,-16))
            end
        end
    end
    K.place(root,b,"Overhang")
    require("_proc.Tidemill").channel(root,stone)
end
return A
