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
    if kind=="menu" or kind=="resume" then
        local key=kind=="resume" and "Esc" or p.id=="restore" and "R"
        local color=hot and P.oxide or P.graphite
        if key then
            if kind=="resume" then
                P.band(v,x,k-22,w,44,hot and P.oxide or P.lagoon,255,5)
                x=x+12
                color=P.foam
            end
            local width=key=="Esc" and 44 or 30
            P.box(v,x,k-13,width,26,color,189,1.2,3)
            P.text(v,x+width*.5,k-1,key,15,color,P.mid,255,.6,true)
            P.text(v,x+width+10,k-1,text,17,color,P.left,255,.7)
        else
            if selected then P.band(v,x+2,k-21,w-4,42,P.oxide,239,4) end
            P.text(v,half,k-1,text,16,selected and P.foam or color,P.mid,255,1.25)
        end
    elseif kind=="section" then
        local color=selected and P.foam or hot and P.oxide or P.carbon
        if selected then
            P.band(v,x,k-25,w,50,P.lagoon,255,3)
            P.band(v,x,k+22,w,3,P.sun)
            P.kite(v,half,k+25,8,6,P.sun)
        elseif hot then P.band(v,x,k-25,w,50,P.lagoon,19,3) end
        local glyph=selected and P.amber or color
        if p.id=="index-1" then P.floret(v,x+21,k,11,glyph)
        elseif p.id=="index-2" then P.envelope(v,x+21,k,20,glyph,false)
        else P.crest(v,x+38,k,25,glyph) end
        P.text(v,half+14,k,text,16,color,P.mid,255,.62,selected)
    elseif kind=="track" then
        local color=hot and P.oxide or P.lagoon
        P.band(v,x,k-25,w,50,color,255,4)
        P.band(v,x+11,k-15,32,30,P.sand,255,4)
        P.text(v,x+27,k-1,"Q",17,P.ink,P.mid,255,0,true)
        P.text(v,x+57,k-1,text,18,P.foam,P.left,255,1.5,true)
        local tip=x+w-(hot and 12 or 21)
        P.line(v,x+174,k,tip,k,P.sand,238,1.5)
        P.line(v,tip-10,k-7,tip,k,P.sand,238,1.5)
    elseif kind=="switch" then
        P.band(v,x,y,w,h,hot and P.slate or P.ice,hot and 238 or 13,3)
        P.text(v,x+13,k-.3,text,15,c,P.left,255)
        local b=x+w-24
        P.band(v,b-15,k-7,30,14,selected and ink or P.muted,selected and 73 or 125,8)
        b=b+(selected and 8 or -8)
        P.dot(v,b,k,5,selected and ink or P.note)
        if selected then P.gleam(v,b,k,2.1,ink,1.31) end
    elseif kind=="tab" then
        if hot or selected then P.fade(v,x,y,w,h,ink,0,hot and 68 or 40,true) end
        P.text(v,half,k-2,text,16,c,P.mid,250,.6,selected)
        P.band(v,x,y+h-2,w,selected and 2 or 1,selected and ink or P.note,selected and 237 or 104)
        if selected then P.kite(v,half,y+h-1,6,3.5,ink) end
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
        cursor="pointer",onPointerEnter=function(_,b)
            b.props.over=true
            b:Animate({keyframes={[0]={translateY=2},[1]={translateY=0}},duration=.16,easing="easeOutCubic"})
        end,
        onPointerLeave=function(_,b) b.props.over=false end,onClick=click}))
    container:AddChild(button)
    return button
end
function M.back(v,w,h,c)
    P.band(v,0,0,w,h,P.ocean,239)
    nvgSave(v)
    nvgIntersectScissor(v,0,0,w,193)
    P.print(v,"Estuary.jpg",-w*.72,-76,w*1.96,w*1.1025,.25)
    P.fade(v,0,0,w,193,P.ocean,62,255,true)
    nvgRestore(v)
    P.box(v,6,6,w-12,h-12,c,98,1,0)
    P.line(v,24,89,w-24,89,c,147,1)
    P.kite(v,28,89,6,3,c)
end
function M.heading(v,tag,line,color)
    P.text(v,25,29,tag,12,color,P.left,255,2.2,true)
    P.title(v,24,61,line,25,P.foam)
end
function M.section(v,x,y,w,num,word)
    P.text(v,x,y,num,12,P.amber,P.left,252,.81,true)
    P.line(v,x+28,y-6,x+28,y+6,P.muted,191,1)
    P.text(v,x+40,y,word,15,P.ice,P.left,242,.63,true)
    P.line(v,x+118,y,x+w,y,P.muted,96,1)
end
return M
