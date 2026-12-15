-- Kiln identification, codex stamps and soot use one runtime atlas.
local DA=require "urhox-libs/Rendering/DecalAtlas"
---@type table<string,any>
local data=require "Game.Species"
local V,Q=Vector3,Quaternion
local M={}
local atlas=DA.new({size=2048})
M.atlas=atlas
local function rect(c,x,y,w,h,ink)
    nvgBeginPath(c)
    nvgRect(c,x,y,w,h)
    nvgFillColor(c,ink)
    nvgFill(c)
end
local function stamp(c,spec,num)
    local black=nvgRGBA(16,28,32,255)
    local hot=nvgRGBA(224,79,14,255)
    local salt=nvgRGBA(231,227,201,255)
    rect(c,10,14,104,228,black)
    rect(c,19,23,86,56,hot)
    for i=0,2 do
        nvgBeginPath(c)
        local y=38*i+99
        nvgMoveTo(c,26,y+31)
        nvgLineTo(c,62,y+1)
        nvgLineTo(c,98,y+31)
        nvgLineTo(c,62,y+18)
        nvgClosePath(c)
        nvgFillColor(c,salt)
        nvgFill(c)
    end
    DA.Text(c,num and ("K 0"..num) or spec.serial,310,95,{size=167,spacing=6,maxWidth=351,color=black})
    rect(c,139,181,349,6,black)
    DA.Text(c,num and ({"PORT","STARBOARD","CROWN"})[num] or spec.code.."   /   VII",299,213,{size=43,spacing=6,maxWidth=315,color=black})
    for i=0,5 do rect(c,482-i*10,182,5,14+i*4,hot) end
end

local function scorch(c,w,h)
    local seed=10547
    local function rand()
        seed=seed*48271%2147483647
        return seed/2147483647
    end
    local x,y=.5*w,.5*h
    local coal=nvgRGBA(23,17,14,252)
    for j=1,2 do
        nvgBeginPath(c)
        for k=0,174 do
            local a=k*.035904
            local r=(.139+.121*rand()+.089*math.sin(a*7)^2)*w*(1.25-j*.19)
            local u,v=x+math.cos(a)*r,y+math.sin(a)*r
            if k==0 then nvgMoveTo(c,u,v) else nvgLineTo(c,u,v) end
        end
        nvgClosePath(c)
        nvgFillColor(c,j==1 and nvgRGBA(58,37,23,223) or coal)
        nvgFill(c)
    end
    for k=1,1270 do
        local a=rand()*math.pi*2
        local r=(.072+.408*rand())*w
        local co,si=math.cos(a),math.sin(a)
        nvgBeginPath(c)
        nvgMoveTo(c,x+co*r,y+si*r)
        local k2=math.min(.489*w,r+rand()^4*w*.277)
        nvgLineTo(c,x+co*k2,y+si*k2)
        nvgLineTo(c,x+co*r+rand()*8,y+si*r+rand()*3)
        nvgClosePath(c)
        nvgFillColor(c,rand()>.29 and coal or nvgRGBA(87,59,35,245))
        nvgFill(c)
    end
end

---@type table<string,Model>
local meshes={}
function M.prepare()
    for _,key in ipairs(data.names) do
        atlas:Add(key,512,256,function(c) stamp(c,data[key]) end,{distress=.047,seed=11})
    end
    for i=1,3 do
        atlas:Add("K"..i,512,256,function(c) stamp(c,data.Keeper,i) end,{distress=.041+i*.022,seed=6+i})
    end
    atlas:Add("Impact",768,768,scorch,{distress=.163,roughness=.94})
    atlas:Bake()
    for _,key in ipairs({"Strider","Caiman","Keeper","Pursuer","K1","K2","K3","Impact"}) do
        meshes[key]=atlas:MapUV(atlas:Plane(key,1),key):ToModel()
    end
    M.ink=atlas:CreateSharedMaterial()
end
---@param n Node
function M.print(n,key,pos,rot,h,limit)
    local plane=n:CreateChild("Transfer",LOCAL)
    plane.position=pos
    plane.rotation=rot
    plane.scale=V.ONE*h
    local sm=plane:CreateComponent("StaticModel",LOCAL)
    sm.model=meshes[key]
    sm.material=M.ink
    sm.castShadows=false
    sm.drawDistance=limit or 97
    sm.viewMask=1
    return plane
end

---@param n Node
function M.clad(n,key)
    local spec=data[key]
    for i,v in ipairs(spec.plates) do
        M.print(n:GetChild("Plate"..i,true),key=="Keeper" and "K"..i or key,V(0,.081,.154)*v[4],Q(180,V.UP),.243*v[4],67)
    end
end
return M
