-- Graphic vocabulary of the expedition: parallax sights, a seed in cross-section
-- and the same jade / saffron lamps as the archive below the sea. UI widgets own the context.
local UI=require "urhox-libs/UI"
local min,max=math.min,math.max
local P={
    ice={223,246,243},foam={250,253,249},aqua={117,246,225},amber={255,211,133},
    note={145,186,188},muted={89,130,137},coral={255,116,93},slate={19,50,57},cove={7,25,32},
    ocean={4,17,23},ink={1,10,15},earth={96,74,49},sand={255,241,193},void={0,0,0},
    mid=NVG_ALIGN_CENTER,left=NVG_ALIGN_LEFT,right=NVG_ALIGN_RIGHT
}
local function fill(v,c,a)
    nvgFillColorRGBA(v,c[1],c[2],c[3],a or 255)
    nvgFill(v)
end
local function stroke(v,c,a,s)
    nvgStrokeWidth(v,s or 1)
    nvgStrokeColorRGBA(v,c[1],c[2],c[3],a or 255)
    nvgStroke(v)
end
function P.line(v,x,y,u,w,c,a,s)
    nvgBeginPath(v)
    nvgMoveTo(v,x,y)
    nvgLineTo(v,u,w)
    stroke(v,c,a,s)
end
function P.band(v,x,y,w,h,c,a,r)
    nvgBeginPath(v)
    if r then nvgRoundedRect(v,x,y,w,h,r) else nvgRect(v,x,y,w,h) end
    fill(v,c,a)
end
function P.box(v,x,y,w,h,c,a,s,r)
    nvgBeginPath(v)
    nvgRoundedRect(v,x,y,w,h,r or 2)
    stroke(v,c,a,s)
end
function P.fade(v,x,y,w,h,c,a,b,vertical)
    nvgBeginPath(v)
    nvgRect(v,x,y,w,h)
    nvgFillPaint(v,nvgLinearGradient(v,x,y,vertical and x or x+w,vertical and y+h or y,
        nvgRGBA(c[1],c[2],c[3],a),nvgRGBA(c[1],c[2],c[3],b)))
    nvgFill(v)
end
function P.dot(v,x,y,r,c,a)
    nvgBeginPath(v)
    nvgCircle(v,x,y,r)
    fill(v,c,a)
end
function P.arc(v,x,y,r,f,t,c,a,s)
    if t-f<.0001 then return end
    nvgBeginPath(v)
    nvgArc(v,x,y,r,f,t,NVG_CW)
    stroke(v,c,a,s)
end
function P.gleam(v,x,y,r,c,intensity)
    -- Linear-light bloom is applied only to the hot core. Separate the unclamped
    -- emissive radiance used for the halo from the display-referred centre.
    local f=intensity/255
    local b,g,d=c[1]*f,c[2]*f,c[3]*f
    if intensity>1 then
        local radius=r*7.2
        nvgBeginPath(v)
        nvgCircle(v,x,y,radius)
        nvgFillPaint(v,nvgRadialGradient(v,x,y,r*.37,radius,nvgRGBAf(b,g,d,.319),nvgRGBAf(b,g,d,0)))
        nvgFill(v)
    end
    nvgBeginPath(v)
    nvgCircle(v,x,y,r)
    nvgFillColor(v,nvgRGBAf(min(1,b),min(1,g),min(1,d),1))
    nvgFill(v)
end
function P.kite(v,x,y,w,h,c,a,thickness)
    nvgBeginPath(v)
    nvgMoveTo(v,x,y-h)
    nvgLineTo(v,x+w,y)
    nvgLineTo(v,x,y+h)
    nvgLineTo(v,x-w,y)
    nvgClosePath(v)
    if thickness then stroke(v,c,a,thickness) else fill(v,c,a) end
end
function P.capsule(v,x,y,d,c)
    nvgSave(v)
    nvgTranslate(v,x,y)
    nvgScale(v,d/32,d/32)
    P.arc(v,0,0,14,-1.21,1.21,c,211,1.25)
    P.arc(v,0,0,14,1.93,4.35,c,211,1.25)
    for i=-1,1,2 do
        nvgBeginPath(v)
        nvgMoveTo(v,0,13)
        nvgBezierTo(v,2*i,5,17*i,-1,0,-14)
        nvgBezierTo(v,0,-6,8*i,-3,0,13)
        fill(v,c,245)
    end
    P.line(v,0,-18,0,18,c,181,1)
    P.gleam(v,0,1,2.6,c,1.87)
    P.kite(v,0,18,2.5,3.7,c)
    nvgRestore(v)
end
local function font(v,sz,align,tracking,bold)
    nvgFontFace(v,UI.Theme.FontFace("sans",bold and "bold" or "normal"))
    nvgFontSize(v,sz)
    nvgTextLetterSpacing(v,tracking or 0)
    nvgTextAlign(v,(align or NVG_ALIGN_LEFT)|NVG_ALIGN_MIDDLE)
end
function P.text(v,x,y,s,sz,c,align,a,tracking,bold)
    if s=="" then return end
    font(v,sz,align,tracking,bold)
    nvgFillColorRGBA(v,c[1],c[2],c[3],a or 255)
    nvgText(v,x,y,s)
end
function P.label(v,x,y,s,sz,c,align,a,tracking,bold)
    if s=="" then return end
    font(v,sz,align,tracking,bold)
    local opacity=max(0,min(a or 255,255))
    nvgFillColorRGBA(v,0,6,12,opacity*.91)
    nvgFontBlur(v,2.67)
    nvgText(v,x,y+1.27,s)
    nvgFontBlur(v,0)
    nvgFillColorRGBA(v,c[1],c[2],c[3],opacity)
    nvgText(v,x,y,s)
end
local bounds={0.,0.,0.,0.}
function P.width(v,s,sz,tracking,bold)
    font(v,sz,nil,tracking,bold)
    local width=nvgTextBounds(v,0,0,s,bounds)
    return width
end
return P
