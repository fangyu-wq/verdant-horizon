-- All lettering and the rig pass are rendered in the game, at the native master resolution.
local UI=require "urhox-libs/UI"
local P=require "Game.Interface.Pen"
local W=UI.Widget:Extend("FilmLettering")
local function ease(t)
    local u=math.min(1.,math.max(0.,t))
    return u*u*(3.-2.*u)
end

local function title(v,t)
    local fade=ease((t-6.548)/.774)*ease((9.91-t)/.57)
    if fade<=0. then return end
    nvgSave(v)
    nvgGlobalAlpha(v,fade)
    P.fade(v,0,0,925,1080,P.ocean,85,0)
    local x,y=391.,591.-27.*ease((t-6.15)/3.871)
    local cream={255,251,232}
    local ochre={255,211,136}
    P.capsule(v,x,y-142,64,ochre)
    P.line(v,x-60,y-142,x-193,y-142,ochre,183,1.53)
    P.line(v,x+60,y-142,x+193,y-142,ochre,183,1.53)
    P.kite(v,x-194,y-142,5.,3.,ochre)
    P.kite(v,x+194,y-142,5.,3.,ochre)
    P.label(v,x,y-39,"荒野新境",104,cream,P.mid,255,18,true)
    P.label(v,x,y+62,"沉海方舟",54,ochre,P.mid,255,30)
    P.label(v,x,y+148,"VERDANT HORIZON",21,cream,P.mid,247,7.6,true)
    P.label(v,x,y+183,"SUNKEN WILDS",16,cream,P.mid,233,7.8)
    nvgRestore(v)
end
---@type string[][]
local layers={
    {"白模与骨架","CLAY  /  SKELETON"},
    {"材质与光照","PBR  /  CLEAR COAT"},
    {"积水与反射","RAIN  /  SSR"},
    {"体积光与间接光","VOLUMETRICS  /  SSGI"},
    {"沉海方舟","SUNKEN WILDS"},
}

---@param d PVDirector
local function overlay(v,d)
    local i=d.layer
    if i==1 then
        local c=d.camera
        local a=d.herd[1]
        local function screen(p)
            local uv=c:WorldToScreenPoint(p.worldPosition)
            return uv.x*1920,uv.y*1080
        end
        for _,bone in pairs(a.bone) do
            local up=bone.parent
            if up and up~=a.node and bone.name~="Hull" then
                local x,y=screen(bone)
                local u,w=screen(up)
                P.line(v,x,y,u,w,P.cove,215,6.32)
                P.line(v,x,y,u,w,P.aqua,255,2.93)
                P.dot(v,x,y,5.2,P.cove,255)
                P.dot(v,x,y,3.38,P.amber,255)
            end
        end
    end
    P.fade(v,0,0,1920,396,P.ocean,216,0,true)
    P.fade(v,0,872,1920,208,P.ocean,0,155,true)
    nvgSave(v)
    nvgTranslate(v,0,-793)
    P.label(v,96,917,string.format("0%d",i),62,P.amber,P.left,255,1,true)
    P.line(v,200,885,200,950,P.amber,195,1.7)
    P.label(v,235,896,layers[i][1],32,P.foam,P.left,255,5,true)
    P.label(v,235,940,layers[i][2],17,P.ice,P.left,242,4.02)
    for j=1,5 do
        P.band(v,96+(j-1)*77.5,981,67,3,j==i and P.amber or P.foam,j==i and 255 or 119)
    end
    nvgRestore(v)
    P.label(v,1820,968,"100% UrhoX Real-Time",27,P.foam,P.right,255,1.74,true)
    P.kite(v,1452,968,6.,9.,P.amber,255)
end

function W:Render(v)
    local d=self.props.d --[[@as PVDirector]]
    if d.frame<0 then
        -- Visible only to the queue check, outside all delivery ranges.
        local i=d.counter
        P.band(v,0,0,142,142,{i%240,(3*i)%240,(7*i)%240},255)
        return
    end
    if d.shot~=1 and d.shot~=8 then return end
    local x,y,w,h=self:GetAbsoluteRect()
    nvgSave(v)
    nvgTranslate(v,x,y)
    nvgScale(v,w/1920,h/1080)
    if d.shot==1 then title(v,d.frame/60.) else overlay(v,d) end
    nvgRestore(v)
end

return function(d)
    UI.Init({theme="game-dark",fonts={{family="sans",weights={normal="Fonts/MiSans-Regular.ttf",bold="Fonts/MiSans-Bold.ttf"}}},scale=UI.Scale.DEFAULT})
    UI.SetRoot(UI.Panel{width="100%",height="100%",children={W{width="100%",height="100%",d=d}}})
end
