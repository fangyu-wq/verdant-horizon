-- A short swept path per moving contact, in metres. Keep the same paths for
-- every LOD, the shadow caster and the colour pass, even after leaving a bed.
local V4=Vector4
local min,max=math.min,math.max
local knots,capacity=10,7

---@class BrushPath
---@field samples {p:Vector3,t:number}[]
---@field tip Vector3
---@field time number
---@field radius number
---@field gain number
---@field duration number
---@class BrushField
---@field materials Material[]
---@field paths table<string,BrushPath>
---@field clock number
---@field count integer
---@field buffer VectorBuffer
local B={}
B.__index=B

---@param materials Material[]
---@return BrushField
function B.new(materials)
    return setmetatable({paths={},materials=materials,clock=0.,count=0,buffer=VectorBuffer()},B)
end

---@param key string
---@param p Vector3
function B:touch(key,p,radius,gain,duration)
    local path=self.paths[key]
    local t=self.clock
    -- A respawn, a camera cut or a lost contact must not mow a straight line
    -- across the island. The current tip still moves on every simulation step.
    if not path or t>path.time+.24 or (p-path.tip).length>2.6 then
        self.paths[key]={tip=p,time=t,samples={{p=p,t=t}},radius=radius,gain=gain,duration=duration}
        return
    end
    local a=path.samples
    local step=duration/(knots-2)
    local last=a[#a]
    while t>=last.t+step do
        local stamp=last.t+step
        local alpha=max(0.,(stamp-path.time)/max(.00001,t-path.time))
        last={p=path.tip+(p-path.tip)*alpha,t=stamp}
        a[#a+1]=last
        if #a>=knots then table.remove(a,1) end
    end
    path.tip,path.time=p,t
end

function B:advance(dt)
    local t,b=self.clock,self.buffer
    b:Clear()
    local count=0
    local left,near,right,far=math.huge,math.huge,-math.huge,-math.huge
    for key,path in pairs(self.paths) do
        local ttl=path.duration
        if t>=path.time+ttl then
            self.paths[key]=nil
        else
            count=count+1
            local p=path.tip
            local x,y,z,X,Y,Z=p.x,p.y,p.z,p.x,p.y,p.z
            local a=path.samples
            for _,s in ipairs(a) do
                local q=s.p
                x,y,z=min(x,q.x),min(y,q.y),min(z,q.z)
                X,Y,Z=max(X,q.x),max(Y,q.y),max(Z,q.z)
            end
            -- Two padded corners, then the unsampled head and nine older knots.
            local r=path.radius
            left,near=min(left,x-r),min(near,z-r)
            right,far=max(right,X+r),max(far,Z+r)
            b:WriteVector4(V4(x-r,y-r*1.65,z-r,r))
            b:WriteVector4(V4(X+r,Y+r*1.65,Z+r,path.gain))
            b:WriteVector4(V4(p.x,p.y,p.z,(t-path.time)/ttl))
            for i=#a,#a-knots+2,-1 do
                local s=a[max(i,1)]
                b:WriteVector4(V4(s.p.x,s.p.y,s.p.z,(t-s.t)/ttl))
            end
        end
    end
    self.clock=t+dt
    if count==0 and self.count==0 then return end
    assert(count<=capacity,"brush path budget")
    if count>0 then
        for _=1,(capacity-count)*(knots+2) do b:WriteVector4(V4.ZERO) end
        local bounds,paths=Variant(V4(left,near,right,far)),Variant(b)
        for _,m in ipairs(self.materials) do
            m:SetShaderParameter("brush_bounds",bounds)
            m:SetShaderParameter("brush_paths",paths)
        end
    end
    if count~=self.count then
        for _,m in ipairs(self.materials) do m:SetShaderParameter("brush_count",Variant(count)) end
        self.count=count
    end
end
return B
