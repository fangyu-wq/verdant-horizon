-- Each chestnut keeps a patch of reef. Catch its eye, get too close, then
-- sidestep the short rush: once the spines open it can no longer steer.
local V,Q=Vector3,Quaternion
local sin,cos,min,max=math.sin,math.cos,math.min,math.max
local hint="蜜栗豚鼓起了肚子，按 F 让它们消气"
local function ease(x)
    x=min(1.,max(0.,x))
    return x*x*(3.-2.*x)
end

---@class HoneyPuffer
---@field node Node
---@field mesh StaticModel
---@field home Vector3
---@field heading Quaternion
---@field size number
---@field seed number
---@field phase number
---@field age number
---@field rest number
---@field dash Vector3|nil
---@field shift Vector3
---@field drift Vector3
---@field look Quaternion
---@field heat number
---@field air number
---@class PufferShoals
---@field fish HoneyPuffer[]
---@field quiet number
---@field guard number
---@field call number
---@field told boolean
---@field world PhysicsWorld
---@field camera Camera
local P={}
P.__index=P

---@param scene Scene
---@param camera Camera
function P.new(scene,camera)
    local self=setmetatable({fish={},world=scene:GetComponent("PhysicsWorld"),camera=camera,
        quiet=0.,guard=0.,call=0.,told=false},P)
    for i,n in ipairs(scene:GetChild("Chestnuts"):GetChildren()) do
        self.fish[i]={node=n,mesh=n:GetComponent("StaticModel"),home=n.position,heading=n.rotation,
            size=n.scale.x,seed=(.618034*i)%1,phase=2.403*i,age=0.,rest=0.,look=n.rotation,shift=V.ZERO,drift=V.ZERO,heat=0.,air=0.}
    end
    return self
end

function P:reset()
    self.quiet,self.guard,self.call=0.,0.,0.
    for _,f in ipairs(self.fish) do
        f.dash,f.age,f.rest,f.heat,f.air=nil,0.,0.,0.,0.
        f.shift,f.drift=V.ZERO,V.ZERO
        f.node:SetTransform(f.home,f.heading)
    end
end

---@param f HoneyPuffer
---@param t number
---@param dt number
---@param diver Vector3|nil
---@param eye Vector3
---@param boom Vector3
local function swim(f,t,dt,diver,world,eye,boom)
    local phase=f.phase
    local angle=t*(.67+.21*f.seed)+phase
    local center=f.home+V(.426*sin(angle),.212*cos(angle*1.68)+.074*sin(angle*3.1),.318*cos(angle))
    -- Approach from the flanks instead of inflating across the player's view.
    -- Use the displaced centre for both collision and rendering, and commit on launch.
    if not f.dash then
        local steer=V.ZERO
        if (center-eye).lengthSquared<42 then
            local along=(center-eye):DotProduct(boom)/max(.01,boom.lengthSquared)
            local side=center-eye-boom*max(0.,min(.81,along))
            local gap=side.length
            local clearance=.65+.52*f.size
            if gap<clearance and along<1. then
                local dir=gap>.04 and side:Normalized() or V.RIGHT
                steer=dir*((clearance-gap)*ease((1.-along)*4.))
            end
        end
        f.drift=f.drift:Lerp(steer,1.-math.exp(-dt*10.))
    end
    center=center+f.drift
    local target=diver and diver-center
    local range=target and target.length or math.huge
    local turn=f.heading*Q(7.*cos(angle),34.*sin(angle*.81),9.*sin(angle*1.31))
    if target and range>.01 and range<6.4 then
        local gaze=Q(0,0,0)
        gaze:FromLookRotation(target:Normalized(),V.UP)
        turn=turn:Slerp(gaze,ease((6.4-range)/2.8))*Q(0,0,9.*sin(angle*1.5))
    end
    local grow=.69+.26*f.seed
    f.rest=max(0.,f.rest-dt)
    local warning=false
    if not diver or (not f.dash and range>3.36) then
        f.age,f.dash=0.,nil
    elseif f.dash or f.age>0. or (range<2.68 and f.rest<=0.) then
        warning=f.age==0.
        f.age=f.age+dt
        if not f.dash and f.age>=grow then
            local ray=range>.015 and target:Normalized() or f.node.direction
            local reach=max(0.,min(2.19,range-.39*f.size))
            local wall=world:RaycastSingle(Ray(center,ray),reach+.48,CollisionLayerStatic)
            if wall.body then reach=min(reach,max(0.,wall.distance-.48)) end
            f.dash=ray*reach
            f.look=f.node.rotation
        end
    end
    local u=f.age-grow
    local rush=f.dash and ease(u/.36)*(1.-ease((u-.36)/.71)) or 0.
    if f.dash and u>=1.07 then
        f.age,f.dash,f.rest=0.,nil,1.45+1.52*f.seed
    end
    local desire=ease(f.age/grow)
    local hot=ease(f.age/grow*1.9)
    f.air=max(desire,f.air-dt*1.51)
    f.heat=max(hot,f.heat-dt*2.38)
    local offset=V.ZERO
    if f.dash then
        offset=f.dash*rush
        turn=f.look*Q(-14.*sin(rush*3.14),0,17.*rush)
    elseif range<5. and range>.015 then
        offset=target:Normalized()*(.233*(1.-desire)-.166*desire)*ease((5.-range)/2.)
    end
    -- Keep momentum when a flower call interrupts a dash halfway through.
    f.shift=f.shift+(offset-f.shift)*(1.-math.exp(-dt*(f.dash and 24. or 7.)))
    local pos=center+f.shift
    local face=f.node.rotation:Slerp(turn,1.-math.exp(-dt*7.3))
    f.node:SetTransform(pos,face)
    f.mesh.instanceCustomData=Vector4(t*(3.4+.759*f.seed)+phase+1.5*f.heat,f.air,f.heat,f.seed)
    local touch=diver and f.dash and u<=.53 and (pos-diver).length<.365+.435*f.size
    return touch,warning
end

---@param t number
---@param dt number
---@param diver Vector3|nil
---@param g ArkSession|nil
function P:update(t,dt,diver,g)
    self.guard=max(0.,self.guard-dt)
    self.quiet=max(0.,self.quiet-dt)
    self.call=max(0.,self.call-dt)
    local eye=self.camera.node.worldPosition
    -- A tracking shot without a swimmer still needs breathing room at the lens.
    local boom=diver and diver-eye or self.camera.node.worldDirection*1.54
    if g and diver and g.player.resonating>0 then
        self.quiet=4.
        if g.journey.visible>0 and g.journey.toast==hint then
            g.journey:notify("蜜栗豚收起了刺，趁现在游过去",2.1)
        end
    end
    if self.quiet>0 then diver=nil end
    for _,f in ipairs(self.fish) do
        local touch,warning=swim(f,t,dt,diver,self.world,eye,boom)
        if g and warning then
            if g.sound and self.call<=0 then
                g.sound:emit("puff",f.node.position,.34,.92+.17*f.seed)
                self.call=1.28
            end
            if not self.told and g.journey.visible<=0 then
                g.journey:notify(hint,3.1)
                self.told=true
            end
        end
        if g and touch and self.guard<=0 and g.bruise<=0 and g.hp>0 then
            -- Shared graze window, separate from the ray's attack immunity.
            self.guard=1.25
            g.hp=max(0.,g.hp-2.)
            g.hurt=max(g.hurt,.18)
            g.journey.survive=0.
            if g.sound then g.sound:emit("stroke",f.node.position,.337,1.52) end
            if g.test then g.report("VH/GRAZE "..f.node.name.." hp="..g.hp.." t="..t) end
        end
    end
end
return P
