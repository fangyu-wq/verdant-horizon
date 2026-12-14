-- Render native reflection views of the same deserialized stage used during play.
-- Top and bottom faces use the D3D cube convention, +Y points towards -Z on screen.
local V=Vector3
local volumes=require "Game.ProbeVolumes"
local names={"Mirror_Archive","Mirror_Foundry","Mirror_Causeway"}
local axes={V.RIGHT,V.LEFT,V.UP,V.DOWN,V.FORWARD,V.BACK}
---@class PrismSurvey
---@field stage Scene
---@field folder string
---@field name string
---@field surface RenderSurface
---@field view Viewport
---@field target Texture2D
---@field compute ComputeDispatch
---@field buffer ComputeBuffer
---@field camera Camera
---@field step integer
---@field next integer
---@field face integer
---@field done boolean
---@field ticket ComputeReadback|nil
---@field report fun(s:string)
local M={}
M.__index=M

---@param scene Scene
function M.new(scene,folder,report)
    local tex=Texture2D:new()
    tex:SetNumLevels(1)
    assert(tex:SetSize(256,256,Graphics:GetRGBAFloat16Format(),TEXTURE_RENDERTARGET))
    tex:SetFilterMode(FILTER_NEAREST)
    local camera=scene:CreateChild("CaptureRig"):CreateComponent("Camera")
    camera.nearClip,camera.fov=.08,90
    camera.autoAspectRatio=false
    camera.aspectRatio=1
    camera.viewMask=2
    local view=Viewport:new(scene,camera)
    local path=assert(cache:GetResource("XMLFile","EngineRes/RenderPaths/ReflectionCapture.xml"))
    view:SetRenderPath(path)
    local surface=tex:GetRenderSurface()
    surface:SetViewport(0,view)
    surface:SetUpdateMode(SURFACE_MANUALUPDATE)
    local compute=ComputeDispatch:new()
    assert(compute:SetShader("Shaders/BLGL/PrismCS.shader"),compute:GetLastError())
    assert(compute:SetTexture("radiance",tex),compute:GetLastError())
    local buffer=assert(compute:CreateBuffer("snapshot",65536),compute:GetLastError())
    return setmetatable({stage=scene,camera=camera,target=tex,surface=surface,view=view,folder=folder,
        buffer=buffer,compute=compute,step=0,next=0,face=0,done=false,report=report,name=""},M)
end

function M:draw(frame)
    if self.ticket then
        if not self.ticket:IsReady() then return end
        assert(not self.ticket:HasError(),self.ticket:GetError())
        local data=self.ticket:GetData()
        local id=self.name.."_"..self.face
        local out=File(self.folder.."/"..id..".f32",FILE_WRITE)
        assert(out:Write(data)==256*256*16,"Incomplete capture "..id)
        out:Close()
        self.report("VH/PROBE "..id.." direction="..self.camera.node.worldDirection:ToString())
        self.ticket=nil
        self.next=0
        self.step=self.step+1
        if self.step==#names*6 then self.done=true end
    elseif self.next==0 then
        self.name=names[math.floor(self.step/6)+1]
        self.face=self.step%6
        local spec=volumes[self.name]
        local p=self.stage:GetChild(self.name,true).worldPosition
        self.camera.farClip=spec[4]
        self.camera.node.position=p
        local up=(self.face==2 and V.BACK) or (self.face==3 and V.FORWARD) or V.UP
        assert(self.camera.node:LookAt(p+axes[self.face+1],up))
        self.surface:QueueUpdate()
        self.next=frame+2
    elseif frame>=self.next then
        assert(self.compute:DispatchThreads(256,256),self.compute:GetLastError())
        self.ticket=assert(self.buffer:RequestReadback())
    end
end
return M
