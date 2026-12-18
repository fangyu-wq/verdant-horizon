-- The silent six-second film is carried by a VideoScreen3D. The backup is decoded
-- from that very MP4, so offline renders have a frame-addressable copy of the signal.
local Screen=require "urhox-libs/Video/VideoScreen3D"
local useLoop=require("Game.Options").loopcache~="0"
local V,Q=Vector3,Quaternion
local film="Transmission/Seedbank.mp4"

---@class SeedTransmission
---@field screen any
---@field cacheLoop ArkDial|nil
---@field tried boolean
---@field spots {lamp: Light, brightness: number}[]
---@field display CustomGeometry
---@field feed Material
---@field directory string|nil
---@field slice Texture2D|nil
---@field reel Texture2D[]
---@field decoder boolean
---@field native boolean
---@field parked boolean
---@field phase number
---@field confirm number
---@field key Node
---@field lens Material
---@field berth Vector3
---@field time number
---@field sheet number
---@field slices integer
---@field tick number
---@field report any
local T={}
T.__index=T
---@param scene Scene
function T.new(scene,report,forceAtlas)
    local option={width=11.196,height=6.288,position=V(-26,-7.55,67.75),rotation=Q(180,V.UP),
        showFrame=false,videoWidth=1280,videoHeight=720,autoPlay=false,loop=true,muted=true,
        volume=0.,doubleSided=true}
    local screen=Screen.Create(scene,option)
    local display=screen:GetScreenNode():GetComponent("CustomGeometry")
    display.viewMask=1
    display.castShadows=false
    display.drawDistance=110
    local clocked=assert(cache:GetResource("Material","Materials/Lanternfilm.xml")):Clone()
    display:SetMaterial(clocked)
    ---@type {lamp: Light, brightness: number}[]
    local spots={}
    for i,lamp in ipairs(scene:GetChild("ScreenGlow",true):GetComponents("Light",true)) do
        assert(lamp.lightType==LIGHT_SPOT)
        spots[i]={lamp=lamp,brightness=lamp.brightness}
    end
    local key=scene:GetChild("Keystone",true)
    assert(#spots>0 and cache:Exists(film))
    local video=false
    if not forceAtlas and screen.player_ then
        video=screen:LoadVideo(film)==true
    end
    local self=setmetatable({screen=screen,display=display,feed=clocked,spots=spots,reel={},
        lens=key:GetComponent("StaticModel"):GetMaterial(0),
        key=key,berth=key.position,tried=false,decoder=video,native=false,parked=video,phase=0.,time=0.,confirm=0.,
        sheet=-1.,slices=0,tick=-1.,report=report},T)
    report("VH/ARCHIVE signal="..film.." video="..tostring(video).." fallback=90x640x360")
    self:update(0.)
    return self
end
-- In a fixed-step take the media player cannot follow the wall clock. Feed
-- the exact decoded MP4 frame back to its original in-world surface instead.
function T:sample(t)
    local id=math.floor(t*30.+.00001)%180
    if self.sheet~=id then
        local picture=Image:new()
        assert(picture:Load(string.format("%s/%03d.png",self.directory,id)))
        assert(picture.width==1280 and picture.height==720)
        local slice=Texture2D:new()
        slice.sRGB=true
        assert(slice:SetData(picture))
        self.slice=slice
        assert(self.feed:SetSurfaceTexture("images",slice))
        self.feed:SetShaderParameter("single_frame",Variant(1.))
        self.sheet=id
    end
end
function T:atlas(t)
    if self.directory then
        self:sample(t)
    else
        local current=math.floor(t*15.)%90
        local page=math.floor(current/30)+1
        if self.sheet~=page then
            if not self.reel[page] then
                self.reel[page]=assert(cache:GetResource("Texture2D","Transmission/Seedbank"..page..".png"))
            end
            assert(self.feed:SetSurfaceTexture("images",self.reel[page]))
            self.sheet=page
        end
        local cell=current%30
        self.feed:SetShaderParameter("offset",Variant(Vector2(cell%5,math.floor(cell/5))))
    end
    self.feed:SetShaderParameter("cycle",Variant(t/6.))
    self.feed:SetShaderParameter("iris",Variant(1.52+.15*math.sin(t*math.pi)))
end

---@param camera Camera|nil
function T:update(dt,lock,camera)
    self.time=lock or self.time+dt
    -- The player's clock starts on approach, never in the middle of the
    -- startup warm-up. An uninterrupted lap during the slow approach through
    -- the dunes keeps video uploads away from the gate and the dive.
    -- Play from frame zero: no seek, no synchronisation on a frustum edge.
    if self.parked and camera and not lock then
        local d=(self.display.node.worldPosition-camera.node.worldPosition).length
        if d<(useLoop and 313. or self.display.drawDistance+16.) then
            self.parked=false
            self.time=0.
            self.screen:Play()
            self.confirm=1.12
            self.report(string.format("VH/ARCHIVE start=0 range=%.3f",d))
        end
    end
    if not self.parked then self.screen:Update() end
    local live=self.decoder and not self.parked and self.screen:IsReady() and self.screen:GetVideoWidth()>0 and
        self.screen:GetCurrentTime()>.015 and lock==nil
    if live and not self.native then
        self.display:SetMaterial(self.screen.material_)
        self.report("VH/ARCHIVE decoded="..self.screen:GetVideoWidth().."x"..self.screen:GetVideoHeight()..
            " seconds="..self.screen:GetDuration())
        self.native=true
    end
    if self.native and (lock~=nil or not self.screen:IsReady()) then
        self.display:SetMaterial(self.feed)
        self.native=false
    end
    if self.native and not self.parked then
        if not self.tried and useLoop then
            self.tried=true
            self.cacheLoop=require("Game.Chronograph").new(self.screen.player_:GetTexture(),self.report)
        end
        if self.cacheLoop then
            self.cacheLoop:advance(self.screen,dt)
            if self.cacheLoop.failure~="" then
                self.report("VH/DIAL use stream "..self.cacheLoop.failure)
                self.cacheLoop=nil
            elseif self.cacheLoop.complete then
                self.phase=self.cacheLoop.phase
            end
        end
    end
    if self.confirm>0. then
        self.confirm=self.confirm-dt
        if self.confirm<=0. then self.report(self:check()) end
    end
    local t=(self.cacheLoop and self.cacheLoop.complete and self.phase or
        self.native and self.screen:GetCurrentTime() or self.time)%6.
    if not self.native and (lock or not self.parked or self.sheet<0) then self:atlas(t) end
    local sweep=math.sin(t*math.pi/3)
    local breath=.5+.5*math.cos(t*math.pi)
    -- The film was graded against a 125-unit panel. Preserve the baked balance across its beams.
    local level=(91.+breath*32+sweep*12)/125.
    local tint=Color(.067+.17*breath,.692+.184*breath,.989-.135*breath)
    for _,spot in ipairs(self.spots) do
        spot.lamp.brightness=spot.brightness*level
        spot.lamp.color=tint
    end
    -- Keep the bearing scale legible as the light turns inside it.
    self.lens:SetShaderParameter("cycle",Variant(t/6.))
    self.key.rotation=Q(28*sweep,V.UP)*Q(6*sweep,0,4*math.cos(t*math.pi/3))
    self.key.position=self.berth+V(0,.143*math.sin(t*2*math.pi/3),0)
    local index=math.floor(t*(self.native and 30 or 15))
    if not self.parked and self.tick~=index then self.slices=self.slices+1 self.tick=index end
end

function T:check()
    local position=self.cacheLoop and self.cacheLoop.complete and self.phase or self.native and self.screen:GetCurrentTime() or self.time
    return string.format("VH/ARCHIVE clock=%.3f frames=%d media=%s spots=%d level=%.3f parked=%s pages=%d",
        position,self.slices,self.native and "VideoScreen3D" or (self.directory and "frame-locked" or "atlas"),
        #self.spots,self.spots[1].lamp.brightness/self.spots[1].brightness,tostring(self.parked),self.cacheLoop and self.cacheLoop.ready or 0)
end
function T:close()
    self.screen:Destroy()
end
return T
