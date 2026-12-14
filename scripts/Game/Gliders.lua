-- The same flock crosses the camera's aerial descent and circles over the ford in play.
local V,Q=Vector3,Quaternion
local sin,cos=math.sin,math.cos
local G={}
---@type Node[]
local flock={}
---@type Material
local plumage

---@param scene Scene
function G.bind(scene)
    local nest=assert(scene:GetChild("Aerie"))
    for i=1,13 do
        local n=assert(nest:GetChild("Wing"..i))
        local m=assert(n:GetComponent("StaticModel"))
        m.instanceCustomData=Vector4(2.43*i,10.18+2.15*sin(i*4.),0.,0.)
        if i==1 then plumage=m.material end
        flock[i]=n
    end
end

function G.fly(t,aerial)
    plumage:SetShaderParameter("tide",Variant(t))
    for i,n in ipairs(flock) do
        local j=i-1
        local side=i%2==1 and 1. or -1.
        local layer=(j+1)//2
        local phase=2.41*i
        local flight=.196*t+phase
        local bob=.218*sin(t*4.+phase)+1.14*sin(1.43*t+phase)
        local pt,dir,roll
        if aerial then
            local k=t-6.12
            local speed=21.9+1.86*cos(phase)
            local x=-189.61+speed*k-layer*5.36+sin(phase)*2.57
            local z=-290.44+6.7*k+side*layer*5.73+cos(phase)*4.47
            local y=109.73+layer*side*1.54-3.8*k-1.25*k*k+bob
            pt=V(x,y,z)
            dir=V(speed,-3.8-2.5*k,6.7)
            roll=-14.84+10.94*sin(phase+1.67*t)
        else
            local orbit=t*.146+layer*.038+side*.044
            local radius=94.+layer*side*2.98
            pt=V(-36.+radius*sin(orbit),49.+11.*sin(orbit*2.0+side*.37)+bob+1.53*layer,
                -146.-radius*cos(orbit)+4.*cos(flight))
            dir=V(radius*cos(orbit),22.*cos(orbit*2.+side*.37),radius*sin(orbit))
            roll=13.+7.83*sin(phase+t)
        end
        n:SetWorldTransform(pt,Q(V.FORWARD,dir:Normalized())*Q(roll,V.FORWARD))
    end
end

return G
