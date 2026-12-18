-- Biomes first computes caster masks from the whole panel. Keep every cone
-- in its forward half-space, inside the original range and on the same mask.
---@param panel Light
local function fill(panel,name,x,rotation)
    assert(math.abs(x)<=panel.sourceWidth*.5)
    local node=panel.node:CreateChild(name)
    node:SetTransform(Vector3(x,0,0),rotation)
    local lamp=node:CreateComponent("Light")
    lamp.color,lamp.range=panel.color,panel.range
    lamp.drawDistance,lamp.lightMask=panel.drawDistance,panel.lightMask
    lamp.castShadows=panel.castShadows
    return lamp
end

---@param lamp Light
local function spot(lamp,brightness,inner,outer,fog)
    lamp.lightType=LIGHT_SPOT
    lamp.brightness=brightness
    lamp.outerConeAngle=outer
    lamp.innerConeAngle=inner
    lamp.volumetricFogIntensity=fog
end

---@param scene Scene
return function(scene)
    local screen=scene:GetChild("ScreenGlow",true):GetComponent("Light")
    local pump=scene:GetChild("Violet1",true):GetComponent("Light")
    assert(screen.lightMask==2 and pump.lightMask==8)
    spot(screen,185,66,74,.5185)
    screen.specularIntensity=.43
    for side=-1,1,2 do
        local rim=fill(screen,"ScreenRim"..side,3.78*side,Quaternion(35*side,Vector3.UP))
        spot(rim,28.75,40,55,.765)
    end
    spot(pump,129.94,54,74,.8415)
    local pool=fill(pump,"VioletPool",-1.13,Quaternion(30,-37,0))
    spot(pool,98.79,18,41,.102)
end
