-- Compact, focusable controls for a keyboard-and-mouse survey instrument.
local UI=require "urhox-libs/UI"
local P=require "Game.Interface.Pen"
local W=UI.Widget:Extend("LampSwitch")
local Back=UI.Widget:Extend("InstrumentEtching")
local M={}
function Back:Render(v)
    local x,y,w,h=self:GetAbsoluteRect()
    nvgSave(v)
    nvgTranslate(v,x,y)
    self.props.paint(v,w,h)
    nvgRestore(v)
end
function W:Render(v)
    local x,y,w,h=self:GetAbsoluteRect()
    local p=self.props
    local kind=p.kind
    local selected=p.active and p.active()
    local hot=p.over==true
    local text=p.caption
    if type(text)=="function" then text=text() end
    local ink=p.accent or P.aqua
    local c=selected and ink or (hot and P.foam or P.ice)
    local half=x+w*.5
    local k=y+h*.5
    if kind=="switch" then
        P.band(v,x,y,w,h,hot and P.slate or P.ice,hot and 238 or 13,3)
        P.text(v,x+13,k-.3,text,15,c,P.left,255)
        local b=x+w-24
        P.band(v,b-15,k-7,30,14,selected and ink or P.muted,selected and 73 or 125,8)
        b=b+(selected and 8 or -8)
        P.dot(v,b,k,5,selected and ink or P.note)
        if selected then P.gleam(v,b,k,2.1,ink,1.31) end
    elseif kind=="tab" then
        P.band(v,x,y,w,h,hot and P.ice or (selected and ink or P.muted),hot and 56 or (selected and 36 or 18),2)
        P.text(v,half,k-.6,text,15,c,P.mid,250,1.,selected)
        if selected then P.band(v,x+1,y+h-2,w-2,2,ink,222) end
    elseif kind=="major" then
        P.band(v,x,y,w,h,hot and P.sand or ink,hot and 255 or 236,2)
        P.text(v,half,k-.6,text,16,P.ocean,P.mid,255,1.4,true)
    else
        P.band(v,x,y,w,h,hot and ink or P.cove,hot and 51 or 139,2)
        P.box(v,x+.5,y+.5,w-1,h-1,hot and ink or P.muted,hot and 254 or 166)
        P.text(v,half,k-.6,text,15,hot and ink or c,P.mid,253,.31)
    end
end
function M.at(x,y,w,h,props)
    local m=props or {}
    m.position="absolute"
    m.left=x m.top=y
    m.width=w m.height=h
    return m
end
function M.art(container,x,y,w,h,render,props)
    local p=M.at(x,y,w,h,props)
    p.paint=render
    if not props then p.pointerEvents="none" end
    local view=Back(p)
    container:AddChild(view)
    return view
end
function M.key(container,id,x,y,w,h,kind,text,click,active,accent)
    local button=W(M.at(x,y,w,h,{id=id,kind=kind,caption=text,active=active,accent=accent,
        cursor="pointer",onPointerEnter=function(_,b) b.props.over=true end,
        onPointerLeave=function(_,b) b.props.over=false end,onClick=click}))
    container:AddChild(button)
    return button
end
function M.back(v,w,h,c)
    P.band(v,0,0,w,h,P.ocean,235,6)
    P.fade(v,0,0,w,157,P.slate,129,0,true)
    P.box(v,.5,.5,w-1,h-1,P.note,77,1,5)
    P.band(v,21,0,71,2,c,221)
    P.kite(v,101,1,3,3,c,239)
    P.line(v,24,89,w-24,89,P.muted,129,1)
end
function M.heading(v,tag,line,color)
    P.text(v,25,31,tag,12,color,P.left,255,2.2,true)
    P.text(v,24,63,line,23,P.foam,P.left,255,1.2,true)
end
function M.section(v,x,y,w,num,word)
    P.text(v,x,y,num,12,P.amber,P.left,252,.81,true)
    P.line(v,x+28,y-6,x+28,y+6,P.muted,191,1)
    P.text(v,x+40,y,word,15,P.ice,P.left,242,.63,true)
    P.line(v,x+118,y,x+w,y,P.muted,96,1)
end
return M
